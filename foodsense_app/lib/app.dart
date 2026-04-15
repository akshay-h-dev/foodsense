import 'dart:io';

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'navigation.dart';
import 'theme/app_theme.dart';
import 'models/nutrition_result.dart';
import 'screens/onboarding_screen.dart';
import 'screens/signin_screen.dart';
import 'screens/profile_setup_screen.dart';
import 'screens/dashboard_screen.dart';
import 'screens/scan_food_screen.dart';
import 'screens/voice_input_screen.dart';
import 'screens/nutrition_result_screen.dart';
import 'screens/meal_history_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/describe_screen.dart';
import 'screens/shop_screen.dart';

class FoodSenseApp extends StatelessWidget {
  const FoodSenseApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'FoodSense',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      navigatorKey: navigatorKey,         // from navigation.dart
      home: StreamBuilder<User?>(
        stream: FirebaseAuth.instance.authStateChanges(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const _SplashScreen();
          }
          return snapshot.hasData
              ? const DashboardScreen()
              : const OnboardingScreen();
        },
      ),
      onGenerateRoute: _generateRoute,
    );
  }
}


// ── Route factory ─────────────────────────────────────────────────────────────
Route<dynamic> _generateRoute(RouteSettings settings) {
  //final args = settings.arguments as Map<String, dynamic>? ?? {};
  Widget page;

  switch (settings.name) {
    case Routes.onboarding:
      page = const OnboardingScreen();
      break;
    case Routes.signIn:
      page = const SignInScreen();
      break;
    case Routes.profileSetup:
      page = const ProfileSetupScreen();
      break;
    case Routes.dashboard:
      page = const DashboardScreen();
      break;
    case Routes.scanFood:
      page = const ScanFoodScreen();
      break;
    case Routes.voiceInput:
      page = const VoiceInputScreen();
      break;
    case Routes.nutritionResult:
      final args = settings.arguments as Map<String, dynamic>?;
      final result = args?['result'] as NutritionResult?;
      page = result != null
          ? NutritionResultScreen(result: result)
          : const OnboardingScreen();
      break;
    case Routes.mealHistory:
      page = const MealHistoryScreen();
      break;
    case Routes.profile:
      page = const ProfileScreen();
      break;
    case Routes.describe:
      final image = settings.arguments as File?;
      page = DescribeScreen(image: image);
      break;
    case Routes.shop:
      page = const ShopScreen();
    default:
      page = const OnboardingScreen();
  }

  return PageRouteBuilder(
    settings: settings,
    pageBuilder: (_, __, ___) => page,
    transitionDuration:        const Duration(milliseconds: 300),
    reverseTransitionDuration: const Duration(milliseconds: 250),
    transitionsBuilder: (_, anim, __, child) {
      final slide = Tween<Offset>(
        begin: const Offset(1.0, 0.0), end: Offset.zero,
      ).animate(CurvedAnimation(parent: anim, curve: Curves.easeOutCubic));
      final fade = Tween<double>(begin: 0.0, end: 1.0)
          .animate(CurvedAnimation(parent: anim, curve: Curves.easeIn));
      return FadeTransition(
          opacity: fade, child: SlideTransition(position: slide, child: child));
    },
  );
}

// ── Splash ────────────────────────────────────────────────────────────────────
class _SplashScreen extends StatelessWidget {
  const _SplashScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 72, height: 72,
              decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Icon(Icons.eco_rounded, color: Colors.white, size: 40),
            ),
            const SizedBox(height: 24),
            const CircularProgressIndicator(
                color: AppColors.primary, strokeWidth: 2),
          ],
        ),
      ),
    );
  }
}
