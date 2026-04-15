import 'dart:math';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../navigation.dart';
import '../models/nutrition_result.dart';
import '../services/firestore_service.dart';
import '../theme/app_theme.dart';
import '../widgets/bottom_nav.dart';


class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  @override
  void initState() {
    super.initState();
    _checkProfile();
    //NotificationService.instance.scheduleDailyOffer();
  }

  Future<void> _checkProfile() async {
    final profile = await FirestoreService.instance.getProfile();
    if (profile == null) {
      goToProfileSetup(); // new user → collect details
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: StreamBuilder<List<NutritionResult>>(
                stream: FirestoreService.instance.streamTodayMeals(),
                builder: (context, mealSnap) {
                  final meals = mealSnap.data ?? [];

                  final totalCal  = meals.fold<int>(0, (s, m) => s + m.calories);
                  final totalPro  = meals.fold<int>(0, (s, m) => s + m.protein);
                  final totalCarb = meals.fold<int>(0, (s, m) => s + m.carbs);
                  final totalFat  = meals.fold<int>(0, (s, m) => s + m.fat);

                  return StreamBuilder<UserProfile?>(
                    stream: FirestoreService.instance.streamProfile(),
                    builder: (context, profileSnap) {
                      final profile   = profileSnap.data;
                      final target    = profile?.calorieTarget ?? 2000;
                      final progress  = (totalCal / target).clamp(0.0, 1.0);
                      final remaining = (target - totalCal).clamp(0, target);

                      return SingleChildScrollView(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SizedBox(height: 16),

                            // Top bar
                            Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                          
                                      Text(
                                        profile?.name.isNotEmpty == true ? profile!.name : 'Welcome back',
                                        style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: AppColors.textDark),
                                      ),
                                    ],
                                  ),
                                ),
                                StreamBuilder<int>(
                              stream: FirestoreService.instance
                                  .streamPoints(),
                              builder: (context, snap) {
                                final pts = snap.data ?? 0;

                                return Container(
                                  padding: const EdgeInsets.all(12),
                                  margin: EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: Colors.amber.shade100,
                                    borderRadius:
                                        BorderRadius.circular(12),
                                  ),
                                  child: Text(
                                    "⭐ Points: $pts",
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                );
                              },
                            ),

                                _IconBtn(icon: Icons.notifications_none_rounded, onTap: () {}),
                                const SizedBox(width: 8),
                                GestureDetector(
                                  onTap: goToProfile,
                                  child: CircleAvatar(
                                    radius: 21,
                                    backgroundImage: FirebaseAuth
                                                .instance
                                                .currentUser
                                                ?.photoURL !=
                                            null
                                        ? NetworkImage(FirebaseAuth
                                            .instance
                                            .currentUser!
                                            .photoURL!)
                                        : null,
                                    child: FirebaseAuth
                                                .instance
                                                .currentUser
                                                ?.photoURL ==
                                            null
                                        ? const Icon(Icons.person)
                                        : null,
                                  ),
                                ),
                                
                              ],
                            ),
                            const SizedBox(height: 16),
                            
                            // Daily summary card
                            _DailySummaryCard(
                              totalCal: totalCal, target: target,
                              remaining: remaining, progress: progress,
                              protein: totalPro, carbs: totalCarb, fat: totalFat,
                            ),
                            const SizedBox(height: 16),
                             GestureDetector(
                              onTap: goToShop,
                               child: Container(
                                padding: const EdgeInsets.all(16),
                                margin: EdgeInsets.fromLTRB(0, 0, 0, 10),
                                decoration: BoxDecoration(
                                  color: Colors.orange.shade100,
                                  borderRadius:
                                      BorderRadius.circular(16),
                                ),
                                child: const Row(
                                  children: [
                                    Icon(Icons.local_offer,
                                        color: Colors.orange),
                                    SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                          "💪 20% OFF on Protein!"),
                                    ),
                                  ],
                                ),
                                                           ),
                             ),

                            // Pie chart (only when meals exist)
                            if (meals.isNotEmpty) ...[
                              _MacroPieCard(protein: totalPro, carbs: totalCarb, fat: totalFat),
                              const SizedBox(height: 16),
                            ],

                            // Quick actions
                            Row(
                              children: [
                                Expanded(child: _QuickActionCard(
                                  icon: Icons.camera_alt_rounded, iconBg: AppColors.primaryLight,
                                  iconColor: AppColors.primary, label: 'Scan Food', onTap: goToScan,
                                )),
                                const SizedBox(width: 16),
                                Expanded(child: _QuickActionCard(
                                  icon: Icons.mic_rounded, iconBg: AppColors.orangeBg,
                                  iconColor: AppColors.orange, label: 'Voice Log', onTap: goToVoice,
                                )),
                              ],
                            ),
                            const SizedBox(height: 16),

                            // Today's meals header
                            Row(
                              children: [
                                const Expanded(
                                  child: Text("Today's Meals",
                                      style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: AppColors.textDark)),
                                ),
                                GestureDetector(
                                  onTap: goToHistory,
                                  child: const Row(
                                    children: [
                                      Text('View all', style: TextStyle(fontSize: 13, color: AppColors.primary, fontWeight: FontWeight.w600)),
                                      Icon(Icons.chevron_right_rounded, size: 16, color: AppColors.primary),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),

                            // Meal list
                            if (mealSnap.connectionState == ConnectionState.waiting && meals.isEmpty)
                              const Center(
                                child: Padding(
                                  padding: EdgeInsets.symmetric(vertical: 32),
                                  child: CircularProgressIndicator(color: AppColors.primary, strokeWidth: 2),
                                ),
                              )
                            else if (meals.isEmpty)
                              _EmptyMealsView()
                            else
                              ...meals.map((m) => Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: _MealResultCard(meal: m),
                              )),

                            // Add meal button
                            GestureDetector(
                              onTap: goToScan,
                              child: Container(
                                height: 48, width: double.infinity,
                                margin: const EdgeInsets.only(top: 4),
                                decoration: BoxDecoration(
                                  color: AppColors.surface,
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(color: const Color(0xFFD1D5DB), width: 1.5),
                                ),
                                child: const Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(Icons.add_rounded, color: AppColors.textLight, size: 20),
                                    SizedBox(width: 6),
                                    Text('Add a meal',
                                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.textLight)),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 24),
                          ],
                        ),
                      );
                    },
                  );
                },
              ),
            ),
            const BottomNav(currentIndex: 0),
          ],
        ),
      ),
    );
  }
}

// ── Daily summary card ────────────────────────────────────────────────────────
class _DailySummaryCard extends StatelessWidget {
  final int totalCal, target, remaining, protein, carbs, fat;
  final double progress;
  const _DailySummaryCard({
    required this.totalCal, required this.target, required this.remaining,
    required this.progress, required this.protein, required this.carbs, required this.fat,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF1D9E75), Color(0xFF159060), Color(0xFF0d7050)],
          begin: Alignment.topLeft, end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [BoxShadow(color: AppColors.primary.withOpacity(0.4), blurRadius: 32)],
      ),
      child: Column(
        children: [
          // Header
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text("Today's Calories",
                        style: TextStyle(fontSize: 12, color: Colors.white70, fontWeight: FontWeight.w500)),
                    const SizedBox(height: 2),
                    Text('$remaining kcal remaining',
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Colors.white)),
                  ],
                ),
              ),
              Container(
                height: 28, padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2), borderRadius: BorderRadius.circular(100)),
                child: const Center(
                  child: Text('Today',
                      style: TextStyle(fontSize: 12, color: Colors.white, fontWeight: FontWeight.w600)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Ring + macro bars
          Row(
            children: [
              SizedBox(
                width: 140, height: 140,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    CustomPaint(size: const Size(140, 140),
                        painter: _RingPainter(progress: progress)),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(totalCal.toString(),
                            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: Colors.white, height: 1)),
                        const SizedBox(height: 2),
                        Text('/ $target kcal',
                            style: const TextStyle(fontSize: 11, color: Colors.white70)),
                        const SizedBox(height: 6),
                        Container(
                          height: 20, padding: const EdgeInsets.symmetric(horizontal: 8),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(100),
                          ),
                          child: Center(
                            child: Text('${(progress * 100).round()}%',
                                style: const TextStyle(fontSize: 11, color: Colors.white, fontWeight: FontWeight.w600)),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 20),
              Expanded(
                child: Column(
                  children: [
                    _MacroBar(label: 'Protein', value: protein, target: 80,  color: const Color(0xFF93C5FD)),
                    const SizedBox(height: 12),
                    _MacroBar(label: 'Carbs',   value: carbs,   target: 250, color: const Color(0xFFFCD34D)),
                    const SizedBox(height: 12),
                    _MacroBar(label: 'Fat',     value: fat,     target: 65,  color: const Color(0xFFFCA5A5)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Macro pills
          Wrap(
            spacing: 8, runSpacing: 8,
            children: [
              _MacroPillWhite(label: 'Protein', value: '${protein}g', color: const Color(0xFF93C5FD)),
              _MacroPillWhite(label: 'Carbs',   value: '${carbs}g',   color: const Color(0xFFFCD34D)),
              _MacroPillWhite(label: 'Fat',     value: '${fat}g',     color: const Color(0xFFFCA5A5)),
            ],
          ),
        ],
      ),
    );
  }
}

// ── fl_chart pie card ─────────────────────────────────────────────────────────
class _MacroPieCard extends StatelessWidget {
  final int protein, carbs, fat;
  const _MacroPieCard({required this.protein, required this.carbs, required this.fat});

  @override
  Widget build(BuildContext context) {
    final total = (protein + carbs + fat).toDouble();
    if (total == 0) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.borderLight),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.06), blurRadius: 16)],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Macro split',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.textDark)),
          const SizedBox(height: 16),
          Row(
            children: [
              SizedBox(
                height: 140, width: 140,
                child: PieChart(PieChartData(
                  sectionsSpace: 2,
                  centerSpaceRadius: 32,
                  sections: [
                    PieChartSectionData(
                      value: protein.toDouble(), color: AppColors.protein,
                      title: '${((protein / total) * 100).round()}%', radius: 42,
                      titleStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Colors.white),
                    ),
                    PieChartSectionData(
                      value: carbs.toDouble(), color: AppColors.carbs,
                      title: '${((carbs / total) * 100).round()}%', radius: 42,
                      titleStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Colors.white),
                    ),
                    PieChartSectionData(
                      value: fat.toDouble(), color: AppColors.fat,
                      title: '${((fat / total) * 100).round()}%', radius: 42,
                      titleStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Colors.white),
                    ),
                  ],
                )),
              ),
              const SizedBox(width: 20),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _PieLegend(color: AppColors.protein, label: 'Protein', value: '${protein}g'),
                    const SizedBox(height: 12),
                    _PieLegend(color: AppColors.carbs,   label: 'Carbs',   value: '${carbs}g'),
                    const SizedBox(height: 12),
                    _PieLegend(color: AppColors.fat,     label: 'Fat',     value: '${fat}g'),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PieLegend extends StatelessWidget {
  final Color color; final String label, value;
  const _PieLegend({required this.color, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(width: 12, height: 12, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 8),
        Expanded(child: Text(label, style: const TextStyle(fontSize: 13, color: AppColors.textMid))),
        Text(value, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.textDark)),
      ],
    );
  }
}

// ── Meal card for real NutritionResult data ───────────────────────────────────
class _MealResultCard extends StatelessWidget {
  final NutritionResult meal;
  const _MealResultCard({required this.meal});

  @override
  Widget build(BuildContext context) {
    final total = meal.protein + meal.carbs + meal.fat;
    final pPct  = total == 0 ? 0.0 : meal.protein / total;
    final cPct  = total == 0 ? 0.0 : meal.carbs   / total;
    final fPct  = total == 0 ? 0.0 : meal.fat      / total;
    final h     = meal.loggedAt.hour;
    final min   = meal.loggedAt.minute.toString().padLeft(2, '0');
    final period = h >= 12 ? 'PM' : 'AM';
    final h12   = h % 12 == 0 ? 12 : h % 12;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.surface, borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderLight),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.06), blurRadius: 12)],
      ),
      child: Row(
        children: [
          Container(
            width: 48, height: 48,
            decoration: BoxDecoration(color: AppColors.surfaceAlt, borderRadius: BorderRadius.circular(14)),
            child: Icon(
              meal.source == 'voice' ? Icons.mic_rounded : Icons.camera_alt_rounded,
              color: AppColors.primary, size: 22,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(meal.displayName,
                          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.textDark),
                          overflow: TextOverflow.ellipsis),
                    ),
                    Text('${meal.calories} kcal',
                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.primary)),
                  ],
                ),
                const SizedBox(height: 2),
                Text('$h12:$min $period · ${meal.source == 'voice' ? 'Voice' : 'Scan'}',
                    style: const TextStyle(fontSize: 12, color: AppColors.textLight)),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: SizedBox(
                    height: 4,
                    child: Row(
                      children: [
                        Expanded(flex: (pPct * 100).round(), child: Container(color: AppColors.protein)),
                        Expanded(flex: (cPct * 100).round(), child: Container(color: AppColors.carbs)),
                        Expanded(flex: (fPct * 100).round(), child: Container(color: AppColors.fat)),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyMealsView extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      height: 120,
      margin: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.surface, borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.borderLight),
      ),
      child: const Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text('🍽️', style: TextStyle(fontSize: 32)),
          SizedBox(height: 8),
          Text('No meals logged yet today',
              style: TextStyle(fontSize: 14, color: AppColors.textMid)),
        ],
      ),
    );
  }
}

// ── Ring painter ──────────────────────────────────────────────────────────────
class _RingPainter extends CustomPainter {
  final double progress;
  const _RingPainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 10;
    final paint  = Paint()..strokeWidth = 12..style = PaintingStyle.stroke..strokeCap = StrokeCap.round;
    paint.color  = Colors.white.withOpacity(0.2);
    canvas.drawCircle(center, radius, paint);
    paint.color  = Colors.white;
    canvas.drawArc(Rect.fromCircle(center: center, radius: radius), -pi / 2, 2 * pi * progress, false, paint);
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.progress != progress;
}

// ── Small widgets ─────────────────────────────────────────────────────────────
class _MacroBar extends StatelessWidget {
  final String label; final int value, target; final Color color;
  const _MacroBar({required this.label, required this.value, required this.target, required this.color});

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      Row(children: [
        Expanded(child: Text(label, style: const TextStyle(fontSize: 12, color: Colors.white70, fontWeight: FontWeight.w500))),
        Text('${value}g', style: const TextStyle(fontSize: 12, color: Colors.white, fontWeight: FontWeight.w700)),
      ]),
      const SizedBox(height: 4),
      ClipRRect(
        borderRadius: BorderRadius.circular(4),
        child: SizedBox(
          height: 5,
          child: LinearProgressIndicator(
            value: (value / target).clamp(0.0, 1.0),
            backgroundColor: Colors.white.withOpacity(0.2),
            valueColor: AlwaysStoppedAnimation(color),
          ),
        ),
      ),
    ]);
  }
}

class _MacroPillWhite extends StatelessWidget {
  final String label, value; final Color color;
  const _MacroPillWhite({required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 30, padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(color: Colors.white.withOpacity(0.15), borderRadius: BorderRadius.circular(100)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Container(width: 8, height: 8, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 6),
        Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.white70)),
        const SizedBox(width: 4),
        Text(value, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Colors.white)),
      ]),
    );
  }
}

class _QuickActionCard extends StatelessWidget {
  final IconData icon; final Color iconBg, iconColor; final String label; final VoidCallback onTap;
  const _QuickActionCard({required this.icon, required this.iconBg, required this.iconColor, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 100,
        decoration: BoxDecoration(
          color: AppColors.surface, borderRadius: BorderRadius.circular(24),
          border: Border.all(color: AppColors.borderLight, width: 1.5),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.06), blurRadius: 16)],
        ),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Container(
            width: 44, height: 44,
            decoration: BoxDecoration(color: iconBg, borderRadius: BorderRadius.circular(14)),
            child: Icon(icon, color: iconColor, size: 22),
          ),
          const SizedBox(height: 8),
          Text(label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.textDark)),
        ]),
      ),
    );
  }
}

class _IconBtn extends StatelessWidget {
  final IconData icon; final VoidCallback onTap;
  const _IconBtn({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 40, height: 40,
        decoration: BoxDecoration(
          color: AppColors.surface, borderRadius: BorderRadius.circular(12),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.08), blurRadius: 8)],
        ),
        child: Icon(icon, color: AppColors.textDark, size: 20),
      ),
    );
  }
}