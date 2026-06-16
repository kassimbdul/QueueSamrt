import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/deposit_model.dart';
import '../models/qr_withdrawal_model.dart';

class DepositProvider extends ChangeNotifier {
  final _client = Supabase.instance.client;

  DepositModel?        _lastDeposit;
  List<DepositModel>   _depositHistory   = [];
  QrWithdrawalModel?   _activeQr;
  bool                 _isLoading        = false;
  String?              _errorMessage;

  DepositModel?      get lastDeposit    => _lastDeposit;
  List<DepositModel> get depositHistory => _depositHistory;
  QrWithdrawalModel? get activeQr       => _activeQr;
  bool               get isLoading      => _isLoading;
  String?            get errorMessage   => _errorMessage;

  // ────────────────────────────────────────────────
  // Make a digital deposit
  // ────────────────────────────────────────────────
  Future<DepositModel?> makeDeposit({
    required String userId,
    required String bankId,
    required double amount,
    required String paymentMethod,
  }) async {
    _setLoading(true);
    _errorMessage = null;
    try {
      // Simulate payment gateway — generate a transaction ID
      final txId = 'OM${DateTime.now().millisecondsSinceEpoch}';

      final data = await _client.from('deposits').insert({
        'user_id':        userId,
        'bank_id':        bankId,
        'amount':         amount,
        'currency':       'SLL',
        'payment_method': paymentMethod,
        'transaction_id': txId,
        'status':         'successful',
      }).select('*, bank:banks(*)').single();

      _lastDeposit = DepositModel.fromJson(data);

      // Notify the user
      await _client.from('notifications').insert({
        'user_id': userId,
        'title':   'Payment successful',
        'message': 'Your deposit of Le ${amount.toStringAsFixed(2)} was successful.',
        'type':    'deposit',
      });

      notifyListeners();
      return _lastDeposit;
    } catch (e) {
      _errorMessage = 'Deposit failed. Please try again.';
      notifyListeners();
      return null;
    } finally {
      _setLoading(false);
    }
  }

  Future<void> fetchDepositHistory(String userId) async {
    try {
      final data = await _client
          .from('deposits')
          .select('*, bank:banks(*)')
          .eq('user_id', userId)
          .order('created_at', ascending: false);
      _depositHistory = data.map((e) => DepositModel.fromJson(e)).toList();
      notifyListeners();
    } catch (_) {}
  }

  // ────────────────────────────────────────────────
  // QR Withdrawal
  // ────────────────────────────────────────────────
  Future<void> fetchActiveQr(String userId) async {
    try {
      final data = await _client
          .from('qr_withdrawals')
          .select()
          .eq('user_id', userId)
          .eq('status', 'active')
          .order('created_at', ascending: false)
          .limit(1)
          .maybeSingle();
      _activeQr = data != null ? QrWithdrawalModel.fromJson(data) : null;
      notifyListeners();
    } catch (_) {}
  }

  Future<QrWithdrawalModel?> generateQr({
    required String userId,
    String? bookingId,
  }) async {
    _setLoading(true);
    _errorMessage = null;
    try {
      // Expire any existing active QR
      await _client
          .from('qr_withdrawals')
          .update({'status': 'expired'})
          .eq('user_id', userId)
          .eq('status', 'active');

      // Generate new reference ID
      final refId = 'QWSL${_randomHex(6).toUpperCase()}';
      final qrData = '{"ref":"$refId","uid":"$userId","ts":"${DateTime.now().toIso8601String()}"}';

      final data = await _client.from('qr_withdrawals').insert({
        'user_id':      userId,
        'booking_id':   bookingId,
        'reference_id': refId,
        'qr_data':      qrData,
        'status':       'active',
        'expires_at':   DateTime.now().add(const Duration(hours: 24)).toIso8601String(),
      }).select().single();

      _activeQr = QrWithdrawalModel.fromJson(data);

      // Notification
      await _client.from('notifications').insert({
        'user_id': userId,
        'title':   'QR code generated',
        'message': 'Your QR code for withdrawal is ready.',
        'type':    'qr',
      });

      notifyListeners();
      return _activeQr;
    } catch (e) {
      _errorMessage = 'Could not generate QR code.';
      notifyListeners();
      return null;
    } finally {
      _setLoading(false);
    }
  }

  // ────────────────────────────────────────────────
  String _randomHex(int len) {
    final r = Random();
    return List.generate(len, (_) => r.nextInt(16).toRadixString(16)).join();
  }

  void _setLoading(bool v) { _isLoading = v; notifyListeners(); }
  void clearError()        { _errorMessage = null; notifyListeners(); }
}
