import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/bank_model.dart';
import '../models/service_model.dart';
import '../models/queue_booking_model.dart';

class QueueProvider extends ChangeNotifier {
  final _client = Supabase.instance.client;

  List<BankModel>      _banks          = [];
  List<ServiceModel>   _services       = [];
  List<QueueBooking>   _bookingHistory = [];
  QueueBooking?        _activeBooking;
  bool                 _isLoading      = false;
  String?              _errorMessage;

  RealtimeChannel? _realtimeChannel;

  List<BankModel>    get banks          => _banks;
  List<ServiceModel> get services       => _services;
  List<QueueBooking> get bookingHistory => _bookingHistory;
  QueueBooking?      get activeBooking  => _activeBooking;
  bool               get isLoading      => _isLoading;
  String?            get errorMessage   => _errorMessage;

  // ────────────────────────────────────────────────
  // Fetch banks & services
  // ────────────────────────────────────────────────
  Future<void> fetchBanks() async {
    try {
      final data = await _client
          .from('banks')
          .select()
          .eq('is_active', true)
          .order('name');
      _banks = data.map((e) => BankModel.fromJson(e)).toList();
      notifyListeners();
    } catch (e) {
      _errorMessage = 'Failed to load banks.';
      notifyListeners();
    }
  }

  Future<void> fetchServices() async {
    try {
      final data = await _client
          .from('services')
          .select()
          .order('sort_order');
      _services = data.map((e) => ServiceModel.fromJson(e)).toList();
      notifyListeners();
    } catch (e) {
      _errorMessage = 'Failed to load services.';
      notifyListeners();
    }
  }

  // ────────────────────────────────────────────────
  // Book a queue slot
  // ────────────────────────────────────────────────
  Future<QueueBooking?> bookQueue({
    required String userId,
    required String bankId,
    required String serviceId,
    required DateTime date,
    required String time, // "10:00 AM"
  }) async {
    _setLoading(true);
    _errorMessage = null;
    try {
      // Generate queue number via Supabase RPC
      final dateStr = '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
      final queueNum = await _client.rpc<String>('generate_queue_number', params: {
        'p_service_id': serviceId,
        'p_booking_date': dateStr,
      });

      // Convert display time to 24h for storage
      final timeStr = _to24h(time);

      final data = await _client.from('queue_bookings').insert({
        'user_id':             userId,
        'bank_id':             bankId,
        'service_id':          serviceId,
        'queue_number':        queueNum,
        'status':              'pending',
        'booking_date':        dateStr,
        'booking_time':        timeStr,
        'estimated_wait_mins': 25,
        'people_ahead':        8,
      }).select('''
        *,
        bank:banks(*),
        service:services(*)
      ''').single();

      final booking = QueueBooking.fromJson(data);
      _activeBooking = booking;

      // Insert a welcome notification
      await _client.from('notifications').insert({
        'user_id': userId,
        'title':   'Queue booked successfully',
        'message': 'Your queue for ${booking.service?.name ?? ''} on '
                   '${booking.bookingDate.day}/${booking.bookingDate.month}/${booking.bookingDate.year} '
                   'at $time has been booked.',
        'type':    'queue',
      });

      notifyListeners();
      return booking;
    } catch (e) {
      _errorMessage = 'Failed to book queue. Please try again.';
      notifyListeners();
      return null;
    } finally {
      _setLoading(false);
    }
  }

  // ────────────────────────────────────────────────
  // Refresh queue status (manual pull)
  // ────────────────────────────────────────────────
  Future<void> refreshQueueStatus(String bookingId) async {
    try {
      final pos = await _client.rpc<int>('get_queue_position', params: {
        'p_booking_id': bookingId,
      });

      final data = await _client
          .from('queue_bookings')
          .select('*, bank:banks(*), service:services(*)')
          .eq('id', bookingId)
          .single();

      _activeBooking = QueueBooking.fromJson(data).copyWith(
        peopleAhead:        pos,
        estimatedWaitMins: pos * 3,
      );
      notifyListeners();
    } catch (_) {}
  }

  // ────────────────────────────────────────────────
  // Realtime subscription for a specific booking
  // ────────────────────────────────────────────────
  void subscribeToBooking(String bookingId) {
    _realtimeChannel?.unsubscribe();
    _realtimeChannel = _client
        .channel('booking_$bookingId')
        .onPostgresChanges(
          event: PostgresChangeEvent.update,
          schema: 'public',
          table: 'queue_bookings',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'id',
            value: bookingId,
          ),
          callback: (payload) {
            if (payload.newRecord.isNotEmpty) {
              final updated = QueueBooking.fromJson(payload.newRecord);
              _activeBooking = updated;
              notifyListeners();
            }
          },
        )
        .subscribe();
  }

  void unsubscribe() => _realtimeChannel?.unsubscribe();

  // ────────────────────────────────────────────────
  // History
  // ────────────────────────────────────────────────
  Future<void> fetchBookingHistory(String userId) async {
    try {
      final data = await _client
          .from('queue_bookings')
          .select('*, bank:banks(*), service:services(*)')
          .eq('user_id', userId)
          .order('created_at', ascending: false);
      _bookingHistory = data.map((e) => QueueBooking.fromJson(e)).toList();
      notifyListeners();
    } catch (_) {}
  }

  // ────────────────────────────────────────────────
  // Helpers
  // ────────────────────────────────────────────────
  String _to24h(String display) {
    // "10:00 AM" → "10:00:00", "01:30 PM" → "13:30:00"
    final parts = display.split(' ');
    if (parts.length < 2) return display;
    final hm  = parts[0].split(':');
    var h      = int.parse(hm[0]);
    final m    = hm[1];
    final ampm = parts[1].toUpperCase();
    if (ampm == 'PM' && h != 12) h += 12;
    if (ampm == 'AM' && h == 12) h = 0;
    return '${h.toString().padLeft(2, '0')}:$m:00';
  }

  void _setLoading(bool v) {
    _isLoading = v;
    notifyListeners();
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }
}
