import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_text_styles.dart';
import '../../models/notification_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/notification_provider.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final auth  = context.read<AuthProvider>();
      final notif = context.read<NotificationProvider>();
      if (auth.user != null) notif.fetchNotifications(auth.user!.id);
    });
  }

  @override
  Widget build(BuildContext context) {
    final auth  = context.watch<AuthProvider>();
    final notif = context.watch<NotificationProvider>();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Notifications'),
        backgroundColor: AppColors.white,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        titleTextStyle: AppTextStyles.headlineSmall,
        actions: [
          if (notif.unreadCount > 0)
            TextButton(
              onPressed: () {
                if (auth.user != null) notif.markAllAsRead(auth.user!.id);
              },
              child: Text('Mark all read',
                  style: AppTextStyles.bodyMedium
                      .copyWith(color: AppColors.primary)),
            ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 430),
          child: notif.isLoading
              ? const Center(
                  child: CircularProgressIndicator(color: AppColors.primary))
              : notif.notifications.isEmpty
                  ? _EmptyState()
                  : RefreshIndicator(
                      color: AppColors.primary,
                      onRefresh: () async {
                        if (auth.user != null) {
                          await notif.fetchNotifications(auth.user!.id);
                        }
                      },
                      child: ListView.separated(
                        padding: const EdgeInsets.symmetric(
                            vertical: 12, horizontal: 16),
                        itemCount: notif.notifications.length,
                        separatorBuilder: (_, __) =>
                            const SizedBox(height: 8),
                        itemBuilder: (_, i) => _NotifCard(
                          notif: notif.notifications[i],
                          onTap: () => notif.markAsRead(
                              notif.notifications[i].id),
                        ),
                      ),
                    ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────
// Notification card
// ─────────────────────────────────────────────────────────
class _NotifCard extends StatelessWidget {
  final NotificationModel notif;
  final VoidCallback      onTap;
  const _NotifCard({required this.notif, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: notif.isRead ? AppColors.white : AppColors.primaryLight,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: notif.isRead
                ? AppColors.divider
                : AppColors.primary.withOpacity(0.25),
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Icon circle
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: _iconBg(notif.type),
                shape: BoxShape.circle,
              ),
              child: Icon(_iconData(notif.type),
                  color: _iconColor(notif.type), size: 20),
            ),
            const SizedBox(width: 12),

            // Content
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(notif.title,
                            style: AppTextStyles.titleMedium.copyWith(
                              fontWeight: notif.isRead
                                  ? FontWeight.w500
                                  : FontWeight.w700,
                            )),
                      ),
                      const SizedBox(width: 8),
                      Text(notif.timeAgo, style: AppTextStyles.bodySmall),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(notif.message, style: AppTextStyles.bodyMedium),
                ],
              ),
            ),

            // Unread dot
            if (!notif.isRead) ...[
              const SizedBox(width: 8),
              Container(
                width: 8,
                height: 8,
                decoration: const BoxDecoration(
                  color: AppColors.primary,
                  shape: BoxShape.circle,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  IconData _iconData(String type) {
    switch (type) {
      case 'queue':   return Icons.people_outline;
      case 'deposit': return Icons.check_circle_outline;
      case 'qr':      return Icons.qr_code_2_outlined;
      default:        return Icons.notifications_outlined;
    }
  }

  Color _iconBg(String type) {
    switch (type) {
      case 'queue':   return AppColors.warning.withOpacity(0.15);
      case 'deposit': return AppColors.success.withOpacity(0.15);
      case 'qr':      return AppColors.textSecondary.withOpacity(0.12);
      default:        return AppColors.primaryLight;
    }
  }

  Color _iconColor(String type) {
    switch (type) {
      case 'queue':   return AppColors.warning;
      case 'deposit': return AppColors.success;
      case 'qr':      return AppColors.textSecondary;
      default:        return AppColors.primary;
    }
  }
}

// ─────────────────────────────────────────────────────────
// Empty state
// ─────────────────────────────────────────────────────────
class _EmptyState extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: AppColors.primaryLight,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.notifications_off_outlined,
                color: AppColors.primary, size: 36),
          ),
          const SizedBox(height: 16),
          Text('No notifications yet',
              style: AppTextStyles.headlineSmall),
          const SizedBox(height: 6),
          Text('You\'ll see booking updates and alerts here.',
              style: AppTextStyles.bodyMedium,
              textAlign: TextAlign.center),
        ],
      ),
    );
  }
}
