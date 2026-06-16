import 'dart:async';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_text_styles.dart';
import '../../providers/auth_provider.dart';
import '../../providers/queue_provider.dart';
import '../../providers/notification_provider.dart';
import '../../models/bank_model.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  BankModel? _selectedBank;
  int _queueCount = 0;                // ← live queue count
  RealtimeChannel? _queueChannel;     // ← realtime subscription

  final SupabaseClient _db = Supabase.instance.client;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _init());
  }

  @override
  void dispose() {
    _queueChannel?.unsubscribe();
    super.dispose();
  }

  Future<void> _init() async {
    final queue  = context.read<QueueProvider>();
    final auth   = context.read<AuthProvider>();
    final notif  = context.read<NotificationProvider>();

    await queue.fetchBanks();
    await queue.fetchServices();

    if (auth.user != null) {
      await notif.fetchNotifications(auth.user!.id);
      notif.subscribeToNotifications(auth.user!.id);
    }

    if (queue.banks.isNotEmpty && mounted) {
      setState(() => _selectedBank = queue.banks.first);
      _subscribeToQueueCount(_selectedBank!.id);
    }
  }

  // ── Real‑time queue count for the selected bank ───────
  void _subscribeToQueueCount(String bankId) {
    _queueChannel?.unsubscribe(); // remove old subscription
    _queueChannel = _db
        .channel('home-queue-count-$bankId')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'queue_bookings',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'bank_id',
            value: bankId,
          ),
          callback: (_) => _fetchQueueCount(bankId),
        )
        .subscribe();

    _fetchQueueCount(bankId); // initial fetch
  }

  Future<void> _fetchQueueCount(String bankId) async {
  try {
    final res = await _db
        .from('queue_bookings')
        .select('*')
        .eq('bank_id', bankId)
        .inFilter('status', ['pending', 'active', 'called'])
        .count(CountOption.exact);          // ← count at the end
    if (mounted) {
      setState(() => _queueCount = res.count ?? 0);
    }
  } catch (_) {}
}

  // ── Bank selection change ────────────────────────────
  void _onBankChanged(BankModel? bank) {
    if (bank == null) return;
    setState(() => _selectedBank = bank);
    _subscribeToQueueCount(bank.id);
  }

  String _greeting() {
    final h = DateTime.now().hour;
    if (h < 12) return 'Good morning';
    if (h < 17) return 'Good afternoon';
    return 'Good evening';
  }

  @override
  Widget build(BuildContext context) {
    final auth  = context.watch<AuthProvider>();
    final queue = context.watch<QueueProvider>();
    final notif = context.watch<NotificationProvider>();
    final name  = auth.profile?.firstName ?? 'there';

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 20),

              // ── Top bar ──────────────────────────────
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${_greeting()},',
                          style: AppTextStyles.bodyMedium
                              .copyWith(color: AppColors.textSecondary)),
                      Row(
                        children: [
                          Text(name,
                              style: AppTextStyles.headlineMedium),
                          const SizedBox(width: 4),
                          const Text('👋',
                              style: TextStyle(fontSize: 20)),
                        ],
                      ),
                    ],
                  ),
                  GestureDetector(
                    onTap: () => context.go('/notifications'),
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: AppColors.white,
                            borderRadius: BorderRadius.circular(12),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.06),
                                blurRadius: 8,
                              ),
                            ],
                          ),
                          child: const Icon(Icons.notifications_outlined,
                              color: AppColors.textPrimary, size: 22),
                        ),
                        if (notif.unreadCount > 0)
                          Positioned(
                            top: -2,
                            right: -2,
                            child: Container(
                              width: 16,
                              height: 16,
                              decoration: const BoxDecoration(
                                color: AppColors.error,
                                shape: BoxShape.circle,
                              ),
                              child: Center(
                                child: Text(
                                  '${notif.unreadCount}',
                                  style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 9,
                                      fontWeight: FontWeight.bold),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 24),

              // ── Selected Bank ────────────────────────
              Text('Selected Bank',
                  style: AppTextStyles.bodyMedium.copyWith(
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary)),
              const SizedBox(height: 8),
              _BankDropdown(
                banks:    queue.banks,
                selected: _selectedBank,
                onChanged: _onBankChanged,   // ← triggers realtime subscription
              ),

              const SizedBox(height: 20),

              // ── Queue Status Card (live) ──────────────
              _QueueStatusCard(queueCount: _queueCount),

              const SizedBox(height: 24),

              // ── Quick Actions ────────────────────────
              Text('Quick Actions', style: AppTextStyles.titleLarge),
              const SizedBox(height: 14),
              Row(
                children: [
                  _ActionCard(
                    icon:  Icons.calendar_month_outlined,
                    label: 'Book\nQueue',
                    onTap: () => context.push('/book-queue'),
                  ),
                  const SizedBox(width: 12),
                  _ActionCard(
                    icon:  Icons.account_balance_wallet_outlined,
                    label: 'Deposit\nMoney',
                    onTap: () => context.push('/deposit'),
                  ),
                  const SizedBox(width: 12),
                  _ActionCard(
                    icon:  Icons.qr_code_2_outlined,
                    label: 'QR\nWithdrawal',
                    onTap: () => context.push('/qr-withdrawal'),
                  ),
                ],
              ),

              const SizedBox(height: 28),
            ],
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────
// Bank dropdown card
// ─────────────────────────────────────────────────────────
class _BankDropdown extends StatelessWidget {
  final List<BankModel> banks;
  final BankModel? selected;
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
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.divider),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 6),
        ],
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<BankModel>(
          value:      selected,
          isExpanded: true,
          icon:       const Icon(Icons.keyboard_arrow_down_rounded,
                       color: AppColors.textSecondary),
          style:      AppTextStyles.titleMedium,
          onChanged:  onChanged,
          items: banks.map((b) => DropdownMenuItem(
            value: b,
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: AppColors.primaryLight,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.account_balance,
                      color: AppColors.primary, size: 18),
                ),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(b.name,
                        style: AppTextStyles.titleMedium,
                        overflow: TextOverflow.ellipsis),
                    Text(b.branch, style: AppTextStyles.bodySmall),
                  ],
                ),
              ],
            ),
          )).toList(),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────
// Queue status card – live, realtime count
// ─────────────────────────────────────────────────────────
class _QueueStatusCard extends StatelessWidget {
  final int queueCount;
  const _QueueStatusCard({required this.queueCount});

  String get _crowdLevel {
    if (queueCount == 0) return 'Empty';
    if (queueCount <= 5) return 'Light';
    if (queueCount <= 15) return 'Moderate';
    return 'Busy';
  }

  Color get _badgeColor {
    switch (_crowdLevel) {
      case 'Empty':   return AppColors.success;
      case 'Light':   return AppColors.success;
      case 'Moderate': return AppColors.warning;
      default:        return AppColors.error;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withOpacity(0.3),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Current Queue Status',
                    style: GoogleFonts.poppins(
                        color: AppColors.white.withOpacity(0.8),
                        fontSize: 12,
                        fontWeight: FontWeight.w500)),
                const SizedBox(height: 6),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                  decoration: BoxDecoration(
                    color: _badgeColor,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(_crowdLevel,
                      style: GoogleFonts.poppins(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w700)),
                ),
                const SizedBox(height: 6),
                Text(
                  queueCount == 0
                      ? '0 people in queue'
                      : '$queueCount people in queue',
                  style: GoogleFonts.poppins(
                      color: AppColors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
          // Crowd density visualization
          Column(
            children: [
              Row(
                children: List.generate(5, (i) => Padding(
                  padding: const EdgeInsets.only(left: 4),
                  child: Icon(
                    Icons.person,
                    color: i < (queueCount.clamp(0, 5))
                        ? AppColors.white
                        : AppColors.white.withOpacity(0.35),
                    size: 22,
                  ),
                )),
              ),
              const SizedBox(height: 4),
              Row(
                children: List.generate(5, (i) => Padding(
                  padding: const EdgeInsets.only(left: 4),
                  child: Icon(
                    Icons.person,
                    color: i < ((queueCount - 5).clamp(0, 5))
                        ? AppColors.white
                        : AppColors.white.withOpacity(0.35),
                    size: 22,
                  ),
                )),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────
// Quick action card
// ─────────────────────────────────────────────────────────
class _ActionCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _ActionCard({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 8),
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(14),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: AppColors.primary, size: 24),
              ),
              const SizedBox(height: 10),
              Text(
                label,
                textAlign: TextAlign.center,
                style: AppTextStyles.bodyMedium.copyWith(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w500,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}