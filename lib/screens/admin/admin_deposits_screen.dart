import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_text_styles.dart';

class AdminDepositsScreen extends StatefulWidget {
  const AdminDepositsScreen({super.key});
  @override
  State<AdminDepositsScreen> createState() => _AdminDepositsScreenState();
}

class _AdminDepositsScreenState extends State<AdminDepositsScreen> {
  final _db = Supabase.instance.client;
  List<Map<String, dynamic>> _deposits = [];
  bool   _loading = true;
  String _filter  = 'pending';
  RealtimeChannel? _channel;

  @override
  void initState() {
    super.initState();
    _load();
    _channel = _db.channel('admin-deposits-list')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'deposits',
          callback: (_) => _load(),
        )
        .subscribe();
  }

  @override
  void dispose() {
    _channel?.unsubscribe();
    super.dispose();
  }

  Future<void> _load() async {
    if (!mounted) return;
    setState(() => _loading = true);
    try {
      final res = await _db
          .from('deposits')
          .select('*, profiles(full_name, phone), banks(name)')
          .eq('status', _filter)
          .order('created_at', ascending: false);
      if (!mounted) return;
      setState(() {
        _deposits = List<Map<String, dynamic>>.from(res as List);
        _loading  = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _updateDeposit(String id, String status) async {
    try {
      await _db.from('deposits').update({'status': status}).eq('id', id);
      final deposit = _deposits.firstWhere((d) => d['id'] == id);
      final userId  = deposit['user_id'] as String?;
      if (userId != null) {
        final amount  = deposit['amount'];
        final msg = status == 'completed'
            ? '✅ Your deposit of Le $amount has been approved and credited.'
            : '❌ Your deposit of Le $amount was rejected. Please contact support.';
        // ✅ FIXED: 'body' → 'message', type → 'deposit'
        await _db.from('notifications').insert({
          'user_id': userId,
          'title':   status == 'completed' ? 'Deposit Approved' : 'Deposit Rejected',
          'message': msg,                        // ← was 'body'
          'type':    'deposit',                  // ← was 'deposit_$status'
          'is_read': false,
        });
      }
      _load();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'),
              backgroundColor: AppColors.error));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.of(context).size.width >= 600;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: EdgeInsets.all(isWide ? 32 : 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Deposit Approvals',
                      style: AppTextStyles.headlineMedium),
                  const SizedBox(height: 16),
                  Row(
                    children: ['pending', 'completed', 'failed']
                        .map((s) => Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: FilterChip(
                                label: Text(
                                    s[0].toUpperCase() + s.substring(1)),
                                selected: _filter == s,
                                onSelected: (_) {
                                  setState(() => _filter = s);
                                  _load();
                                },
                                selectedColor: AppColors.primary,
                                labelStyle: TextStyle(
                                  color: _filter == s
                                      ? AppColors.white
                                      : AppColors.textSecondary,
                                ),
                                checkmarkColor: AppColors.white,
                                backgroundColor: AppColors.white,
                                side: BorderSide(
                                  color: _filter == s
                                      ? AppColors.primary
                                      : AppColors.divider,
                                ),
                              ),
                            ))
                        .toList(),
                  ),
                ],
              ),
            ),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator(
                      color: AppColors.primary))
                  : _deposits.isEmpty
                      ? Center(
                          child: Text('No $_filter deposits',
                              style: AppTextStyles.bodyMedium
                                  .copyWith(color: AppColors.textSecondary)))
                      : RefreshIndicator(
                          onRefresh: _load,
                          color: AppColors.primary,
                          child: ListView.builder(
                            padding: EdgeInsets.symmetric(
                                horizontal: isWide ? 32 : 16),
                            itemCount: _deposits.length,
                            itemBuilder: (_, i) => _DepositCard(
                              deposit:       _deposits[i],
                              onUpdate:      _updateDeposit,
                              showActions:   _filter == 'pending',
                            ),
                          ),
                        ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DepositCard extends StatelessWidget {
  final Map<String, dynamic> deposit;
  final Future<void> Function(String, String) onUpdate;
  final bool showActions;
  const _DepositCard({required this.deposit, required this.onUpdate,
      required this.showActions});

  @override
  Widget build(BuildContext context) {
    final name   = (deposit['profiles'] as Map?)?['full_name'] ?? '—';
    final phone  = (deposit['profiles'] as Map?)?['phone']     ?? '—';
    final bank   = (deposit['banks']    as Map?)?['name']      ?? '—';
    final amount = deposit['amount'];
    final method = deposit['payment_method'] as String? ?? '—';
    final date   = DateTime.tryParse(deposit['created_at'] ?? '');
    final status = deposit['status'] as String? ?? 'pending';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name, style: AppTextStyles.titleMedium),
                    Text(phone, style: AppTextStyles.bodySmall),
                  ],
                ),
              ),
              Text(
                'Le ${NumberFormat('#,##0.00').format(amount)}',
                style: AppTextStyles.titleLarge
                    .copyWith(color: AppColors.primary),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text('$bank  •  ${_methodLabel(method)}',
              style: AppTextStyles.bodySmall
                  .copyWith(color: AppColors.textSecondary)),
          if (date != null)
            Text(DateFormat('MMM d, yyyy  •  h:mm a').format(date.toLocal()),
                style: AppTextStyles.bodySmall),
          if (showActions) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: () => onUpdate(deposit['id'], 'completed'),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 9),
                      decoration: BoxDecoration(
                        color: AppColors.success.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                            color: AppColors.success.withOpacity(0.3)),
                      ),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.check_circle_outline,
                              color: AppColors.success, size: 15),
                          SizedBox(width: 5),
                          Text('Approve',
                              style: TextStyle(
                                  color: AppColors.success,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600)),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: GestureDetector(
                    onTap: () => onUpdate(deposit['id'], 'failed'),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 9),
                      decoration: BoxDecoration(
                        color: AppColors.error.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                            color: AppColors.error.withOpacity(0.3)),
                      ),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.cancel_outlined,
                              color: AppColors.error, size: 15),
                          SizedBox(width: 5),
                          Text('Reject',
                              style: TextStyle(
                                  color: AppColors.error,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600)),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  String _methodLabel(String m) {
    switch (m) {
      case 'orange_money':      return 'Orange Money';
      case 'africell_money':    return 'Africell Money';
      case 'other_mobile_money': return 'Mobile Money';
      default: return m;
    }
  }
}