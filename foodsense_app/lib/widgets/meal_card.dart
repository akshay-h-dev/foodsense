import 'package:flutter/material.dart';
import '../models/meal_model.dart';
import '../theme/app_theme.dart';

/// Card for the legacy [Meal] model used in Meal History week/month tabs.
/// For today's real logged meals, use the [_MealResultCard] inside dashboard_screen.dart.
class MealCard extends StatelessWidget {
  final Meal meal;
  final bool showMiniBar;

  const MealCard({super.key, required this.meal, this.showMiniBar = true});

  @override
  Widget build(BuildContext context) {
    final total = meal.protein + meal.carbs + meal.fat;
    final pPct  = total == 0 ? 0.0 : meal.protein / total;
    final cPct  = total == 0 ? 0.0 : meal.carbs   / total;
    final fPct  = total == 0 ? 0.0 : meal.fat      / total;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderLight),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.06),
              blurRadius: 12,
              offset: const Offset(0, 2)),
        ],
      ),
      child: Row(
        children: [
          // Emoji icon
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: AppColors.surfaceAlt,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Center(
              child: Text(meal.emoji, style: const TextStyle(fontSize: 24)),
            ),
          ),
          const SizedBox(width: 12),

          // Info block
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        meal.name,
                        style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textDark),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Text(
                      '${meal.calories} kcal',
                      style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  meal.time,
                  style: const TextStyle(
                      fontSize: 12, color: AppColors.textLight),
                ),
                if (showMiniBar) ...[
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: SizedBox(
                      height: 4,
                      child: Row(
                        children: [
                          Expanded(
                              flex: (pPct * 100).round(),
                              child: Container(color: AppColors.protein)),
                          Expanded(
                              flex: (cPct * 100).round(),
                              child: Container(color: AppColors.carbs)),
                          Expanded(
                              flex: (fPct * 100).round(),
                              child: Container(color: AppColors.fat)),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}