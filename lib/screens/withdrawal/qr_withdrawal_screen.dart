import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_text_styles.dart';
import '../../providers/auth_provider.dart';
import '../../providers/deposit_provider.dart';
import '../../widgets/app_button.dart';

class QrWithdrawalScreen extends StatefulWidget {
  const QrWithdrawalScreen({super.key});

  @override
  State<QrWithdrawalScreen> createState() => _QrWithdrawalScreenState();
}

class _QrWithdrawalScreenState extends State<QrWithdrawalScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadOrGenerate());
  }

  Future<void> _loadOrGenerate() async {
    final auth    = context.read<AuthProvider>();
    final deposit = context.read<DepositProvider>();
    if (auth.user == null) return;

    await deposit.fetchActiveQr(auth.user!.id);
    // If no active QR exists, generate one automatically
    if (deposit.activeQr == null && mounted) {
      await deposit.generateQr(userId: auth.user!.id);
    }
  }

  Future<void> _generateNew() async {
    final auth    = context.read<AuthProvider>();
    final deposit = context.read<DepositProvider>();
    if (auth.user == null) return;
    await deposit.generateQr(userId: auth.user!.id);
  }

  @override
  Widget build(BuildContext context) {
    final deposit = context.watch<DepositProvider>();
    final qr      = deposit.activeQr;

    return Scaffold(
      backgroundColor: AppColors.white,
      appBar: AppBar(
        title: const Text('QR Withdrawal'),
        backgroundColor: AppColors.primary,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, size: 18),
          onPressed: () => context.pop(),
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 430),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Column(
              children: [
                const SizedBox(height: 28),

                Text(
                  'Scan this QR code at the bank\nteller to withdraw your money.',
                  textAlign: TextAlign.center,
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: AppColors.textSecondary,
                    fontSize: 14,
                  ),
                ),

                const SizedBox(height: 32),

                // ── QR Code ──────────────────────────────
                if (deposit.isLoading)
                  Container(
                    width: 220,
                    height: 220,
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Center(
                      child: CircularProgressIndicator(
                          color: AppColors.primary),
                    ),
                  )
                else if (qr != null)
                  _QrCard(data: qr.qrData)
                else
                  Container(
                    width: 220,
                    height: 220,
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Center(
                      child: Icon(Icons.qr_code_2,
                          size: 80, color: AppColors.textHint),
                    ),
                  ),

                const SizedBox(height: 20),

                // ── Reference ID ─────────────────────────
                if (qr != null) ...[
                  Text('Reference ID',
                      style: AppTextStyles.bodySmall),
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 8),
                    decoration: BoxDecoration(
                      color: AppColors.primaryLight,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      qr.referenceId,
                      style: AppTextStyles.titleMedium.copyWith(
                          color: AppColors.primary,
                          letterSpacing: 1.5),
                    ),
                  ),
                ],

                const SizedBox(height: 12),

                // ── Expiry note ──────────────────────────
                if (qr?.expiresAt != null)
                  Text(
                    'Valid for 24 hours',
                    style: AppTextStyles.bodySmall
                        .copyWith(color: AppColors.textHint),
                  ),

                const Spacer(),

                // ── Generate new button ──────────────────
                AppButton(
                  label:     'Generate New QR',
                  icon:      Icons.refresh_rounded,
                  isLoading: deposit.isLoading,
                  onPressed: _generateNew,
                ),

                const SizedBox(height: 28),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────
// QR code card with white background and border
// ─────────────────────────────────────────────────────────
class _QrCard extends StatelessWidget {
  final String data;
  const _QrCard({required this.data});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.divider, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.07),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: QrImageView(
        data:            data,
        version:         QrVersions.auto,
        size:            190,
        backgroundColor: AppColors.white,
        eyeStyle: const QrEyeStyle(
          eyeShape:  QrEyeShape.square,
          color:     AppColors.primary,
        ),
        dataModuleStyle: const QrDataModuleStyle(
          dataModuleShape: QrDataModuleShape.square,
          color:           AppColors.textPrimary,
        ),
      ),
    );
  }
}
