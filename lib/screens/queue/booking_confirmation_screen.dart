import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_text_styles.dart';
import '../../models/queue_booking_model.dart';
import '../../widgets/app_button.dart';

class BookingConfirmationScreen extends StatelessWidget {
  final QueueBooking booking;
  const BookingConfirmationScreen({super.key, required this.booking});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.white,
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 430),
          child: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                children: [
                  const SizedBox(height: 52),

                  // ── Green checkmark ──────────────────────
                  Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.primary.withOpacity(0.3),
                          blurRadius: 20,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: const Icon(Icons.check_rounded,
                        color: AppColors.white, size: 40),
                  ),

                  const SizedBox(height: 20),

                  Text('Booking Confirmed!',
                      style: AppTextStyles.headlineMedium),
                  const SizedBox(height: 6),
                  Text(
                    'Your queue has been booked successfully.',
                    style: AppTextStyles.bodyMedium,
                    textAlign: TextAlign.center,
                  ),

                  const SizedBox(height: 28),

                  // ── Details card ─────────────────────────
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.divider),
                    ),
                    child: Column(
                      children: [
                        _row('Bank',    booking.bank?.name    ?? '—'),
                        const Divider(height: 20, color: AppColors.divider),
                        _row('Service', booking.service?.name ?? '—'),
                        const Divider(height: 20, color: AppColors.divider),
                        _row(
                          'Date & Time',
                          '${DateFormat('MMM d, yyyy').format(booking.bookingDate)}  •  ${_fmtTime(booking.bookingTime)}',
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 28),

                  // ── Queue number ─────────────────────────
                  Text('Your Queue Number',
                      style: AppTextStyles.bodyMedium
                          .copyWith(color: AppColors.textSecondary)),
                  const SizedBox(height: 4),
                  Text(booking.queueNumber, style: AppTextStyles.queueNumber),
                  const SizedBox(height: 4),
                  Text(
                    'Estimated waiting time: ${booking.estimatedWaitMins} mins',
                    style: AppTextStyles.bodyMedium
                        .copyWith(color: AppColors.textSecondary),
                  ),

                  const SizedBox(height: 36),

                  // ── Action buttons ───────────────────────
                  AppButton(
                    label: 'View Queue Status',
                    onPressed: () =>
                        context.push('/queue-status/${booking.id}'),
                  ),
                  const SizedBox(height: 14),
                  GestureDetector(
                    onTap: () => context.go('/home'),
                    child: Text(
                      'Back to Home',
                      style: AppTextStyles.titleMedium
                          .copyWith(color: AppColors.primary),
                    ),
                  ),
                  const SizedBox(height: 32),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _row(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: AppTextStyles.bodyMedium),
        Flexible(
          child: Text(
            value,
            style: AppTextStyles.titleMedium,
            textAlign: TextAlign.right,
          ),
        ),
      ],
    );
  }

  String _fmtTime(String t) {
    // "10:00:00" → "10:00 AM"
    try {
      final parts = t.split(':');
      var h = int.parse(parts[0]);
      final m = parts[1];
      final ampm = h >= 12 ? 'PM' : 'AM';
      if (h > 12) h -= 12;
      if (h == 0) h = 12;
      return '$h:$m $ampm';
    } catch (_) {
      return t;
    }
  }
}
