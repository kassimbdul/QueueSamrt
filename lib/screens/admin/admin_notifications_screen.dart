import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_text_styles.dart';
import '../../widgets/app_button.dart';

class AdminNotificationsScreen extends StatefulWidget {
  const AdminNotificationsScreen({super.key});
  @override
  State<AdminNotificationsScreen> createState() =>
      _AdminNotificationsScreenState();
}

class _AdminNotificationsScreenState
    extends State<AdminNotificationsScreen> {
  final _db          = Supabase.instance.client;
  final _titleCtrl   = TextEditingController();
  final _messageCtrl = TextEditingController();   // renamed for clarity
  bool  _sending     = false;
  bool  _sendToAll   = true;
  String? _targetUserId;
  List<Map<String, dynamic>> _users    = [];
  List<Map<String, dynamic>> _sentList = [];

  @override
  void initState() {
    super.initState();
    _loadUsers();
    _loadSent();
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _messageCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadUsers() async {
    try {
      final res = await _db
          .from('profiles')
          .select('id, full_name, phone')
          .eq('is_admin', false)
          .order('full_name');
      setState(() {
        _users = List<Map<String, dynamic>>.from(res as List);
      });
    } catch (_) {}
  }

  Future<void> _loadSent() async {
    try {
      final res = await _db
          .from('notifications')
          .select('*, profiles(full_name)')
          .order('created_at', ascending: false)
          .limit(30);
      setState(() {
        _sentList = List<Map<String, dynamic>>.from(res as List);
      });
    } catch (_) {}
  }

  Future<void> _send() async {
    if (_titleCtrl.text.trim().isEmpty || _messageCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Title and message are required.'),
            backgroundColor: AppColors.error));
      return;
    }
    setState(() => _sending = true);
    try {
      if (_sendToAll) {
        // Insert a notification for each non-admin user
        final rows = _users.map((u) => {
          'user_id': u['id'],
          'title':   _titleCtrl.text.trim(),
          'message': _messageCtrl.text.trim(),   // ✅ was 'body'
          'type':    'general',                  // ✅ was 'admin_broadcast'
          'is_read': false,
        }).toList();
        if (rows.isNotEmpty) {
          await _db.from('notifications').insert(rows);
        }
      } else if (_targetUserId != null) {
        await _db.from('notifications').insert({
          'user_id': _targetUserId,
          'title':   _titleCtrl.text.trim(),
          'message': _messageCtrl.text.trim(),   // ✅ was 'body'
          'type':    'general',                  // ✅ was 'admin_direct'
          'is_read': false,
        });
      }
      _titleCtrl.clear();
      _messageCtrl.clear();
      await _loadSent();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Notification sent!'),
              backgroundColor: AppColors.success));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'),
              backgroundColor: AppColors.error));
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.of(context).size.width >= 600;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.all(isWide ? 32 : 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Send Notification',
                  style: AppTextStyles.headlineMedium),
              const SizedBox(height: 20),

              Container(
                padding: const EdgeInsets.all(18),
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
                        _TargetChip(
                          label: 'All Customers',
                          selected: _sendToAll,
                          onTap: () => setState(() {
                            _sendToAll    = true;
                            _targetUserId = null;
                          }),
                        ),
                        const SizedBox(width: 8),
                        _TargetChip(
                          label: 'Specific User',
                          selected: !_sendToAll,
                          onTap: () => setState(() => _sendToAll = false),
                        ),
                      ],
                    ),
                    if (!_sendToAll) ...[
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        value: _targetUserId,
                        hint: const Text('Select customer'),
                        decoration: const InputDecoration(
                          contentPadding: EdgeInsets.symmetric(
                              horizontal: 12, vertical: 12),
                        ),
                        items: _users.map((u) => DropdownMenuItem(
                          value: u['id'] as String,
                          child: Text(
                              '${u['full_name']} — ${u['phone']}'),
                        )).toList(),
                        onChanged: (v) =>
                            setState(() => _targetUserId = v),
                      ),
                    ],
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _titleCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Notification title',
                        prefixIcon: Icon(Icons.title,
                            color: AppColors.textHint, size: 20),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _messageCtrl,   // ✅ updated controller name
                      maxLines: 3,
                      decoration: const InputDecoration(
                        labelText: 'Message',
                        prefixIcon: Icon(Icons.message_outlined,
                            color: AppColors.textHint, size: 20),
                        alignLabelWithHint: true,
                      ),
                    ),
                    const SizedBox(height: 16),
                    AppButton(
                      label: _sendToAll
                          ? 'Send to All Customers'
                          : 'Send to Customer',
                      isLoading: _sending,
                      icon: Icons.send_outlined,
                      onPressed: _send,
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 28),

              // ── Recently Sent ──────────────────────
              Text('Recently Sent', style: AppTextStyles.titleLarge),
              const SizedBox(height: 12),
              ..._sentList.map((n) => Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.divider),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 36, height: 36,
                      decoration: BoxDecoration(
                        color: AppColors.primaryLight,
                        borderRadius: BorderRadius.circular(9),
                      ),
                      child: const Icon(Icons.notifications_outlined,
                          color: AppColors.primary, size: 18),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(n['title'] ?? '',
                              style: AppTextStyles.titleMedium),
                          Text(n['message'] ?? '',     // ✅ was 'body'
                              style: AppTextStyles.bodySmall,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis),
                          const SizedBox(height: 2),
                          Text(
                            (n['profiles'] as Map?)?['full_name'] ?? 'All',
                            style: AppTextStyles.bodySmall
                                .copyWith(color: AppColors.primary),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              )),
            ],
          ),
        ),
      ),
    );
  }
}

class _TargetChip extends StatelessWidget {
  final String   label;
  final bool     selected;
  final VoidCallback onTap;
  const _TargetChip({required this.label, required this.selected,
      required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : AppColors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
              color: selected ? AppColors.primary : AppColors.divider),
        ),
        child: Text(label,
            style: TextStyle(
              color:      selected ? AppColors.white : AppColors.textSecondary,
              fontSize:   13,
              fontWeight: FontWeight.w500,
            )),
      ),
    );
  }
}