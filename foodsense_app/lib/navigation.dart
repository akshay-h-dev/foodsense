import 'dart:io';

import 'package:flutter/material.dart';
import 'models/nutrition_result.dart';

// ── Global navigator key — set once in app.dart ───────────────────────────────
final navigatorKey = GlobalKey<NavigatorState>();

NavigatorState get _nav => navigatorKey.currentState!;

// ── Route name constants ──────────────────────────────────────────────────────
class Routes {
  static const onboarding      = '/';
  static const signIn          = '/signin';
  static const profileSetup    = '/profile-setup';
  static const dashboard       = '/dashboard';
  static const scanFood        = '/scan';
  static const voiceInput      = '/voice';
  static const nutritionResult = '/nutrition-result';
  static const mealHistory     = '/history';
  static const profile         = '/profile';
  static const describe = '/describe';
  static const shop = '/shop';
}

// ── Navigation helpers (imported by screens) ──────────────────────────────────
void goToSignIn()       => _nav.pushReplacementNamed(Routes.signIn);
void goToProfileSetup() => _nav.pushNamed(Routes.profileSetup);
void goToDashboard()    => _nav.pushNamedAndRemoveUntil(Routes.dashboard, (_) => false);
void goToScan()         => _nav.pushNamed(Routes.scanFood);
void goToVoice()        => _nav.pushNamed(Routes.voiceInput);
void goToHistory()      => _nav.pushReplacementNamed(Routes.mealHistory);
void goToProfile()      => _nav.pushReplacementNamed(Routes.profile);
void goToOnboarding()   => _nav.pushNamedAndRemoveUntil(Routes.onboarding, (_) => false);
void goBack()           => _nav.pop();
void goToDescribe({File? image})     => _nav.pushNamed(Routes.describe, arguments: image);
void goToShop()         => _nav.pushNamed(Routes.shop);


void goToResult(NutritionResult result) {
  _nav.pushNamed(Routes.nutritionResult, arguments: {'result': result});
}

/// Called by BottomNav — switches between the three main tabs.
void navTap(int idx) {
  const tabs = [Routes.dashboard, Routes.mealHistory, Routes.shop, Routes.profile];
  if (idx >= 0 && idx < tabs.length) {
    _nav.pushReplacementNamed(tabs[idx]);
  }
}