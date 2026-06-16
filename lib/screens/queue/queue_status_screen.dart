import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_text_styles.dart';
import '../../providers/queue_provider.dart';
import '../../widgets/app_button.dart';

class QueueStatusScreen extends StatefulWidget {
  final String bookingId;
  const QueueStatusScreen({super.key, required this.bookingId});

  @override
  State<QueueStatusScreen> createState() => _QueueStatusScreenState();
}

class _QueueStatusScreenState extends State<QueueStatusScreen> {
  bool _isRefreshing = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final q = context.read<QueueProvider>();
      q.subscribeToBooking(widget.bookingId);
      q.refreshQueueStatus(widget.bookingId);
    });
  }

  @override
  void dispose() {
    context.read<QueueProvider>().unsubscribe();
    super.dispose();
  }

  Future<void> _refresh() async {
    setState(() => _isRefreshing = true);
    await context.read<QueueProvider>().refreshQueueStatus(widget.bookingId);
    if (mounted) setState(() => _isRefreshing = false);
  }

  @override
  Widget build(BuildContext context) {
    final queue   = context.watch<QueueProvider>();
    final booking = queue.activeBooking;

    return Scaffold(
      backgroundColor: AppColors.white,
      appBar: AppBar(
        title: const Text('Queue Status'),
        backgroundColor: AppColors.white,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new,
              size: 18, color: AppColors.textPrimary),
          onPressed: () => context.pop(),
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 430),
          child: booking == null
              ? const Center(child: CircularProgressIndicator(
                  color: AppColors.primary))
              : Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Column(
                    children: [
                      const SizedBox(height: 24),

                      // ── Status badge ──────────────────────
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 5),
                        decoration: BoxDecoration(
                          color: _statusColor(booking.status).withOpacity(0.12),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          _statusLabel(booking.status),
                          style: AppTextStyles.bodySmall.copyWith(
                            color: _statusColor(booking.status),
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),

                      const SizedBox(height: 28),

                      // ── Queue number ─────────────────────
                      Text('Your Queue Number',
                          style: AppTextStyles.bodyMedium
                              .copyWith(color: AppColors.textSecondary)),
                      const SizedBox(height: 2),
                      Text(booking.queueNumber, style: AppTextStyles.queueNumber),

                      const SizedBox(height: 24),

                      // ── Info cards ───────────────────────
                      Row(
                        children: [
                          _InfoBox(
                            label: 'People ahead',
                            value: '${booking.peopleAhead}',
                            unit:  'people',
                            icon:  Icons.people_outline,
                          ),
                          const SizedBox(width: 12),
                          _InfoBox(
                            label: 'Time remaining',
                            value: '${booking.estimatedWaitMins}',
                            unit:  'mins',
                            icon:  Icons.timer_outlined,
                          ),
                        ],
                      ),

                      const SizedBox(height: 24),

                      // ── Progress bar ─────────────────────
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text('Queue progress',
                                  style: AppTextStyles.bodySmall),
                              Text(
                                '${_progress(booking.peopleAhead)}%',
                                style: AppTextStyles.bodySmall.copyWith(
                                    color: AppColors.primary,
                                    fontWeight: FontWeight.w600),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: LinearProgressIndicator(
                              value: _progress(booking.peopleAhead) / 100,
                              minHeight: 10,
                              backgroundColor: AppColors.primaryLight,
                              color: AppColors.primary,
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 36),

                      // ── Waiting illustration ─────────────
                      const _WaitingIllustration(),

                      const Spacer(),

                      // ── Refresh button ───────────────────
                      AppButton(
                        label:     'Refresh Status',
                        isLoading: _isRefreshing,
                        icon:      Icons.refresh_rounded,
                        onPressed: _refresh,
                      ),
                      const SizedBox(height: 24),
                    ],
                  ),
                ),
        ),
      ),
    );
  }

  int _progress(int ahead) {
    if (ahead <= 0) return 95;
    if (ahead >= 20) return 5;
    return ((20 - ahead) / 20 * 100).round();
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'called':    return AppColors.success;
      case 'active':    return AppColors.primary;
      case 'completed': return AppColors.textSecondary;
      case 'cancelled': return AppColors.error;
      default:          return AppColors.warning;
    }
  }

  String _statusLabel(String status) {
    switch (status) {
      case 'pending':   return 'Waiting';
      case 'active':    return 'In Progress';
      case 'called':    return 'Your Turn!';
      case 'completed': return 'Completed';
      case 'cancelled': return 'Cancelled';
      default:          return status;
    }
  }
}

// ─────────────────────────────────────────────────────────
// Info box
// ─────────────────────────────────────────────────────────
class _InfoBox extends StatelessWidget {
  final String   label;
  final String   value;
  final String   unit;
  final IconData icon;
  const _InfoBox({
    required this.label,
    required this.value,
    required this.unit,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.primaryLight,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: AppColors.primary, size: 20),
            const SizedBox(height: 8),
            RichText(
              text: TextSpan(
                children: [
                  TextSpan(
                    text: value,
                    style: AppTextStyles.headlineLarge
                        .copyWith(color: AppColors.primary, fontSize: 28),
                  ),
                  const TextSpan(text: ' '),
                  TextSpan(
                    text: unit,
                    style: AppTextStyles.bodySmall
                        .copyWith(color: AppColors.textSecondary),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 2),
            Text(label, style: AppTextStyles.bodySmall),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────
// Waiting room illustration (Flutter-drawn people)
// ─────────────────────────────────────────────────────────
class _WaitingIllustration extends StatelessWidget {
  const _WaitingIllustration();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 100,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          // Chairs + sitting people
          ...List.generate(5, (i) => Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                // Head
                Container(
                  width: 18,
                  height: 18,
                  decoration: BoxDecoration(
                    color: i == 0
                        ? AppColors.primary
                        : AppColors.primary.withOpacity(0.55 - i * 0.07),
                    shape: BoxShape.circle,
                  ),
                ),
                // Body
                Container(
                  width: 26,
                  height: 28,
                  decoration: BoxDecoration(
                    color: i == 0
                        ? AppColors.primary
                        : AppColors.primary.withOpacity(0.55 - i * 0.07),
                    borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(8)),
                  ),
                ),
                // Chair
                Container(
                  width: 30,
                  height: 8,
                  decoration: BoxDecoration(
                    color: AppColors.divider,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ],
            ),
          )),
        ],
      ),
    );
  }
}
