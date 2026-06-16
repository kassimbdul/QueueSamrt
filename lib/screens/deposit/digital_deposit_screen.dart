import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_text_styles.dart';
import '../../providers/auth_provider.dart';
import '../../providers/queue_provider.dart';
import '../../providers/deposit_provider.dart';
import '../../widgets/app_button.dart';

class DigitalDepositScreen extends StatefulWidget {
  const DigitalDepositScreen({super.key});
  @override
  State<DigitalDepositScreen> createState() => _DigitalDepositScreenState();
}

class _DigitalDepositScreenState extends State<DigitalDepositScreen> {
  final _amountCtrl = TextEditingController(text: '500');
  String _payMethod = 'orange_money';

  @override
  void dispose() { _amountCtrl.dispose(); super.dispose(); }

  double get _amount => double.tryParse(_amountCtrl.text) ?? 0;

  @override
  Widget build(BuildContext context) {
    final auth    = context.watch<AuthProvider>();
    final queue   = context.watch<QueueProvider>();
    final deposit = context.watch<DepositProvider>();

    // Resolve the user's linked bank
    final linkedBankId = auth.profile?.linkedBankId;
    final linkedBank = linkedBankId != null && queue.banks.isNotEmpty
        ? queue.banks.where((b) => b.id == linkedBankId).isNotEmpty
            ? queue.banks.firstWhere((b) => b.id == linkedBankId)
            : queue.banks.first
        : queue.banks.isNotEmpty ? queue.banks.first : null;

    return Scaffold(
      backgroundColor: AppColors.white,
      appBar: AppBar(
        title: const Text('Digital Deposit'),
        backgroundColor: AppColors.primary,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, size: 18),
          onPressed: () => context.pop(),
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 8),

                // ── Linked bank display ──────────────────
                if (linkedBank != null) ...[
                  Text('Depositing to',
                      style: AppTextStyles.titleMedium
                          .copyWith(color: AppColors.textSecondary)),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.primaryLight,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.primary.withOpacity(0.3)),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 40, height: 40,
                          decoration: BoxDecoration(
                            color: AppColors.primary,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(Icons.account_balance,
                              color: AppColors.white, size: 20),
                        ),
                        const SizedBox(width: 12),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(linkedBank.name,
                                style: AppTextStyles.titleMedium),
                            Text(linkedBank.branch,
                                style: AppTextStyles.bodySmall),
                          ],
                        ),
                        const Spacer(),
                        const Icon(Icons.verified,
                            color: AppColors.success, size: 18),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                ],

                // ── Amount input ─────────────────────────
                Text('Enter Amount',
                    style: AppTextStyles.titleMedium
                        .copyWith(color: AppColors.textSecondary)),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 20, vertical: 18),
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.primary, width: 1.5),
                  ),
                  child: Row(
                    children: [
                      Text('Le ',
                          style: AppTextStyles.amountDisplay
                              .copyWith(color: AppColors.textSecondary,
                                  fontSize: 28)),
                      Expanded(
                        child: TextField(
                          controller: _amountCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                              decimal: true),
                          inputFormatters: [
                            FilteringTextInputFormatter.allow(
                                RegExp(r'^\d*\.?\d{0,2}')),
                          ],
                          style: AppTextStyles.amountDisplay,
                          decoration: const InputDecoration(
                            border: InputBorder.none,
                            enabledBorder: InputBorder.none,
                            focusedBorder: InputBorder.none,
                            filled: false,
                            contentPadding: EdgeInsets.zero,
                          ),
                          onChanged: (_) => setState(() {}),
                        ),
                      ),
                      Text('SLL',
                          style: AppTextStyles.bodyMedium
                              .copyWith(color: AppColors.textHint)),
                    ],
                  ),
                ),

                const SizedBox(height: 28),

                // ── Payment method ───────────────────────
                Text('Select Payment Method',
                    style: AppTextStyles.titleMedium
                        .copyWith(fontWeight: FontWeight.w600)),
                const SizedBox(height: 12),
                _PaymentOption(value: 'orange_money',       group: _payMethod, label: 'Orange Money',      color: AppColors.orangeMoney,   onChanged: (v) => setState(() => _payMethod = v!)),
                const SizedBox(height: 10),
                _PaymentOption(value: 'africell_money',     group: _payMethod, label: 'Africell Money',    color: AppColors.africellMoney, onChanged: (v) => setState(() => _payMethod = v!)),
                const SizedBox(height: 10),
                _PaymentOption(value: 'other_mobile_money', group: _payMethod, label: 'Other Mobile Money', color: AppColors.otherMoney,    onChanged: (v) => setState(() => _payMethod = v!)),

                const SizedBox(height: 36),

                AppButton(
                  label:     'Proceed to Pay',
                  isLoading: deposit.isLoading,
                  onPressed: (_amount > 0 && linkedBank != null)
                      ? () => _submit(linkedBank.id)
                      : null,
                ),

                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.lock_outline,
                        size: 13, color: AppColors.textHint),
                    const SizedBox(width: 6),
                    Text('Your payment is secure.',
                        style: AppTextStyles.bodySmall),
                  ],
                ),

                if (deposit.errorMessage != null) ...[
                  const SizedBox(height: 12),
                  Text(deposit.errorMessage!,
                      style: AppTextStyles.bodySmall
                          .copyWith(color: AppColors.error),
                      textAlign: TextAlign.center),
                ],
                const SizedBox(height: 16),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _submit(String bankId) async {
    final auth    = context.read<AuthProvider>();
    final deposit = context.read<DepositProvider>();
    if (auth.user == null) return;

    final result = await deposit.makeDeposit(
      userId:        auth.user!.id,
      bankId:        bankId,
      amount:        _amount,
      paymentMethod: _payMethod,
    );
    if (result != null && mounted) {
      context.push('/deposit-confirmation', extra: result);
    }
  }
}

class _PaymentOption extends StatelessWidget {
  final String value, group, label;
  final Color  color;
  final ValueChanged<String?> onChanged;
  const _PaymentOption({required this.value, required this.group,
      required this.label, required this.color, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final selected = value == group;
    return GestureDetector(
      onTap: () => onChanged(value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: selected ? AppColors.primaryLight : AppColors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.divider,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 38, height: 38,
              decoration: BoxDecoration(
                  color: color, borderRadius: BorderRadius.circular(10)),
              child: Center(
                child: Text(label[0],
                    style: const TextStyle(color: Colors.white,
                        fontWeight: FontWeight.w800, fontSize: 16)),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(child: Text(label, style: AppTextStyles.titleMedium)),
            Radio<String>(
              value: value, groupValue: group, onChanged: onChanged,
              activeColor: AppColors.primary,
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
          ],
        ),
      ),
    );
  }
}