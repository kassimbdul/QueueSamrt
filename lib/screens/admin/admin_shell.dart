import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../providers/auth_provider.dart';

class AdminShell extends StatelessWidget {
  final Widget child;
  const AdminShell({super.key, required this.child});

  static const _routes = [
    '/admin',
    '/admin/queue',
    '/admin/deposits',
    '/admin/notifications',
  ];

  int _indexFor(BuildContext context) {
    final loc = GoRouterState.of(context).matchedLocation;
    final idx = _routes.indexOf(loc);
    return idx < 0 ? 0 : idx;
  }

  @override
  Widget build(BuildContext context) {
    final width     = MediaQuery.of(context).size.width;
    final isDesktop = width >= 900;
    final current   = _indexFor(context);

    if (isDesktop) {
      return Scaffold(
        backgroundColor: AppColors.background,
        body: Row(
          children: [
            _AdminSidebar(currentIndex: current,
                onTap: (i) => context.go(_routes[i])),
            Expanded(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 900),
                  child: child,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      body: child,
      bottomNavigationBar: _AdminBottomNav(
        currentIndex: current,
        onTap: (i) => context.go(_routes[i]),
      ),
    );
  }
}

// ── Admin bottom nav ─────────────────────────────────────
class _AdminBottomNav extends StatelessWidget {
  final int currentIndex;
  final void Function(int) onTap;
  const _AdminBottomNav({required this.currentIndex, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return BottomNavigationBar(
      currentIndex:         currentIndex,
      onTap:                onTap,
      type:                 BottomNavigationBarType.fixed,
      backgroundColor:      AppColors.primaryDark,
      selectedItemColor:    AppColors.white,
      unselectedItemColor:  AppColors.white.withOpacity(0.45),
      selectedLabelStyle:   const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
      unselectedLabelStyle: const TextStyle(fontSize: 11),
      elevation: 12,
      items: const [
        BottomNavigationBarItem(
          icon: Icon(Icons.dashboard_outlined), activeIcon: Icon(Icons.dashboard),
          label: 'Dashboard'),
        BottomNavigationBarItem(
          icon: Icon(Icons.queue_outlined), activeIcon: Icon(Icons.queue),
          label: 'Queue'),
        BottomNavigationBarItem(
          icon: Icon(Icons.account_balance_wallet_outlined),
          activeIcon: Icon(Icons.account_balance_wallet),
          label: 'Deposits'),
        BottomNavigationBarItem(
          icon: Icon(Icons.notifications_outlined),
          activeIcon: Icon(Icons.notifications),
          label: 'Notify'),
      ],
    );
  }
}

// ── Admin sidebar for desktop ────────────────────────────
class _AdminSidebar extends StatelessWidget {
  final int currentIndex;
  final void Function(int) onTap;
  const _AdminSidebar({required this.currentIndex, required this.onTap});

  static const _items = [
    (Icons.dashboard_outlined, Icons.dashboard,                    'Dashboard'),
    (Icons.queue_outlined,     Icons.queue,                        'Queue'),
    (Icons.account_balance_wallet_outlined,
     Icons.account_balance_wallet,                                  'Deposits'),
    (Icons.notifications_outlined, Icons.notifications,            'Notifications'),
  ];

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    return Container(
      width: 220,
      height: double.infinity,
      color: AppColors.primaryDark,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 36),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('QueueSmart SL',
                    style: TextStyle(color: AppColors.white,
                        fontSize: 15, fontWeight: FontWeight.w700)),
                const SizedBox(height: 2),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppColors.white.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: const Text('Admin Panel',
                      style: TextStyle(color: AppColors.white,
                          fontSize: 11, fontWeight: FontWeight.w500)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Text(
              auth.profile?.fullName ?? '',
              style: TextStyle(
                  color: AppColors.white.withOpacity(0.6), fontSize: 12),
            ),
          ),
          const SizedBox(height: 28),
          ...List.generate(_items.length, (i) {
            final (outIcon, filledIcon, label) = _items[i];
            final sel = currentIndex == i;
            return GestureDetector(
              onTap: () => onTap(i),
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                decoration: BoxDecoration(
                  color: sel
                      ? AppColors.white.withOpacity(0.15)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    Icon(sel ? filledIcon : outIcon,
                        color: sel
                            ? AppColors.white
                            : AppColors.white.withOpacity(0.55),
                        size: 20),
                    const SizedBox(width: 12),
                    Text(label,
                        style: TextStyle(
                          color: sel
                              ? AppColors.white
                              : AppColors.white.withOpacity(0.55),
                          fontSize: 14,
                          fontWeight:
                              sel ? FontWeight.w600 : FontWeight.w400,
                        )),
                  ],
                ),
              ),
            );
          }),
          const Spacer(),
          Padding(
            padding: const EdgeInsets.all(16),
            child: GestureDetector(
              onTap: () => context.read<AuthProvider>().signOut(),
              child: Row(
                children: [
                  Icon(Icons.logout,
                      color: AppColors.white.withOpacity(0.55), size: 18),
                  const SizedBox(width: 10),
                  Text('Sign out',
                      style: TextStyle(
                          color: AppColors.white.withOpacity(0.55),
                          fontSize: 13)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
        ],
      ),
    );
  }
}