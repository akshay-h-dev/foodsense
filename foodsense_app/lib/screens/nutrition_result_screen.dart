import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import '../navigation.dart';
import '../models/nutrition_result.dart';
import '../services/firestore_service.dart';
import '../theme/app_theme.dart';

/// Displays the nutrition breakdown returned by the Flask API.
///
/// Responsibilities:
///  - Render calories, macros grid, and proportion bar (all from [NutritionResult]).
///  - "Add to Today's Log" → saves the entry to Firestore and returns to dashboard.
///  - "Tap to hear results" → uses [FlutterTts] to read [NutritionResult.ttsString] aloud.
class NutritionResultScreen extends StatefulWidget {
  final NutritionResult result;

  const NutritionResultScreen({super.key, required this.result});

  @override
  State<NutritionResultScreen> createState() => _NutritionResultScreenState();
}

class _NutritionResultScreenState extends State<NutritionResultScreen>
    with SingleTickerProviderStateMixin {
  // ── State ──────────────────────────────────────────────────────────────────
  bool    _added    = false;
  bool    _saving   = false;
  bool    _speaking = false;
  String? _error;

  final _tts = FlutterTts();

  late AnimationController _barCtrl;
  late Animation<double>   _barAnim;

  // ── Convenience shorthand ──────────────────────────────────────────────────
  int _grams = 100; // only used for scan results (per-100g)
  NutritionResult get r =>
      widget.result.per == '100g' ? widget.result.scaledToGrams(_grams) : widget.result;

  @override
  void initState() {
    super.initState();
    _barCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 900));
    _barAnim = CurvedAnimation(parent: _barCtrl, curve: Curves.easeOut);
    Future.delayed(const Duration(milliseconds: 200),
            () => _barCtrl.forward());
    _initTts();
  }

  @override
  void dispose() {
    _barCtrl.dispose();
    _tts.stop();
    super.dispose();
  }

  Future<void> _initTts() async {
    await _tts.setLanguage('en-IN');
    await _tts.setSpeechRate(0.45);
    await _tts.setVolume(1.0);
    _tts.setCompletionHandler(() {
      if (mounted) setState(() => _speaking = false);
    });
  }

  // ── TTS readout ────────────────────────────────────────────────────────────

  Future<void> _speak() async {
    if (_speaking) {
      await _tts.stop();
      setState(() => _speaking = false);
      return;
    }
    setState(() => _speaking = true);
    await _tts.speak(r.ttsString);
  }

  // ── Save to Firestore ─────────────────────────────────────────────────────

  Future<void> _addToLog() async {
    setState(() { _saving = true; _error = null; });
    try {
      await FirestoreService.instance.logMeal(r);
      if (!mounted) return;
      setState(() { _added = true; _saving = false; });
      // Brief pause so user sees the "Added!" state, then go home
      await Future.delayed(const Duration(milliseconds: 1200));
      if (mounted) goToDashboard();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error  = 'Could not save meal. Check your connection.';
      });
    }
  }

  // ── Macro list ─────────────────────────────────────────────────────────────
  List<_MacroItem> get _macros => [
    _MacroItem('Protein', r.protein, r.proteinPct,
        AppColors.protein, AppColors.proteinBg),
    _MacroItem('Carbs',   r.carbs,   r.carbsPct,
        AppColors.carbs,   AppColors.carbsBg),
    _MacroItem('Fat',     r.fat,     r.fatPct,
        AppColors.fat,     AppColors.fatBg),
    _MacroItem('Fibre',   r.fibre,   r.fibrePct,
        AppColors.fibre,   AppColors.fibreBg),
  ];

  // ── Build ──────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            // Top bar
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: goBack,
                    child: Container(
                      width: 40, height: 40,
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [BoxShadow(
                            color: Colors.black.withOpacity(0.08),
                            blurRadius: 8)],
                      ),
                      child: const Icon(Icons.arrow_back_rounded,
                          color: AppColors.textDark, size: 20),
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Text('Nutrition Result',
                      style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textDark)),
                ],
              ),
            ),

            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Food image (placeholder — replace with cached network image
                    // keyed to the food name for a real product)
                    
                    const SizedBox(height: 16),

                    // ── Food name + confidence badge ──────────────────────────
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(r.displayName,
                              style: const TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.textDark,
                                  height: 1.2)),
                        ),
                        const SizedBox(width: 12),
                        Container(
                          height: 28,
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          decoration: BoxDecoration(
                            color: AppColors.primaryLight,
                            borderRadius: BorderRadius.circular(100),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.check_circle_rounded,
                                  size: 12, color: AppColors.primary),
                              SizedBox(width: 4),
                              
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Identified via ${r.source == 'voice' ? 'voice input' : 'camera scan'}'
                          ' · ${r.per}',
                      style: const TextStyle(
                          fontSize: 13, color: AppColors.textLight),
                    ),
                    const SizedBox(height: 16),

                    // Serving size toggle (only for scan results)
                    if (widget.result.per == '100g') ...[
                      Row(
                        children: [
                          _ServingChip(
                            label: '100g',
                            selected: _grams == 100,
                            onTap: () => setState(() => _grams = 100),
                          ),
                          const SizedBox(width: 10),
                          _ServingChip(
                            label: '200g',
                            selected: _grams == 200,
                            onTap: () => setState(() => _grams = 200),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                    ],

                    // ── Calorie + macro card ──────────────────────────────────
                    Container(
                      padding: const EdgeInsets.all(15),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(color: AppColors.borderLight),
                        boxShadow: [BoxShadow(
                            color: Colors.black.withOpacity(0.08),
                            blurRadius: 24)],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Animated calorie counter
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              TweenAnimationBuilder<double>(
                                tween: Tween(
                                    begin: 0,
                                    end: r.calories.toDouble()),
                                duration: const Duration(milliseconds: 700),
                                builder: (_, v, __) => Text(
                                  v.round().toString(),
                                  style: const TextStyle(
                                      fontSize: 52,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.textDark,
                                      height: 1),
                                ),
                              ),
                              const Padding(
                                padding:
                                EdgeInsets.only(bottom: 6, left: 6),
                                child: Text('kcal',
                                    style: TextStyle(
                                        fontSize: 16,
                                        color: AppColors.textMid)),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),

                          // Macro 2×2 grid
                          GridView.count(
                            crossAxisCount: 2,
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            mainAxisSpacing: 12,
                            crossAxisSpacing: 12,
                            childAspectRatio: 2.4,
                            children: _macros.map((m) => Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 14, vertical: 10),
                              decoration: BoxDecoration(
                                color: m.bgColor,
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 36, height: 36,
                                    decoration: BoxDecoration(
                                      color: m.color.withOpacity(0.13),
                                      borderRadius:
                                      BorderRadius.circular(10),
                                    ),
                                    child: Center(
                                      child: Container(
                                        width: 14, height: 14,
                                        decoration: BoxDecoration(
                                          color: m.color,
                                          shape: BoxShape.circle,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Column(
                                    crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                    mainAxisAlignment:
                                    MainAxisAlignment.center,
                                    children: [
                                      Text('${m.value}g',
                                          style: TextStyle(
                                              fontSize: 18,
                                              fontWeight: FontWeight.w800,
                                              color: m.color)),
                                      Text(m.label,
                                          style: const TextStyle(
                                              fontSize: 11,
                                              color: AppColors.textLight,
                                              fontWeight: FontWeight.w500)),
                                    ],
                                  ),
                                ],
                              ),
                            )).toList(),
                          ),
                          const SizedBox(height: 16),

                          // Animated proportion bar
                          const Text('Macro proportion',
                              style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textMid)),
                          const SizedBox(height: 8),
                          AnimatedBuilder(
                            animation: _barAnim,
                            builder: (_, __) => ClipRRect(
                              borderRadius: BorderRadius.circular(100),
                              child: SizedBox(
                                height: 12,
                                child: Row(
                                  children: _macros.map((m) => Expanded(
                                    flex: ((m.pct == 0 ? 1 : m.pct) *
                                        _barAnim.value)
                                        .round(),
                                    child: Container(color: m.color),
                                  )).toList(),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          // Legend
                          Wrap(
                            spacing: 12, runSpacing: 8,
                            children: _macros.map((m) => Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                    width: 8, height: 8,
                                    decoration: BoxDecoration(
                                        color: m.color,
                                        shape: BoxShape.circle)),
                                const SizedBox(width: 4),
                                Text('${m.label} ',
                                    style: const TextStyle(
                                        fontSize: 12,
                                        color: AppColors.textMid)),
                                Text('${m.pct}%',
                                    style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.textDark)),
                              ],
                            )).toList(),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),

                    // ── TTS button ────────────────────────────────────────────
                    GestureDetector(
                      onTap: _speak,
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        height: 44, width: double.infinity,
                        decoration: BoxDecoration(
                          color: _speaking
                              ? AppColors.primaryLight
                              : AppColors.surfaceAlt,
                          borderRadius: BorderRadius.circular(14),
                          border: _speaking
                              ? Border.all(
                              color: AppColors.primary, width: 1.5)
                              : null,
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              _speaking
                                  ? Icons.stop_circle_rounded
                                  : Icons.volume_up_rounded,
                              size: 18,
                              color: _speaking
                                  ? AppColors.primary
                                  : AppColors.textMid,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              _speaking
                                  ? 'Tap to stop'
                                  : 'Tap to hear results',
                              style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: _speaking
                                      ? AppColors.primary
                                      : AppColors.textMid),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // ── Error banner ──────────────────────────────────────────
                    if (_error != null) ...[
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEF2F2),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                              color: const Color(0xFFFECACA), width: 1.5),
                        ),
                        child: Text(_error!,
                            style: const TextStyle(
                                fontSize: 13, color: Color(0xFFDC2626))),
                      ),
                      const SizedBox(height: 12),
                    ],

                    // ── Add to log button ─────────────────────────────────────
                    GestureDetector(
                      onTap: (_added || _saving) ? null : _addToLog,
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 300),
                        height: 52, width: double.infinity,
                        decoration: BoxDecoration(
                          color: _added ? AppColors.primaryLight : null,
                          gradient: _added
                              ? null
                              : const LinearGradient(
                            colors: [
                              AppColors.primary,
                              AppColors.primaryDark
                            ],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: _added
                              ? []
                              : [
                            BoxShadow(
                                color: AppColors.primary
                                    .withOpacity(0.35),
                                blurRadius: 20),
                          ],
                        ),
                        child: Center(
                          child: _saving
                              ? const SizedBox(
                              width: 22, height: 22,
                              child: CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2.5))
                              : Row(
                            mainAxisAlignment:
                            MainAxisAlignment.center,
                            children: _added
                                ? const [
                              Icon(Icons.check_circle_rounded,
                                  size: 20,
                                  color: AppColors.primary),
                              SizedBox(width: 8),
                              Text('Added to log!',
                                  style: TextStyle(
                                      fontSize: 16,
                                      fontWeight:
                                      FontWeight.w700,
                                      color: AppColors.primary)),
                            ]
                                : const [
                              Text("Add to Today's Log",
                                  style: TextStyle(
                                      fontSize: 16,
                                      fontWeight:
                                      FontWeight.w700,
                                      color: Colors.white)),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Retry / correction link
                    GestureDetector(
                      onTap: goToVoice,
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.refresh_rounded,
                              size: 16, color: AppColors.textLight),
                          SizedBox(width: 6),
                          Text('Not the right food?',
                              style: TextStyle(
                                  fontSize: 13,
                                  color: AppColors.textLight,
                                  fontWeight: FontWeight.w500)),
                        ],
                      ),
                    ),
                    const SizedBox(height: 32),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Internal data class ───────────────────────────────────────────────────────
class _MacroItem {
  final String label;
  final int value;
  final int pct;
  final Color color;
  final Color bgColor;
  const _MacroItem(this.label, this.value, this.pct, this.color, this.bgColor);
}

class _ServingChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _ServingChip(
      {required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        height: 34,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: selected ? AppColors.primaryLight : AppColors.surfaceAlt,
          borderRadius: BorderRadius.circular(100),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.border,
            width: 1.4,
          ),
        ),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: selected ? AppColors.primary : AppColors.textMid,
            ),
          ),
        ),
      ),
    );
  }
}