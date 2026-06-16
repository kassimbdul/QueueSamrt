import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_text_styles.dart';
import '../../models/deposit_model.dart';
import '../../widgets/app_button.dart';

class DepositConfirmationScreen extends StatelessWidget {
  final DepositModel deposit;
  const DepositConfirmationScreen({super.key, required this.deposit});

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

                  // ── Checkmark ────────────────────────────
                  Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      color: AppColors.success,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.success.withOpacity(0.3),
                          blurRadius: 20,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: const Icon(Icons.check_rounded,
                        color: AppColors.white, size: 40),
                  ),

                  const SizedBox(height: 20),
                  Text('Payment Successful!',
                      style: AppTextStyles.headlineMedium),
                  const SizedBox(height: 6),
                  Text(
                    'Your deposit was successful.',
                    style: AppTextStyles.bodyMedium,
                    textAlign: TextAlign.center,
                  ),

                  const SizedBox(height: 30),

                  // ── Receipt card ─────────────────────────
                  Container(
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.divider),
                    ),
                    child: Column(
                      children: [
                        // Amount highlight
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(vertical: 20),
                          decoration: BoxDecoration(
                            color: AppColors.primaryLight,
                            borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(16)),
                          ),
                          child: Column(
                            children: [
                              Text('Amount Deposited',
                                  style: AppTextStyles.bodySmall),
                              const SizedBox(height: 4),
                              Text(
                                'Le ${NumberFormat('#,##0.00').format(deposit.amount)}',
                                style: AppTextStyles.headlineLarge
                                    .copyWith(color: AppColors.primary),
                              ),
                            ],
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.all(18),
                          child: Column(
                            children: [
                              _receiptRow('Amount',
                                  'Le ${NumberFormat('#,##0.00').format(deposit.amount)}'),
                              const Divider(height: 20, color: AppColors.divider),
                              _receiptRow('Payment Method',
                                  deposit.paymentMethodLabel),
                              const Divider(height: 20, color: AppColors.divider),
                              _receiptRow('Transaction ID',
                                  deposit.transactionId ?? '—'),
                              const Divider(height: 20, color: AppColors.divider),
                              _receiptRow('Date & Time',
                                  DateFormat('MMM d, yyyy  •  h:mm a')
                                      .format(deposit.createdAt.toLocal())),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 32),

                  // ── Download receipt ─────────────────────
                  AppButton(
                    label: 'Download Receipt',
                    icon:  Icons.download_outlined,
                    onPressed: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Receipt saved to downloads.'),
                          backgroundColor: AppColors.primary,
                        ),
                      );
                    },
                  ),

                  const SizedBox(height: 16),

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

  Widget _receiptRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppTextStyles.bodyMedium),
        const SizedBox(width: 16),
        Flexible(
          child: Text(value,
              style: AppTextStyles.titleMedium,
              textAlign: TextAlign.right),
        ),
      ],
    );
  }
}
