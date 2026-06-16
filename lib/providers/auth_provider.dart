// lib/providers/auth_provider.dart
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/profile_model.dart';

class AuthProvider extends ChangeNotifier {
  final _client = Supabase.instance.client;

  User?         _user;
  ProfileModel? _profile;
  bool          _isLoading      = false;
  bool          _isInitializing = true;
  String?       _errorMessage;

  // ── Getters ────────────────────────────────────────
  User?         get user            => _user;
  ProfileModel? get profile         => _profile;
  bool          get isLoading       => _isLoading;
  bool          get isInitializing  => _isInitializing;
  bool          get isAuthenticated => _user != null;
  bool          get isAdmin         => _profile?.isAdmin ?? false;
  String?       get errorMessage    => _errorMessage;

  AuthProvider() { _init(); }

  // ── Initialization ────────────────────────────────
  void _init() {
    _user = _client.auth.currentUser;
    if (_user != null) {
      _fetchProfile().then((_) {
        _isInitializing = false;
        notifyListeners();
      });
    } else {
      _isInitializing = false;
      notifyListeners();
    }

    _client.auth.onAuthStateChange.listen((data) {
      _user = data.session?.user;
      _isInitializing = false;
      if (_user != null) {
        _fetchProfile();
      } else {
        _profile = null;
        notifyListeners();
      }
    });
  }

  // ── Sign In ────────────────────────────────────────
  Future<bool> signIn(String email, String password) async {
    _setLoading(true);
    _errorMessage = null;
    try {
      final res = await _client.auth.signInWithPassword(
        email: email.trim(),
        password: password,
      );
      _user = res.user;
      if (_user != null) await _fetchProfile();
      return _user != null;
    } on AuthException catch (e) {
      _errorMessage = e.message;
      return false;
    } catch (_) {
      _errorMessage = 'Something went wrong. Please try again.';
      return false;
    } finally {
      _setLoading(false);
    }
  }

  // ── Sign Up ────────────────────────────────────────
  Future<bool> signUp({
    required String email,
    required String password,
    required String fullName,
    required String phone,
  }) async {
    _setLoading(true);
    _errorMessage = null;
    try {
      final res = await _client.auth.signUp(
        email: email.trim(),
        password: password,
        data: {'full_name': fullName.trim(), 'phone': phone.trim()},
      );
      _user = res.user;
      if (_user != null) {
        // Upsert into profiles (id, full_name, phone, is_admin defaults to false)
        try {
          await _client.from('profiles').upsert({
            'id':        _user!.id,
            'full_name': fullName.trim(),
            'phone':     phone.trim(),
            'is_admin':  false,
          });
        } catch (_) {}
        await _fetchProfile();
      }
      return _user != null;
    } on AuthException catch (e) {
      _errorMessage = e.message;
      return false;
    } catch (_) {
      _errorMessage = 'Something went wrong. Please try again.';
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<void> refreshProfile() async {
  await _fetchProfile();
}

  // ── Sign Out ───────────────────────────────────────
  Future<void> signOut() async {
    await _client.auth.signOut();
    _user = null;
    _profile = null;
    notifyListeners();
  }

  // ── Linked Bank ───────────────────────────────────
  Future<void> setLinkedBank(String bankId) async {
    if (_user == null) return;
    await _client
        .from('profiles')
        .update({'linked_bank_id': bankId})
        .eq('id', _user!.id);
    await _fetchProfile();
  }

  // ── Helpers ───────────────────────────────────────
  Future<void> _fetchProfile() async {
    if (_user == null) return;
    try {
      final data = await _client
          .from('profiles')
          .select()
          .eq('id', _user!.id)
          .single();
      _profile = ProfileModel.fromJson(data);
      notifyListeners();
    } catch (_) {}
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