import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_text_styles.dart';
import '../../models/bank_model.dart';
import '../../models/service_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/queue_provider.dart';
import '../../widgets/app_button.dart';

class BookQueueScreen extends StatefulWidget {
  const BookQueueScreen({super.key});

  @override
  State<BookQueueScreen> createState() => _BookQueueScreenState();
}

class _BookQueueScreenState extends State<BookQueueScreen> {
  BankModel?    _selectedBank;
  ServiceModel? _selectedService;
  DateTime      _selectedDate = DateTime.now();
  String        _selectedTime = '10:00 AM';

  final _times = [
    '09:00 AM', '09:30 AM', '10:00 AM', '10:30 AM',
    '11:00 AM', '11:30 AM', '12:00 PM', '12:30 PM',
    '01:00 PM', '01:30 PM', '02:00 PM', '02:30 PM',
    '03:00 PM', '03:30 PM', '04:00 PM',
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final q = context.read<QueueProvider>();
      if (q.banks.isNotEmpty)    _selectedBank    = q.banks.first;
      if (q.services.isNotEmpty) _selectedService = q.services.first;
      setState(() {});
    });
  }

  @override
  Widget build(BuildContext context) {
    final queue = context.watch<QueueProvider>();

    return Scaffold(
      backgroundColor: AppColors.white,
      appBar: AppBar(
        title: const Text('Book a Queue'),
        backgroundColor: AppColors.primary,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, size: 18),
          onPressed: () => context.pop(),
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 430),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 8),

                // ── Select Bank ──────────────────────────
                _sectionLabel('Select Bank'),
                const SizedBox(height: 8),
                _BankDropdown(
                  banks:    queue.banks,
                  selected: _selectedBank,
                  onChanged: (b) => setState(() => _selectedBank = b),
                ),

                const SizedBox(height: 22),

                // ── Select Service ───────────────────────
                _sectionLabel('Select Service'),
                const SizedBox(height: 10),
                Row(
                  children: queue.services.map((s) {
                    final selected = _selectedService?.id == s.id;
                    return Expanded(
                      child: Padding(
                        padding: EdgeInsets.only(
                          right: s == queue.services.last ? 0 : 10,
                        ),
                        child: _ServiceTile(
                          service:  s,
                          selected: selected,
                          onTap: () => setState(() => _selectedService = s),
                        ),
                      ),
                    );
                  }).toList(),
                ),

                const SizedBox(height: 22),

                // ── Select Date ──────────────────────────
                _sectionLabel('Select Date'),
                const SizedBox(height: 8),
                _DateField(
                  date:     _selectedDate,
                  onPicked: (d) => setState(() => _selectedDate = d),
                ),

                const SizedBox(height: 22),

                // ── Select Time ──────────────────────────
                _sectionLabel('Select Time'),
                const SizedBox(height: 8),
                _TimeDropdown(
                  times:    _times,
                  selected: _selectedTime,
                  onChanged: (t) => setState(() => _selectedTime = t!),
                ),

                const SizedBox(height: 36),

                // ── Confirm ──────────────────────────────
                AppButton(
                  label:     'Confirm Booking',
                  isLoading: queue.isLoading,
                  onPressed: _canSubmit ? _submit : null,
                ),

                if (queue.errorMessage != null) ...[
                  const SizedBox(height: 12),
                  Text(queue.errorMessage!,
                      style: AppTextStyles.bodySmall
                          .copyWith(color: AppColors.error),
                      textAlign: TextAlign.center),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  bool get _canSubmit =>
      _selectedBank != null && _selectedService != null;

  Future<void> _submit() async {
    final auth  = context.read<AuthProvider>();
    final queue = context.read<QueueProvider>();
    if (auth.user == null) return;

    final booking = await queue.bookQueue(
      userId:    auth.user!.id,
      bankId:    _selectedBank!.id,
      serviceId: _selectedService!.id,
      date:      _selectedDate,
      time:      _selectedTime,
    );
    if (booking != null && mounted) {
      context.push('/booking-confirmation', extra: booking);
    }
  }

  Widget _sectionLabel(String text) => Text(
        text,
        style: AppTextStyles.titleMedium.copyWith(
          color: AppColors.textPrimary,
          fontWeight: FontWeight.w600,
        ),
      );
}

// ─────────────────────────────────────────────────────────
// Bank dropdown
// ─────────────────────────────────────────────────────────
class _BankDropdown extends StatelessWidget {
  final List<BankModel>        banks;
  final BankModel?             selected;
  final ValueChanged<BankModel?> onChanged;
  const _BankDropdown({
    required this.banks,
    required this.selected,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.divider),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<BankModel>(
          value:      selected,
          isExpanded: true,
          icon: const Icon(Icons.keyboard_arrow_down_rounded,
              color: AppColors.textSecondary),
          style: AppTextStyles.titleMedium,
          onChanged: onChanged,
          items: banks.map((b) => DropdownMenuItem(
            value: b,
            child: Text(b.name, style: AppTextStyles.titleMedium),
          )).toList(),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────
// Service selector tile
// ─────────────────────────────────────────────────────────
class _ServiceTile extends StatelessWidget {
  final ServiceModel service;
  final bool         selected;
  final VoidCallback onTap;
  const _ServiceTile({
    required this.service,
    required this.selected,
    required this.onTap,
  });

  IconData get _icon {
    switch (service.icon) {
      case 'withdrawal': return Icons.account_balance_outlined;
      case 'deposit':    return Icons.savings_outlined;
      case 'support':    return Icons.headset_mic_outlined;
      default:           return Icons.miscellaneous_services_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 4),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : AppColors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.divider,
          ),
          boxShadow: selected
              ? [BoxShadow(
                  color: AppColors.primary.withOpacity(0.25),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                )]
              : [],
        ),
        child: Column(
          children: [
            Icon(_icon,
                color: selected ? AppColors.white : AppColors.primary,
                size: 26),
            const SizedBox(height: 6),
            Text(
              service.name,
              textAlign: TextAlign.center,
              style: AppTextStyles.bodySmall.copyWith(
                color: selected ? AppColors.white : AppColors.textPrimary,
                fontWeight: FontWeight.w600,
                fontSize: 11,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────
// Date field
// ─────────────────────────────────────────────────────────
class _DateField extends StatelessWidget {
  final DateTime date;
  final ValueChanged<DateTime> onPicked;
  const _DateField({required this.date, required this.onPicked});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () async {
        final picked = await showDatePicker(
          context:     context,
          initialDate: date,
          firstDate:   DateTime.now(),
          lastDate:    DateTime.now().add(const Duration(days: 30)),
          builder: (ctx, child) => Theme(
            data: Theme.of(ctx).copyWith(
              colorScheme: const ColorScheme.light(primary: AppColors.primary),
            ),
            child: child!,
          ),
        );
        if (picked != null) onPicked(picked);
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.divider),
        ),
        child: Row(
          children: [
            Text(
              DateFormat('MMM d, yyyy').format(date),
              style: AppTextStyles.titleMedium,
            ),
            const Spacer(),
            const Icon(Icons.calendar_today_outlined,
                color: AppColors.textSecondary, size: 18),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────
// Time dropdown
// ─────────────────────────────────────────────────────────
class _TimeDropdown extends StatelessWidget {
  final List<String>      times;
  final String            selected;
  final ValueChanged<String?> onChanged;
  const _TimeDropdown({
    required this.times,
    required this.selected,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.divider),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value:      selected,
          isExpanded: true,
          icon: const Icon(Icons.keyboard_arrow_down_rounded,
              color: AppColors.textSecondary),
          style: AppTextStyles.titleMedium,
          onChanged: onChanged,
          items: times.map((t) => DropdownMenuItem(
            value: t,
            child: Text(t, style: AppTextStyles.titleMedium),
          )).toList(),
        ),
      ),
    );
  }
}
