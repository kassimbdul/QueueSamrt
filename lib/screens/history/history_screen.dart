import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_text_styles.dart';
import '../../models/queue_booking_model.dart';
import '../../models/deposit_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/queue_provider.dart';
import '../../providers/deposit_provider.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabs;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 2, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final auth    = context.read<AuthProvider>();
    final queue   = context.read<QueueProvider>();
    final deposit = context.read<DepositProvider>();
    if (auth.user == null) return;
    await queue.fetchBookingHistory(auth.user!.id);
    await deposit.fetchDepositHistory(auth.user!.id);
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final queue   = context.watch<QueueProvider>();
    final deposit = context.watch<DepositProvider>();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('History'),
        backgroundColor: AppColors.white,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        titleTextStyle: AppTextStyles.headlineSmall,
        bottom: TabBar(
          controller:         _tabs,
          labelColor:         AppColors.primary,
          unselectedLabelColor: AppColors.textSecondary,
          indicatorColor:     AppColors.primary,
          indicatorWeight:    3,
          labelStyle: AppTextStyles.titleMedium,
          tabs: const [
            Tab(text: 'Queue Bookings'),
            Tab(text: 'Deposits'),
          ],
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 430),
          child: RefreshIndicator(
            color: AppColors.primary,
            onRefresh: _load,
            child: TabBarView(
              controller: _tabs,
              children: [
                // ── Queue bookings ──────────────────────
                queue.bookingHistory.isEmpty
                    ? _EmptyState(
                        icon:    Icons.calendar_today_outlined,
                        message: 'No queue bookings yet.',
                        action:  'Book a Queue',
                        onAction: () => context.push('/book-queue'),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.all(16),
                        itemCount: queue.bookingHistory.length,
                        separatorBuilder: (_, __) =>
                            const SizedBox(height: 10),
                        itemBuilder: (_, i) =>
                            _BookingCard(booking: queue.bookingHistory[i]),
                      ),

                // ── Deposits ────────────────────────────
                deposit.depositHistory.isEmpty
                    ? _EmptyState(
                        icon:    Icons.account_balance_wallet_outlined,
                        message: 'No deposits yet.',
                        action:  'Make a Deposit',
                        onAction: () => context.push('/deposit'),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.all(16),
                        itemCount: deposit.depositHistory.length,
                        separatorBuilder: (_, __) =>
                            const SizedBox(height: 10),
                        itemBuilder: (_, i) =>
                            _DepositCard(deposit: deposit.depositHistory[i]),
                      ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────
// Booking history card
// ─────────────────────────────────────────────────────────
class _BookingCard extends StatelessWidget {
  final QueueBooking booking;
  const _BookingCard({required this.booking});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.divider),
      ),
      child: Row(
        children: [
          // Queue number badge
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: AppColors.primaryLight,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Center(
              child: Text(booking.queueNumber,
                  style: AppTextStyles.titleLarge
                      .copyWith(color: AppColors.primary)),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(booking.service?.name ?? '—',
                    style: AppTextStyles.titleMedium),
                const SizedBox(height: 2),
                Text(booking.bank?.name ?? '—',
                    style: AppTextStyles.bodySmall),
                const SizedBox(height: 4),
                Text(
                  DateFormat('MMM d, yyyy').format(booking.bookingDate),
                  style: AppTextStyles.bodySmall,
                ),
              ],
            ),
          ),
          _StatusBadge(status: booking.status),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────
// Deposit history card
// ─────────────────────────────────────────────────────────
class _DepositCard extends StatelessWidget {
  final DepositModel deposit;
  const _DepositCard({required this.deposit});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.divider),
      ),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: AppColors.success.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.account_balance_wallet,
                color: AppColors.success, size: 24),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Le ${NumberFormat('#,##0.00').format(deposit.amount)}',
                  style: AppTextStyles.titleLarge
                      .copyWith(color: AppColors.textPrimary),
                ),
                const SizedBox(height: 2),
                Text(deposit.paymentMethodLabel,
                    style: AppTextStyles.bodySmall),
                const SizedBox(height: 4),
                Text(
                  DateFormat('MMM d, yyyy  •  h:mm a')
                      .format(deposit.createdAt.toLocal()),
                  style: AppTextStyles.bodySmall,
                ),
              ],
            ),
          ),
          _StatusBadge(status: deposit.status),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────
// Status badge
// ─────────────────────────────────────────────────────────
class _StatusBadge extends StatelessWidget {
  final String status;
  const _StatusBadge({required this.status});

  @override
  Widget build(BuildContext context) {
    Color   bg;
    Color   fg;
    String  label;

    switch (status) {
      case 'successful':
      case 'completed':
        bg = AppColors.success.withOpacity(0.12);
        fg = AppColors.success;
        label = status == 'successful' ? 'Done' : 'Done';
        break;
      case 'active':
      case 'pending':
        bg = AppColors.warning.withOpacity(0.15);
        fg = AppColors.warning;
        label = 'Pending';
        break;
      case 'called':
        bg = AppColors.primary.withOpacity(0.12);
        fg = AppColors.primary;
        label = 'Called';
        break;
      case 'cancelled':
      case 'failed':
        bg = AppColors.error.withOpacity(0.1);
        fg = AppColors.error;
        label = 'Failed';
        break;
      default:
        bg = AppColors.background;
        fg = AppColors.textSecondary;
        label = status;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color:        bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(label,
          style: AppTextStyles.bodySmall.copyWith(
              color: fg, fontWeight: FontWeight.w700)),
    );
  }
}

// ─────────────────────────────────────────────────────────
// Empty state
// ─────────────────────────────────────────────────────────
class _EmptyState extends StatelessWidget {
  final IconData     icon;
  final String       message;
  final String       action;
  final VoidCallback onAction;

  const _EmptyState({
    required this.icon,
    required this.message,
    required this.action,
    required this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 80, height: 80,
            decoration: BoxDecoration(
              color: AppColors.primaryLight, shape: BoxShape.circle),
            child: Icon(icon, color: AppColors.primary, size: 36),
          ),
          const SizedBox(height: 16),
          Text(message, style: AppTextStyles.headlineSmall),
          const SizedBox(height: 20),
          TextButton(
            onPressed: onAction,
            child: Text(action,
                style: AppTextStyles.titleMedium
                    .copyWith(color: AppColors.primary)),
          ),
        ],
      ),
    );
  }
}
