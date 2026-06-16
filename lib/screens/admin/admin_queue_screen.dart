import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_text_styles.dart';

class AdminQueueScreen extends StatefulWidget {
  const AdminQueueScreen({super.key});
  @override
  State<AdminQueueScreen> createState() => _AdminQueueScreenState();
}

class _AdminQueueScreenState extends State<AdminQueueScreen> {
  final _db = Supabase.instance.client;
  List<Map<String, dynamic>> _bookings = [];
  bool _loading = true;
  String _filter = 'pending';
  RealtimeChannel? _channel;

  @override
  void initState() {
    super.initState();
    _load();
    _channel = _db.channel('admin-queue-list')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'queue_bookings',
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
          .from('queue_bookings')
          .select('*, profiles(full_name, phone), banks(name), services(name)')
          .eq('status', _filter)
          .order('booking_date')
          .order('booking_time');
      if (!mounted) return;
      setState(() {
        _bookings = List<Map<String, dynamic>>.from(res as List);
        _loading  = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _updateStatus(String id, String status) async {
    try {
      await _db.from('queue_bookings').update({'status': status}).eq('id', id);
      final booking = _bookings.firstWhere((b) => b['id'] == id);
      final userId  = booking['user_id'] as String?;
      if (userId != null) {
        final msg = status == 'called'
            ? '🔔 It\'s your turn! Queue ${booking['queue_number']} — please proceed to the counter.'
            : status == 'completed'
                ? '✅ Your queue (${booking['queue_number']}) has been completed.'
                : '❌ Your queue (${booking['queue_number']}) was cancelled.';
        // ✅ FIXED: 'body' → 'message', type → 'queue'
        await _db.from('notifications').insert({
          'user_id': userId,
          'title':   status == 'called' ? 'Your Turn!' : status == 'completed' ? 'Completed' : 'Cancelled',
          'message': msg,                        // ← was 'body'
          'type':    'queue',                    // ← was 'queue_$status'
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
                  Text('Queue Management', style: AppTextStyles.headlineMedium),
                  const SizedBox(height: 16),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: ['pending','active','called','completed','cancelled']
                          .map((s) => Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: FilterChip(
                              label: Text(_label(s)),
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
                                fontWeight: FontWeight.w500,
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
                  ),
                ],
              ),
            ),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator(
                      color: AppColors.primary))
                  : _bookings.isEmpty
                      ? Center(
                          child: Text('No $_filter bookings',
                              style: AppTextStyles.bodyMedium
                                  .copyWith(color: AppColors.textSecondary)))
                      : RefreshIndicator(
                          onRefresh: _load,
                          color: AppColors.primary,
                          child: ListView.builder(
                            padding: EdgeInsets.symmetric(
                                horizontal: isWide ? 32 : 16),
                            itemCount: _bookings.length,
                            itemBuilder: (_, i) =>
                                _BookingCard(
                                  booking:      _bookings[i],
                                  onUpdateStatus: _updateStatus,
                                ),
                          ),
                        ),
            ),
          ],
        ),
      ),
    );
  }

  String _label(String s) {
    switch (s) {
      case 'pending':   return 'Pending';
      case 'active':    return 'Active';
      case 'called':    return 'Called';
      case 'completed': return 'Completed';
      case 'cancelled': return 'Cancelled';
      default:          return s;
    }
  }
}

class _BookingCard extends StatelessWidget {
  final Map<String, dynamic> booking;
  final Future<void> Function(String id, String status) onUpdateStatus;
  const _BookingCard({required this.booking, required this.onUpdateStatus});

  @override
  Widget build(BuildContext context) {
    final status    = booking['status'] as String? ?? 'pending';
    final name      = (booking['profiles'] as Map?)?['full_name'] ?? '—';
    final phone     = (booking['profiles'] as Map?)?['phone']     ?? '—';
    final bank      = (booking['banks']    as Map?)?['name']      ?? '—';
    final service   = (booking['services'] as Map?)?['name']      ?? '—';
    final qNum      = booking['queue_number'] as String? ?? '—';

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
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(qNum,
                    style: const TextStyle(
                        color: AppColors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 16)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name, style: AppTextStyles.titleMedium),
                    Text(phone, style: AppTextStyles.bodySmall),
                  ],
                ),
              ),
              _StatusBadge(status: status),
            ],
          ),
          const SizedBox(height: 10),
          Text('$bank  •  $service',
              style: AppTextStyles.bodySmall
                  .copyWith(color: AppColors.textSecondary)),
          if (status == 'pending' || status == 'active') ...[
            const SizedBox(height: 12),
            Row(
              children: [
                if (status == 'pending') ...[
                  Expanded(
                    child: _ActionBtn(
                      label: 'Call',
                      color: AppColors.primary,
                      icon: Icons.record_voice_over_outlined,
                      onTap: () => onUpdateStatus(booking['id'], 'called'),
                    ),
                  ),
                  const SizedBox(width: 8),
                ],
                Expanded(
                  child: _ActionBtn(
                    label: 'Complete',
                    color: AppColors.success,
                    icon: Icons.check_circle_outline,
                    onTap: () => onUpdateStatus(booking['id'], 'completed'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _ActionBtn(
                    label: 'Cancel',
                    color: AppColors.error,
                    icon: Icons.cancel_outlined,
                    onTap: () => onUpdateStatus(booking['id'], 'cancelled'),
                  ),
                ),
              ],
            ),
          ],
          if (status == 'called') ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _ActionBtn(
                    label: 'Mark Complete',
                    color: AppColors.success,
                    icon: Icons.check_circle_outline,
                    onTap: () => onUpdateStatus(booking['id'], 'completed'),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _ActionBtn extends StatelessWidget {
  final String   label;
  final Color    color;
  final IconData icon;
  final VoidCallback onTap;
  const _ActionBtn({required this.label, required this.color,
      required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: color.withOpacity(0.3)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 15),
            const SizedBox(width: 5),
            Text(label,
                style: TextStyle(
                    color: color,
                    fontSize: 12,
                    fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  final String status;
  const _StatusBadge({required this.status});

  @override
  Widget build(BuildContext context) {
    final color = switch (status) {
      'called'    => AppColors.success,
      'active'    => AppColors.primary,
      'completed' => AppColors.textSecondary,
      'cancelled' => AppColors.error,
      _           => AppColors.warning,
    };
    final label = switch (status) {
      'pending'   => 'Waiting',
      'active'    => 'Active',
      'called'    => 'Called',
      'completed' => 'Done',
      'cancelled' => 'Cancelled',
      _           => status,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(label,
          style: TextStyle(color: color,
              fontSize: 11, fontWeight: FontWeight.w700)),
    );
  }
}