// lib/core/router/app_router.dart
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../providers/auth_provider.dart';
import '../../models/queue_booking_model.dart';
import '../../models/deposit_model.dart';
import '../../screens/auth/welcome_screen.dart';
import '../../screens/home/home_screen.dart';
import '../../screens/queue/book_queue_screen.dart';
import '../../screens/queue/booking_confirmation_screen.dart';
import '../../screens/queue/queue_status_screen.dart';
import '../../screens/deposit/digital_deposit_screen.dart';
import '../../screens/deposit/deposit_confirmation_screen.dart';
import '../../screens/withdrawal/qr_withdrawal_screen.dart';
import '../../screens/notifications/notifications_screen.dart';
import '../../screens/profile/profile_screen.dart';
import '../../screens/history/history_screen.dart';
import '../../screens/admin/admin_shell.dart';
import '../../screens/admin/admin_dashboard_screen.dart';
import '../../screens/admin/admin_queue_screen.dart';
import '../../screens/admin/admin_deposits_screen.dart';
import '../../screens/admin/admin_notifications_screen.dart';
import '../../widgets/main_shell.dart';
import '../../screens/admin/admin_users_screen.dart';

class AppRouter {
  static GoRouter createRouter(AuthProvider authProvider) {
    return GoRouter(
      refreshListenable: authProvider,
      initialLocation: '/welcome',
      redirect: (BuildContext context, GoRouterState state) {
        // While auth is initializing, don't redirect yet
        if (authProvider.isInitializing) return null;

        final bool loggedIn  = authProvider.isAuthenticated;
        final bool isAdmin   = authProvider.isAdmin;
        final String loc     = state.matchedLocation;
        final bool onWelcome = loc == '/welcome';
        final bool onAdmin   = loc.startsWith('/admin');

        // Not logged in → force welcome screen
        if (!loggedIn && !onWelcome) return '/welcome';

        // Logged in and on welcome → send to appropriate home
        if (loggedIn && onWelcome) return isAdmin ? '/admin' : '/home';

        // Logged in, trying to access admin but not admin → go to customer home
        if (loggedIn && onAdmin && !isAdmin) return '/home';

        // All good, stay where you are
        return null;
      },
      routes: [
        // ── Auth ────────────────────────────────────────
        GoRoute(
          path: '/welcome',
          builder: (_, __) => const WelcomeScreen(),
        ),

        // ── Customer shell (bottom navigation) ──────────
        ShellRoute(
          builder: (_, __, child) => MainShell(child: child),
          routes: [
            GoRoute(
              path: '/home',
              builder: (_, __) => const HomeScreen(),
            ),
            GoRoute(
              path: '/history',
              builder: (_, __) => const HistoryScreen(),
            ),
            GoRoute(
              path: '/notifications',
              builder: (_, __) => const NotificationsScreen(),
            ),
            GoRoute(
              path: '/profile',
              builder: (_, __) => const ProfileScreen(),
            ),
            GoRoute(
              path: '/admin/users',
              builder: (_, __) => const AdminUsersScreen(),
            ),
          ],
        ),

        // ── Admin shell (admin navigation) ─────────────
        ShellRoute(
          builder: (_, __, child) => AdminShell(child: child),
          routes: [
            GoRoute(
              path: '/admin',
              builder: (_, __) => const AdminDashboardScreen(),
            ),
            GoRoute(
              path: '/admin/queue',
              builder: (_, __) => const AdminQueueScreen(),
            ),
            GoRoute(
              path: '/admin/deposits',
              builder: (_, __) => const AdminDepositsScreen(),
            ),
            GoRoute(
              path: '/admin/notifications',
              builder: (_, __) => const AdminNotificationsScreen(),
            ),
          ],
        ),

        // ── Queue flow ──────────────────────────────────
        GoRoute(
          path: '/book-queue',
          builder: (_, __) => const BookQueueScreen(),
        ),
        GoRoute(
          path: '/booking-confirmation',
          builder: (_, state) => BookingConfirmationScreen(
            booking: state.extra as QueueBooking,
          ),
        ),
        GoRoute(
          path: '/queue-status/:id',
          builder: (_, state) => QueueStatusScreen(
            bookingId: state.pathParameters['id']!,
          ),
        ),

        // ── Deposit flow ────────────────────────────────
        GoRoute(
          path: '/deposit',
          builder: (_, __) => const DigitalDepositScreen(),
        ),
        GoRoute(
          path: '/deposit-confirmation',
          builder: (_, state) => DepositConfirmationScreen(
            deposit: state.extra as DepositModel,
          ),
        ),

        // ── QR Withdrawal ───────────────────────────────
        GoRoute(
          path: '/qr-withdrawal',
          builder: (_, __) => const QrWithdrawalScreen(),
        ),
      ],
    );
  }
}