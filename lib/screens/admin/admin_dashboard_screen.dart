import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_text_styles.dart';
import '../../providers/auth_provider.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});
  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  final _db = Supabase.instance.client;

  int _pendingQueue    = 0;
  int _activeQueue     = 0;
  int _todayDeposits   = 0;
  int _pendingDeposits = 0;
  bool _loading        = true;

  // Realtime subscriptions
  RealtimeChannel? _queueChannel;
  RealtimeChannel? _depositChannel;

  @override
  void initState() {
    super.initState();
    _load();
    _subscribeRealtime();
  }

  @override
  void dispose() {
    _queueChannel?.unsubscribe();
    _depositChannel?.unsubscribe();
    super.dispose();
  }

  Future<void> _load() async {
    if (!mounted) return;
    setState(() => _loading = true);
    try {
      final today = DateTime.now();
      final todayStr =
          '${today.year}-${today.month.toString().padLeft(2, '0')}-${today.day.toString().padLeft(2, '0')}';

      final queueRes = await _db
          .from('queue_bookings')
          .select('status')
          .gte('booking_date', todayStr);

      final depositRes = await _db
          .from('deposits')
          .select('status, created_at')
          .gte('created_at', '${todayStr}T00:00:00');

      if (!mounted) return;
      setState(() {
        _pendingQueue = (queueRes as List)
            .where((r) => r['status'] == 'pending').length;
        _activeQueue  = (queueRes).where((r) => r['status'] == 'active' || r['status'] == 'called').length;
        _todayDeposits   = (depositRes as List).length;
        _pendingDeposits = (depositRes).where((r) => r['status'] == 'pending').length;
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _subscribeRealtime() {
    _queueChannel = _db
        .channel('admin-queue')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'queue_bookings',
          callback: (_) => _load(),
        )
        .subscribe();

    _depositChannel = _db
        .channel('admin-deposits')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'deposits',
          callback: (_) => _load(),
        )
        .subscribe();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final width = MediaQuery.of(context).size.width;
    final isWide = width >= 600;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _load,
          color: AppColors.primary,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.all(isWide ? 32 : 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── Header ─────────────────────────────
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Admin Dashboard',
                              style: AppTextStyles.headlineMedium),
                          Text(
                            'Welcome, ${auth.profile?.firstName ?? 'Admin'}',
                            style: AppTextStyles.bodyMedium
                                .copyWith(color: AppColors.textSecondary),
                          ),
                        ],
                      ),
                    ),
                    // Live indicator
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: AppColors.success.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 7, height: 7,
                            decoration: const BoxDecoration(
                              color: AppColors.success,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 5),
                          Text('Live',
                              style: AppTextStyles.bodySmall.copyWith(
                                color: AppColors.success,
                                fontWeight: FontWeight.w700,
                              )),
                        ],
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 28),

                if (_loading)
                  const Center(child: CircularProgressIndicator(
                      color: AppColors.primary))
                else ...[
                  // ── Stats grid ──────────────────────
                  isWide
                      ? Row(
                          children: [
                            Expanded(child: _StatCard(label: 'Pending Queue', value: '$_pendingQueue', icon: Icons.queue, color: AppColors.warning)),
                            const SizedBox(width: 16),
                            Expanded(child: _StatCard(label: 'Active / Called', value: '$_activeQueue', icon: Icons.person_pin_circle, color: AppColors.primary)),
                            const SizedBox(width: 16),
                            Expanded(child: _StatCard(label: "Today's Deposits", value: '$_todayDeposits', icon: Icons.payments_outlined, color: AppColors.success)),
                            const SizedBox(width: 16),
                            Expanded(child: _StatCard(label: 'Pending Deposits', value: '$_pendingDeposits', icon: Icons.pending_outlined, color: AppColors.error)),
                          ],
                        )
                      : Column(
                          children: [
                            Row(children: [
                              Expanded(child: _StatCard(label: 'Pending Queue', value: '$_pendingQueue', icon: Icons.queue, color: AppColors.warning)),
                              const SizedBox(width: 12),
                              Expanded(child: _StatCard(label: 'Active / Called', value: '$_activeQueue', icon: Icons.person_pin_circle, color: AppColors.primary)),
                            ]),
                            const SizedBox(height: 12),
                            Row(children: [
                              Expanded(child: _StatCard(label: "Today's Deposits", value: '$_todayDeposits', icon: Icons.payments_outlined, color: AppColors.success)),
                              const SizedBox(width: 12),
                              Expanded(child: _StatCard(label: 'Pending Deposits', value: '$_pendingDeposits', icon: Icons.pending_outlined, color: AppColors.error)),
                            ]),
                          ],
                        ),

                  const SizedBox(height: 28),

                  // ── Quick actions ───────────────────
                  Text('Quick Actions', style: AppTextStyles.titleLarge),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 12, runSpacing: 12,
                    children: [
                      _AdminActionCard(
                        icon: Icons.queue,
                        label: 'Manage Queue',
                        subtitle: 'Call, complete, cancel',
                        onTap: () => context.go('/admin/queue'),
                      ),
                      _AdminActionCard(
                        icon: Icons.account_balance_wallet,
                        label: 'Approve Deposits',
                        subtitle: 'Review pending deposits',
                        onTap: () => context.go('/admin/deposits'),
                      ),
                      _AdminActionCard(
                        icon: Icons.notifications_active,
                        label: 'Send Notification',
                        subtitle: 'Alert customers',
                        onTap: () => context.go('/admin/notifications'),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String   label;
  final String   value;
  final IconData icon;
  final Color    color;
  const _StatCard({required this.label, required this.value,
      required this.icon, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36, height: 36,
            decoration: BoxDecoration(
              color: color.withOpacity(0.12),
              borderRadius: BorderRadius.circular(9),
            ),
            child: Icon(icon, color: color, size: 18),
          ),
          const SizedBox(height: 12),
          Text(value,
              style: AppTextStyles.headlineMedium.copyWith(color: color)),
          const SizedBox(height: 2),
          Text(label, style: AppTextStyles.bodySmall),
        ],
      ),
    );
  }
}

class _AdminActionCard extends StatelessWidget {
  final IconData icon;
  final String   label;
  final String   subtitle;
  final VoidCallback onTap;
  const _AdminActionCard({required this.icon, required this.label,
      required this.subtitle, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final isWide = width >= 600;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: isWide ? 200 : double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.divider),
        ),
        child: Row(
          children: [
            Container(
              width: 42, height: 42,
              decoration: BoxDecoration(
                color: AppColors.primaryLight,
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(icon, color: AppColors.primary, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: AppTextStyles.titleMedium),
                  Text(subtitle, style: AppTextStyles.bodySmall),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded,
                color: AppColors.textHint, size: 18),
          ],
        ),
      ),
    );
  }
}