import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/notification_model.dart';

class NotificationProvider extends ChangeNotifier {
  final _client = Supabase.instance.client;

  List<NotificationModel> _notifications = [];
  RealtimeChannel?        _channel;
  bool                    _isLoading     = false;

  List<NotificationModel> get notifications  => _notifications;
  bool                    get isLoading      => _isLoading;
  int                     get unreadCount    =>
      _notifications.where((n) => !n.isRead).length;

  // ────────────────────────────────────────────────
  // Fetch all notifications for user
  // ────────────────────────────────────────────────
  Future<void> fetchNotifications(String userId) async {
    _isLoading = true;
    notifyListeners();
    try {
      final data = await _client
          .from('notifications')
          .select()
          .eq('user_id', userId)
          .order('created_at', ascending: false)
          .limit(50);
      _notifications = data.map((e) => NotificationModel.fromJson(e)).toList();
    } catch (_) {}
    _isLoading = false;
    notifyListeners();
  }

  // ────────────────────────────────────────────────
  // Subscribe to realtime inserts on the notifications table
  // ────────────────────────────────────────────────
  void subscribeToNotifications(String userId) {
    _channel?.unsubscribe();
    _channel = _client
        .channel('notifications_$userId')
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'notifications',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'user_id',
            value: userId,
          ),
          callback: (payload) {
            if (payload.newRecord.isNotEmpty) {
              final n = NotificationModel.fromJson(payload.newRecord);
              _notifications = [n, ..._notifications];
              notifyListeners();
            }
          },
        )
        .subscribe();
  }

  // ────────────────────────────────────────────────
  // Mark a single notification as read
  // ────────────────────────────────────────────────
  Future<void> markAsRead(String id) async {
    try {
      await _client.from('notifications').update({'is_read': true}).eq('id', id);
      final idx = _notifications.indexWhere((n) => n.id == id);
      if (idx >= 0) {
        _notifications[idx] = NotificationModel(
          id:        _notifications[idx].id,
          userId:    _notifications[idx].userId,
          title:     _notifications[idx].title,
          message:   _notifications[idx].message,
          type:      _notifications[idx].type,
          isRead:    true,
          createdAt: _notifications[idx].createdAt,
        );
        notifyListeners();
      }
    } catch (_) {}
  }

  // ────────────────────────────────────────────────
  // Mark all as read
  // ────────────────────────────────────────────────
  Future<void> markAllAsRead(String userId) async {
    try {
      await _client
          .from('notifications')
          .update({'is_read': true})
          .eq('user_id', userId)
          .eq('is_read', false);
      _notifications = _notifications
          .map((n) => NotificationModel(
                id: n.id, userId: n.userId, title: n.title,
                message: n.message, type: n.type, isRead: true, createdAt: n.createdAt,
              ))
          .toList();
      notifyListeners();
    } catch (_) {}
  }

  void unsubscribe() => _channel?.unsubscribe();
}
