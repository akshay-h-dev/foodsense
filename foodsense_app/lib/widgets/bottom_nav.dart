import 'package:flutter/material.dart';
import '../navigation.dart';
import '../theme/app_theme.dart';

/// Shared bottom navigation bar.
/// Uses [navTap] from navigation.dart — no callbacks needed from parent screens.
class BottomNav extends StatelessWidget {
  final int currentIndex;
  const BottomNav({super.key, required this.currentIndex});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 64,
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: const Border(top: BorderSide(color: AppColors.borderLight)),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.06),
              blurRadius: 20,
              offset: const Offset(0, -4)),
        ],
      ),
      child: Row(
        children: [
          _NavItem(icon: Icons.home_rounded,    label: 'Home',    active: currentIndex == 0, onTap: () => navTap(0)),
          _NavItem(icon: Icons.history_rounded, label: 'History', active: currentIndex == 1, onTap: () => navTap(1)),
          _NavItem(icon: Icons.person_rounded,  label: 'Profile', active: currentIndex == 3, onTap: () => navTap(3)),
          _NavItem(icon: Icons.add_shopping_cart,  label: 'Shop', active: currentIndex == 2, onTap: () => navTap(2)),
        ],
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final IconData icon;
  final String   label;
  final bool     active;
  final VoidCallback onTap;
  const _NavItem({required this.icon, required this.label, required this.active, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 42, height: 32,
              decoration: BoxDecoration(
                color: active ? AppColors.primaryLight : Colors.transparent,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, size: 22,
                  color: active ? AppColors.primary : AppColors.textLight),
            ),
            const SizedBox(height: 2),
            AnimatedDefaultTextStyle(
              duration: const Duration(milliseconds: 200),
              style: TextStyle(
                fontSize: 11,
                fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                color: active ? AppColors.primary : AppColors.textLight,
              ),
              child: Text(label),
            ),
          ],
        ),
      ),
    );
  }
}