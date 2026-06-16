// lib/widgets/main_shell.dart
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../core/constants/app_colors.dart';
import 'app_bottom_nav.dart';

class MainShell extends StatelessWidget {
  final Widget child;
  const MainShell({super.key, required this.child});

  static const _routes = ['/home', '/history', '/notifications', '/profile'];

  int _indexFor(BuildContext context) {
    final loc = GoRouterState.of(context).matchedLocation;
    final idx = _routes.indexOf(loc);
    return idx < 0 ? 0 : idx;
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final isDesktop = width >= 900;
    final isTablet  = width >= 600 && width < 900;

    if (isDesktop) {
      // ── Desktop: sidebar nav + content ──────────────
      return Scaffold(
        backgroundColor: AppColors.background,
        body: Row(
          children: [
            _DesktopSidebar(
              currentIndex: _indexFor(context),
              onTap: (i) => context.go(_routes[i]),
            ),
            Expanded(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 760),
                  child: child,
                ),
              ),
            ),
          ],
        ),
      );
    }

    // ── Mobile / Tablet: bottom nav ──────────────────
    return Scaffold(
      backgroundColor: AppColors.background,
      body: child,
      bottomNavigationBar: AppBottomNav(
        currentIndex: _indexFor(context),
        onTap: (i) => context.go(_routes[i]),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────
// Desktop sidebar
// ─────────────────────────────────────────────────────────
class _DesktopSidebar extends StatelessWidget {
  final int currentIndex;
  final void Function(int) onTap;

  const _DesktopSidebar({
    required this.currentIndex,
    required this.onTap,
  });

  static const _items = [
    (Icons.home_outlined,          Icons.home,          'Home'),
    (Icons.history_outlined,       Icons.history,       'History'),
    (Icons.notifications_outlined, Icons.notifications, 'Notifications'),
    (Icons.person_outline,         Icons.person,        'Profile'),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 220,
      height: double.infinity,
      decoration: const BoxDecoration(
        color: AppColors.white,
        border: Border(
          right: BorderSide(color: AppColors.divider),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 32),
          // Logo + brand
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: const BoxDecoration(
                    color: AppColors.primary,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.people,
                      color: AppColors.white, size: 20),
                ),
                const SizedBox(width: 10),
                const Text(
                  'QueueSmart',
                  style: TextStyle(
                    color: AppColors.primary,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 32),
          // Nav items
          ...List.generate(_items.length, (i) {
            final (outIcon, filledIcon, label) = _items[i];
            final selected = currentIndex == i;
            return _SidebarItem(
              icon:     selected ? filledIcon : outIcon,
              label:    label,
              selected: selected,
              onTap:    () => onTap(i),
            );
          }),
          const Spacer(),
          const Padding(
            padding: EdgeInsets.all(20),
            child: Text(
              'v1.0.0',
              style: TextStyle(
                color: AppColors.textHint,
                fontSize: 11,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SidebarItem extends StatelessWidget {
  final IconData icon;
  final String   label;
  final bool     selected;
  final VoidCallback onTap;

  const _SidebarItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          color: selected ? AppColors.primaryLight : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          children: [
            Icon(icon,
                color: selected ? AppColors.primary : AppColors.textHint,
                size: 20),
            const SizedBox(width: 12),
            Text(
              label,
              style: TextStyle(
                color: selected
                    ? AppColors.primary
                    : AppColors.textSecondary,
                fontSize: 14,
                fontWeight:
                    selected ? FontWeight.w600 : FontWeight.w400,
              ),
            ),
          ],
        ),
      ),
    );
  }
}