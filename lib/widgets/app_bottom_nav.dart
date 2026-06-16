// lib/widgets/app_bottom_nav.dart
import 'package:flutter/material.dart';
import '../core/constants/app_colors.dart';

class AppBottomNav extends StatelessWidget {
  final int     currentIndex;
  final void Function(int) onTap;

  const AppBottomNav({
    super.key,
    required this.currentIndex,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return BottomNavigationBar(
      currentIndex:          currentIndex,
      onTap:                 onTap,
      type:                  BottomNavigationBarType.fixed,
      backgroundColor:       AppColors.white,
      selectedItemColor:     AppColors.primary,
      unselectedItemColor:   AppColors.textHint,
      selectedLabelStyle:    const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
      unselectedLabelStyle:  const TextStyle(fontSize: 11),
      elevation:             12,
      items: const [
        BottomNavigationBarItem(
          icon: Icon(Icons.home_outlined),
          activeIcon: Icon(Icons.home),
          label: 'Home',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.history_outlined),
          activeIcon: Icon(Icons.history),
          label: 'History',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.notifications_outlined),
          activeIcon: Icon(Icons.notifications),
          label: 'Notifications',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.person_outline),
          activeIcon: Icon(Icons.person),
          label: 'Profile',
        ),
      ],
    );
  }
}
