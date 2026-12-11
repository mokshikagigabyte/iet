import 'package:flutter/material.dart';
import '../utils/app_colors.dart';
import '../utils/app_strings.dart';
import '../utils/app_icons.dart';

class CommonBottomNav extends StatelessWidget {
  final int currentIndex;
  final Function(int) onTap;

  const CommonBottomNav({
    super.key,
    required this.currentIndex,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return BottomNavigationBar(
      currentIndex: currentIndex,
      onTap: onTap,
      type: BottomNavigationBarType.fixed,
      backgroundColor: AppColors.bgCream,
      selectedItemColor: AppColors.primaryGreen,
      unselectedItemColor: AppColors.primaryGreen.withOpacity(0.5),
      selectedFontSize: 10,
      unselectedFontSize: 10,
      showUnselectedLabels: true,
      items: [
        BottomNavigationBarItem(
          icon: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            decoration: BoxDecoration(
              color: currentIndex == 0 ? AppColors.lightTan : AppColors.transparent,
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Icon(AppIcons.home),
          ),
          label: AppStrings.navHome,
        ),
        const BottomNavigationBarItem(icon: Icon(AppIcons.explore), label: AppStrings.navExplore),
        const BottomNavigationBarItem(icon: Icon(AppIcons.askAi), label: AppStrings.navAskAi),
        const BottomNavigationBarItem(icon: Icon(AppIcons.myTrip), label: AppStrings.navMyTrip),
        const BottomNavigationBarItem(icon: Icon(AppIcons.profile), label: AppStrings.navProfile),
      ],
    );
  }
}