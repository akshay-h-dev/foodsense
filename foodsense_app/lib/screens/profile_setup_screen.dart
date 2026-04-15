import 'package:flutter/material.dart';
import 'package:foodsense/services/prefs_service.dart';
import '../navigation.dart';
import '../services/firestore_service.dart';
import '../theme/app_theme.dart';

class ProfileSetupScreen extends StatefulWidget {
  const ProfileSetupScreen({super.key});

  @override
  State<ProfileSetupScreen> createState() => _ProfileSetupScreenState();
}

class _ProfileSetupScreenState extends State<ProfileSetupScreen> {
  final _nameCtrl   = TextEditingController();
  final _ageCtrl    = TextEditingController();
  final _weightCtrl = TextEditingController();
  final _heightCtrl = TextEditingController();

  String  _goal         = 'maintain'; // 'lose' | 'maintain' | 'gain'
  String  _activity     = 'moderate'; // 'sedentary' | 'moderate' | 'active'
  bool    _activityOpen = false;
  bool    _saving       = false;
  String? _error;

  static const _goals = [
    ('lose',     'Lose weight'),
    ('maintain', 'Maintain'),
    ('gain',     'Gain muscle'),
  ];

  static const _activities = [
    ('sedentary', 'Sedentary',  'Little or no exercise'),
    ('moderate',  'Moderate',   'Light exercise 3–5 days/week'),
    ('active',    'Active',     'Hard exercise 6–7 days/week'),
  ];

  @override
  void dispose() {
    _nameCtrl.dispose();
    _ageCtrl.dispose();
    _weightCtrl.dispose();
    _heightCtrl.dispose();
    super.dispose();
  }

  // ── Computed calorie preview ───────────────────────────────────────────────

  int get _estimatedTarget {
    final w = double.tryParse(_weightCtrl.text) ?? 70;
    final h = double.tryParse(_heightCtrl.text) ?? 170;
    final a = int.tryParse(_ageCtrl.text)        ?? 25;
    return UserProfile.calculateTarget(
      weightKg: w, heightCm: h, age: a,
      goal: _goal, activity: _activity,
    );
  }

  // ── Validation ─────────────────────────────────────────────────────────────

  String? _validate() {
    if (_nameCtrl.text.trim().isEmpty) return 'Please enter your name.';
    if (int.tryParse(_ageCtrl.text) == null) return 'Enter a valid age.';
    if (double.tryParse(_weightCtrl.text) == null) return 'Enter a valid weight.';
    if (double.tryParse(_heightCtrl.text) == null) return 'Enter a valid height.';
    return null;
  }

  // ── Save to Firestore ──────────────────────────────────────────────────────

  Future<void> _save() async {
    final err = _validate();
    if (err != null) { setState(() => _error = err); return; }

    setState(() { _saving = true; _error = null; });

    try {
      final profile = UserProfile(
        name:          _nameCtrl.text.trim(),
        age:           int.parse(_ageCtrl.text),
        weightKg:      double.parse(_weightCtrl.text),
        heightCm:      double.parse(_heightCtrl.text),
        goal:          _goal,
        activity:      _activity,
        calorieTarget: _estimatedTarget,
      );
      await PrefsService.setCalorieTarget(profile.calorieTarget);
      await PrefsService.setUserName(profile.name);
      await FirestoreService.instance.saveProfile(profile);
      if (!mounted) return;
      goToDashboard();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error  = 'Could not save profile. Check your connection.';
      });
    }
  }

  // ── Build ──────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            // Top bar with step indicator
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
              child: Row(
                children: [
                  _BackBtn(),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Row(
                      children: [
                        Expanded(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: const LinearProgressIndicator(
                              value: 0.5,
                              backgroundColor: AppColors.border,
                              color: AppColors.primary,
                              minHeight: 6,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        const Text('Step 1 of 2',
                            style: TextStyle(
                                fontSize: 12,
                                color: AppColors.textMid,
                                fontWeight: FontWeight.w500)),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 16),
                    const Text('Set up your profile',
                        style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textDark)),
                    const SizedBox(height: 6),
                    const Text(
                        'We\'ll calculate your daily nutrition targets '
                            'based on your info',
                        style: TextStyle(
                            fontSize: 14,
                            color: AppColors.textMid,
                            height: 1.6)),
                    const SizedBox(height: 24),

                    // ── Form fields ───────────────────────────────────────────
                    _FieldLabel('Your Name'),
                    _InputField(
                        controller: _nameCtrl,
                        placeholder: 'e.g. Alex Johnson'),
                    const SizedBox(height: 16),

                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _FieldLabel('Age'),
                              _InputField(
                                  controller: _ageCtrl,
                                  placeholder: '25',
                                  numeric: true,
                                  onChanged: (_) => setState(() {})),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _FieldLabel('Weight (kg)'),
                              _InputField(
                                  controller: _weightCtrl,
                                  placeholder: '70',
                                  numeric: true,
                                  onChanged: (_) => setState(() {})),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    _FieldLabel('Height (cm)'),
                    _InputField(
                        controller: _heightCtrl,
                        placeholder: '175',
                        numeric: true,
                        onChanged: (_) => setState(() {})),
                    const SizedBox(height: 24),

                    // ── Goal selector ─────────────────────────────────────────
                    _FieldLabel('Your Goal'),
                    const SizedBox(height: 10),
                    Row(
                      children: _goals.map((g) {
                        final (key, label) = g;
                        final isLast = key == _goals.last.$1;
                        return Expanded(
                          child: Padding(
                            padding: EdgeInsets.only(right: isLast ? 0 : 8),
                            child: GestureDetector(
                              onTap: () =>
                                  setState(() { _goal = key; }),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 200),
                                height: 48,
                                decoration: BoxDecoration(
                                  color: _goal == key
                                      ? AppColors.primary
                                      : AppColors.surface,
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: _goal == key
                                        ? AppColors.primary
                                        : AppColors.border,
                                    width: 1.5,
                                  ),
                                ),
                                child: Center(
                                  child: Text(label,
                                      style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                          color: _goal == key
                                              ? Colors.white
                                              : AppColors.textMid)),
                                ),
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 24),

                    // ── Activity level dropdown ────────────────────────────────
                    _FieldLabel('Activity Level'),
                    const SizedBox(height: 8),
                    GestureDetector(
                      onTap: () =>
                          setState(() => _activityOpen = !_activityOpen),
                      child: Container(
                        height: 52,
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                              color: AppColors.border, width: 1.5),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                _activities
                                    .firstWhere((a) => a.$1 == _activity)
                                    .$2,
                                style: const TextStyle(
                                    fontSize: 15,
                                    color: AppColors.textDark),
                              ),
                            ),
                            AnimatedRotation(
                              duration: const Duration(milliseconds: 200),
                              turns: _activityOpen ? 0.5 : 0,
                              child: const Icon(
                                  Icons.keyboard_arrow_down_rounded,
                                  color: AppColors.textMid),
                            ),
                          ],
                        ),
                      ),
                    ),

                    if (_activityOpen) ...[
                      const SizedBox(height: 4),
                      Container(
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                              color: AppColors.border, width: 1.5),
                          boxShadow: [
                            BoxShadow(
                                color: Colors.black.withOpacity(0.12),
                                blurRadius: 32)
                          ],
                        ),
                        child: Column(
                          children: _activities.asMap().entries.map((e) {
                            final (key, label, desc) = e.value;
                            final isLast = e.key == _activities.length - 1;
                            return GestureDetector(
                              onTap: () => setState(() {
                                _activity     = key;
                                _activityOpen = false;
                              }),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 16, vertical: 12),
                                decoration: BoxDecoration(
                                  color: _activity == key
                                      ? AppColors.primaryLight
                                      : Colors.transparent,
                                  border: isLast
                                      ? null
                                      : const Border(
                                      bottom: BorderSide(
                                          color: AppColors.borderLight)),
                                ),
                                child: Column(
                                  crossAxisAlignment:
                                  CrossAxisAlignment.start,
                                  children: [
                                    Text(label,
                                        style: TextStyle(
                                            fontSize: 15,
                                            fontWeight: _activity == key
                                                ? FontWeight.w600
                                                : FontWeight.w400,
                                            color: _activity == key
                                                ? AppColors.primary
                                                : AppColors.textDark)),
                                    const SizedBox(height: 2),
                                    Text(desc,
                                        style: const TextStyle(
                                            fontSize: 12,
                                            color: AppColors.textLight)),
                                  ],
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                    ],
                    const SizedBox(height: 24),

                    // ── Live calorie target preview ────────────────────────────
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.primaryLight,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                            color: AppColors.primaryBorder),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 44, height: 44,
                            decoration: BoxDecoration(
                              color: AppColors.primary,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Center(
                                child: Text('🔥',
                                    style: TextStyle(fontSize: 20))),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('Estimated Daily Target',
                                    style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.textDark)),
                                const SizedBox(height: 2),
                                // Updates live as fields change
                                Text('~$_estimatedTarget kcal / day',
                                    style: const TextStyle(
                                        fontSize: 13,
                                        color: AppColors.textMid)),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // ── Error ─────────────────────────────────────────────────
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

                    // ── Save button ───────────────────────────────────────────
                    SizedBox(
                      width: double.infinity, height: 52,
                      child: ElevatedButton(
                        onPressed: _saving ? null : _save,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          disabledBackgroundColor:
                          AppColors.primary.withOpacity(0.6),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16)),
                          elevation: 0,
                        ),
                        child: _saving
                            ? const SizedBox(
                            width: 22, height: 22,
                            child: CircularProgressIndicator(
                                color: Colors.white, strokeWidth: 2.5))
                            : const Text('Calculate My Targets →',
                            style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700)),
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

// ── Small shared widgets ──────────────────────────────────────────────────────

class _FieldLabel extends StatelessWidget {
  final String text;
  const _FieldLabel(this.text);

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(text,
        style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: AppColors.textDark)),
  );
}

class _InputField extends StatelessWidget {
  final TextEditingController controller;
  final String placeholder;
  final bool numeric;
  final ValueChanged<String>? onChanged;
  const _InputField({
    required this.controller,
    required this.placeholder,
    this.numeric = false,
    this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 52,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border, width: 1.5),
      ),
      child: TextField(
        controller: controller,
        keyboardType:
        numeric ? TextInputType.number : TextInputType.text,
        onChanged: onChanged,
        decoration: InputDecoration(
          hintText: placeholder,
          hintStyle:
          const TextStyle(color: AppColors.textLight),
          contentPadding: const EdgeInsets.symmetric(horizontal: 16),
          border: InputBorder.none,
        ),
        style: const TextStyle(
            fontSize: 15, color: AppColors.textDark),
      ),
    );
  }
}

class _BackBtn extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: goBack,
      child: Container(
        width: 40, height: 40,
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withOpacity(0.08), blurRadius: 8)
          ],
        ),
        child: const Icon(Icons.arrow_back_rounded,
            color: AppColors.textDark, size: 20),
      ),
    );
  }
}