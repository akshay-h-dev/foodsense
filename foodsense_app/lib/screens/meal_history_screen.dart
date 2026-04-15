import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../navigation.dart';
import '../models/meal_model.dart';
import '../models/nutrition_result.dart';
import '../services/firestore_service.dart';
import '../theme/app_theme.dart';
import '../widgets/bottom_nav.dart';
import '../widgets/meal_card.dart';

enum _Tab { today, week, month }

class MealHistoryScreen extends StatefulWidget {
  const MealHistoryScreen({super.key});

  @override
  State<MealHistoryScreen> createState() => _MealHistoryScreenState();
}

class _MealHistoryScreenState extends State<MealHistoryScreen> {
  _Tab _tab = _Tab.today;

  Future<Map<String, List<NutritionResult>>> _loadWeekData() async {
    final groups = <String, List<NutritionResult>>{};
    final now    = DateTime.now();

    final futures = List<Future<void>>.generate(7, (i) {
      final day = now.subtract(Duration(days: i + 1));
      return FirestoreService.instance.getMealsForDay(day).then((meals) {
        if (meals.isNotEmpty) {
          final label = DateFormat('EEEE, MMM d').format(day);
          groups[label] = meals;
        }
      });
    });

    await Future.wait(futures);
    return groups;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 16),

                    // Header
                    Row(
                      children: [
                        const Expanded(
                          child: Text('Meal History',
                              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: AppColors.textDark)),
                        ),
                        _SmallIconBtn(icon: Icons.search_rounded),
                        const SizedBox(width: 8),
                        _SmallIconBtn(icon: Icons.tune_rounded),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Tab bar
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(color: AppColors.tabBg, borderRadius: BorderRadius.circular(16)),
                      child: Row(
                        children: [
                          _TabBtn(label: 'Today',      active: _tab == _Tab.today, onTap: () => setState(() => _tab = _Tab.today)),
                          _TabBtn(label: 'This Week',  active: _tab == _Tab.week,  onTap: () => setState(() => _tab = _Tab.week)),
                          _TabBtn(label: 'This Month', active: _tab == _Tab.month, onTap: () => setState(() => _tab = _Tab.month)),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    if (_tab == _Tab.today) _TodayTab()
                    else if (_tab == _Tab.week) _WeekTab(loader: _loadWeekData)
                    else _MonthTab(),

                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
            const BottomNav(currentIndex: 1),
          ],
        ),
      ),
    );
  }
}

// ── TODAY ─────────────────────────────────────────────────────────────────────

class _TodayTab extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<NutritionResult>>(
      stream: FirestoreService.instance.streamTodayMeals(),
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: 48),
              child: CircularProgressIndicator(color: AppColors.primary, strokeWidth: 2),
            ),
          );
        }

        final meals = snap.data ?? [];
        final total = meals.fold<int>(0, (s, m) => s + m.calories);
        final dateLabel = DateFormat('EEE, MMM d').format(DateTime.now());

        return StreamBuilder<UserProfile?>(
          stream: FirestoreService.instance.streamProfile(),
          builder: (context, profileSnap) {
            final target = profileSnap.data?.calorieTarget ?? 2000;

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _SummaryBanner(
                  leftLabel: 'Today · $dateLabel', leftValue: '$total kcal',
                  rightLabel: 'Target',             rightValue: '$target kcal',
                ),
                const SizedBox(height: 16),
                if (meals.isEmpty)
                  _EmptyState(
                    icon: '🍽️',
                    title: 'No meals logged today',
                    subtitle: 'Tap Scan or Voice to add your first meal',
                    onAction: goToScan,
                    actionLabel: 'Add a meal',
                  )
                else
                  ...meals.map((m) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _LiveMealCard(meal: m),
                  )),
              ],
            );
          },
        );
      },
    );
  }
}

// ── WEEK ──────────────────────────────────────────────────────────────────────

class _WeekTab extends StatefulWidget {
  final Future<Map<String, List<NutritionResult>>> Function() loader;
  const _WeekTab({required this.loader});

  @override
  State<_WeekTab> createState() => _WeekTabState();
}

class _WeekTabState extends State<_WeekTab> {
  late Future<Map<String, List<NutritionResult>>> _future;

  @override
  void initState() {
    super.initState();
    _future = widget.loader();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, List<NutritionResult>>>(
      future: _future,
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: 48),
              child: CircularProgressIndicator(color: AppColors.primary, strokeWidth: 2),
            ),
          );
        }

        final groups   = snap.data ?? {};
        final allMeals = groups.values.expand((m) => m).toList();
        final avgCal   = allMeals.isEmpty
            ? 0
            : allMeals.fold<int>(0, (s, m) => s + m.calories) ~/ 7;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Today's live total + 7-day avg
            StreamBuilder<List<NutritionResult>>(
              stream: FirestoreService.instance.streamTodayMeals(),
              builder: (context, todaySnap) {
                final todayTotal = (todaySnap.data ?? []).fold<int>(0, (s, m) => s + m.calories);
                final dateLabel  = DateFormat('EEE, MMM d').format(DateTime.now());
                return _SummaryBanner(
                  leftLabel:  'Today · $dateLabel', leftValue:  '$todayTotal kcal',
                  rightLabel: '7-day avg',           rightValue: '$avgCal kcal',
                );
              },
            ),
            const SizedBox(height: 20),

            // Real Firestore data
            if (groups.isEmpty)
              _EmptyState(
                icon: '📅',
                title: 'No history yet',
                subtitle: 'Your weekly meals will appear here as you log them',
              )
            else
              for (final entry in groups.entries) ...[
                _DayHeader(
                  date:  entry.key,
                  total: entry.value.fold<int>(0, (s, m) => s + m.calories),
                ),
                const SizedBox(height: 10),
                ...entry.value.map((m) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _LiveMealCard(meal: m),
                )),
                const SizedBox(height: 12),
              ],

            // Sample data divider + demo meals
            const _SampleDivider(),
            const SizedBox(height: 12),
            for (final group in sampleWeekGroups) ...[
              _DayHeader(date: group.date, total: group.total),
              const SizedBox(height: 10),
              ...group.meals.map((m) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: MealCard(meal: m),
              )),
              const SizedBox(height: 12),
            ],
          ],
        );
      },
    );
  }
}

// ── MONTH ─────────────────────────────────────────────────────────────────────

class _MonthTab extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return const _EmptyState(
      icon:     '📋',
      title:    'Limited data',
      subtitle: 'Keep logging meals daily to build your monthly history',
    );
  }
}

// ── Live meal card ────────────────────────────────────────────────────────────

class _LiveMealCard extends StatelessWidget {
  final NutritionResult meal;
  const _LiveMealCard({required this.meal});

  @override
  Widget build(BuildContext context) {
    final total  = meal.protein + meal.carbs + meal.fat;
    final pPct   = total == 0 ? 0.0 : meal.protein / total;
    final cPct   = total == 0 ? 0.0 : meal.carbs   / total;
    final fPct   = total == 0 ? 0.0 : meal.fat      / total;
    final h      = meal.loggedAt.hour;
    final min    = meal.loggedAt.minute.toString().padLeft(2, '0');
    final period = h >= 12 ? 'PM' : 'AM';
    final h12    = h % 12 == 0 ? 12 : h % 12;
    final tag    = meal.source == 'voice' ? 'Voice' : 'Scan';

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
            decoration: BoxDecoration(color: AppColors.primaryLight, borderRadius: BorderRadius.circular(14)),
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
                Row(children: [
                  Expanded(
                    child: Text(meal.displayName,
                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.textDark),
                        overflow: TextOverflow.ellipsis),
                  ),
                  Text('${meal.calories} kcal',
                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.primary)),
                ]),
                const SizedBox(height: 2),
                Text('$h12:$min $period · $tag',
                    style: const TextStyle(fontSize: 12, color: AppColors.textLight)),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: SizedBox(
                    height: 4,
                    child: Row(children: [
                      Expanded(flex: (pPct * 100).round(), child: Container(color: AppColors.protein)),
                      Expanded(flex: (cPct * 100).round(), child: Container(color: AppColors.carbs)),
                      Expanded(flex: (fPct * 100).round(), child: Container(color: AppColors.fat)),
                    ]),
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

// ── Shared sub-widgets ────────────────────────────────────────────────────────

class _DayHeader extends StatelessWidget {
  final String date; final int total;
  const _DayHeader({required this.date, required this.total});

  @override
  Widget build(BuildContext context) {
    return Row(children: [
      Expanded(child: Text(date,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.textDark))),
      Container(
        height: 26, padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(color: AppColors.primaryLight, borderRadius: BorderRadius.circular(100)),
        child: Center(child: Text('$total kcal',
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.primary))),
      ),
    ]);
  }
}

class _SummaryBanner extends StatelessWidget {
  final String leftLabel, leftValue, rightLabel, rightValue;
  const _SummaryBanner({required this.leftLabel, required this.leftValue,
    required this.rightLabel, required this.rightValue});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.primary, AppColors.primaryDark],
          begin: Alignment.topLeft, end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: AppColors.primary.withOpacity(0.3), blurRadius: 16)],
      ),
      child: Row(children: [
        Expanded(child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(leftLabel,  style: const TextStyle(fontSize: 12, color: Colors.white70, fontWeight: FontWeight.w500)),
            const SizedBox(height: 2),
            Text(leftValue,  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: Colors.white)),
          ],
        )),
        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text(rightLabel,  style: const TextStyle(fontSize: 12, color: Colors.white70)),
          const SizedBox(height: 2),
          Text(rightValue, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Colors.white)),
        ]),
      ]),
    );
  }
}

class _SampleDivider extends StatelessWidget {
  const _SampleDivider();

  @override
  Widget build(BuildContext context) {
    return Row(children: [
      const Expanded(child: Divider(color: AppColors.borderLight)),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(color: AppColors.surfaceAlt, borderRadius: BorderRadius.circular(100)),
          child: const Text('Sample data',
              style: TextStyle(fontSize: 11, color: AppColors.textLight, fontWeight: FontWeight.w500)),
        ),
      ),
      const Expanded(child: Divider(color: AppColors.borderLight)),
    ]);
  }
}

class _EmptyState extends StatelessWidget {
  final String icon, title, subtitle;
  final VoidCallback? onAction;
  final String?       actionLabel;
  const _EmptyState({required this.icon, required this.title, required this.subtitle,
    this.onAction, this.actionLabel});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 40),
      child: Center(
        child: Column(children: [
          Container(
            width: 88, height: 88,
            decoration: const BoxDecoration(color: AppColors.surfaceAlt, shape: BoxShape.circle),
            child: Center(child: Text(icon, style: const TextStyle(fontSize: 36))),
          ),
          const SizedBox(height: 16),
          Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.textDark)),
          const SizedBox(height: 6),
          Text(subtitle, textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 13, color: AppColors.textMid, height: 1.5)),
          if (onAction != null) ...[
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: onAction,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary, foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                elevation: 0,
              ),
              child: Text(actionLabel ?? 'Add meal',
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
            ),
          ],
        ]),
      ),
    );
  }
}

class _TabBtn extends StatelessWidget {
  final String label; final bool active; final VoidCallback onTap;
  const _TabBtn({required this.label, required this.active, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          height: 36,
          decoration: BoxDecoration(
            color: active ? AppColors.surface : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
            boxShadow: active ? [BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 8)] : [],
          ),
          child: Center(
            child: Text(label, style: TextStyle(
              fontSize: 13,
              fontWeight: active ? FontWeight.w700 : FontWeight.w500,
              color: active ? AppColors.textDark : AppColors.textMid,
            )),
          ),
        ),
      ),
    );
  }
}

class _SmallIconBtn extends StatelessWidget {
  final IconData icon;
  const _SmallIconBtn({required this.icon});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 40, height: 40,
      decoration: BoxDecoration(
        color: AppColors.surface, borderRadius: BorderRadius.circular(12),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.07), blurRadius: 8)],
      ),
      child: Icon(icon, color: AppColors.textMid, size: 20),
    );
  }
}