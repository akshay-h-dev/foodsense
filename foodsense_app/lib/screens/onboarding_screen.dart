import 'package:flutter/material.dart';
import '../navigation.dart';
import '../theme/app_theme.dart';

class _Slide {
  final IconData icon;
  final Color    color;
  final Color    bgColor;
  final String   title;
  final String   subtitle;
  final String   imageUrl;
  const _Slide({required this.icon, required this.color, required this.bgColor,
    required this.title, required this.subtitle, required this.imageUrl});
}

const _slides = [
  _Slide(
    icon: Icons.camera_alt_rounded, color: AppColors.primary, bgColor: AppColors.primaryLight,
    title: 'Scan your meal',
    subtitle: 'Point your camera at any food and get instant nutrition info powered by AI.',
    imageUrl: 'https://images.unsplash.com/photo-1654683413645-d8d15189384c?crop=entropy&cs=tinysrgb&fit=max&fm=jpg&w=600',
  ),
  _Slide(
    icon: Icons.mic_rounded, color: AppColors.orange, bgColor: AppColors.orangeBg,
    title: 'Speak your ingredients',
    subtitle: 'Just say what you ate and let FoodSense calculate everything for you.',
    imageUrl: 'https://images.unsplash.com/photo-1649875951986-917ce191719f?crop=entropy&cs=tinysrgb&fit=max&fm=jpg&w=600',
  ),
  _Slide(
    icon: Icons.bar_chart_rounded, color: AppColors.primary, bgColor: AppColors.primaryLight,
    title: 'Track your health',
    subtitle: 'See your daily macros, calorie trends and nutrition goals at a glance.',
    imageUrl: 'https://images.unsplash.com/photo-1772683709393-f0cf8c226872?crop=entropy&cs=tinysrgb&fit=max&fm=jpg&w=600',
  ),
];

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  int _current = 0;

  void _next() {
    if (_current < _slides.length - 1) {
      setState(() => _current++);
    } else {
      goToSignIn();
    }
  }

  @override
  Widget build(BuildContext context) {
    final slide  = _slides[_current];
    final isLast = _current == _slides.length - 1;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            // Top bar
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              child: Row(
                children: [
                  _Logo(),
                  const Spacer(),
                  if (!isLast)
                    TextButton(
                      onPressed: goToSignIn,
                      child: const Text('Skip',
                          style: TextStyle(color: AppColors.textMid, fontSize: 14)),
                    ),
                ],
              ),
            ),

            // Slide image
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 350),
                child: ClipRRect(
                  key: ValueKey(_current),
                  borderRadius: BorderRadius.circular(20),
                  child: SizedBox(
                    height: 260, width: double.infinity,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        Image.network(slide.imageUrl, fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) =>
                                Container(color: AppColors.surfaceAlt)),
                        Container(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end:   Alignment.bottomCenter,
                              colors: [Colors.transparent, Colors.black.withOpacity(0.45)],
                              stops: const [0.4, 1.0],
                            ),
                          ),
                        ),
                        Positioned(
                          top: 12, right: 12,
                          child: Container(
                            width: 52, height: 52,
                            decoration: BoxDecoration(
                              color: slide.color,
                              borderRadius: BorderRadius.circular(16),
                              boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.25), blurRadius: 16)],
                            ),
                            child: Icon(slide.icon, color: Colors.white, size: 26),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),

            // Text + dots
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 300),
                  child: Column(
                    key: ValueKey('text$_current'),
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 24),
                      Text(slide.title,
                          style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w700,
                              color: AppColors.textDark, height: 1.25)),
                      const SizedBox(height: 12),
                      Text(slide.subtitle,
                          style: const TextStyle(fontSize: 15, color: AppColors.textMid, height: 1.6)),
                      const SizedBox(height: 20),
                      Row(
                        children: List.generate(_slides.length, (i) => GestureDetector(
                          onTap: () => setState(() => _current = i),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 250),
                            width:  i == _current ? 28 : 8,
                            height: 8,
                            margin: const EdgeInsets.only(right: 6),
                            decoration: BoxDecoration(
                              color: i == _current ? AppColors.primary : const Color(0xFFD1D5DB),
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                        )),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // Bottom buttons
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
              child: Column(
                children: [
                  SizedBox(
                    width: double.infinity, height: 52,
                    child: ElevatedButton(
                      onPressed: _next,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        elevation: 0,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(isLast ? 'Get Started' : 'Next',
                              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                          const SizedBox(width: 6),
                          const Icon(Icons.chevron_right_rounded),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),

                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Logo extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 36, height: 36,
          decoration: BoxDecoration(
              color: AppColors.primary, borderRadius: BorderRadius.circular(10)),
          child: const Icon(Icons.eco_rounded, color: Colors.white, size: 20),
        ),
        const SizedBox(width: 8),
        const Text('FoodSense',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.textDark)),
      ],
    );
  }
}