import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/app_user.dart';
import '../services/auth_service.dart';
import '../services/backend.dart';

/// Status login. Sesi (id, nama, username) disimpan di perangkat agar tidak
/// perlu login ulang saat aplikasi dibuka lagi. Password tidak disimpan.
class AuthStore extends ChangeNotifier {
  AppUser? _user;
  bool _guest = false;
  bool _ready = false;
  bool _welcomePending = false;

  bool get ready => _ready;
  AppUser? get user => _user;
  bool get loggedIn => _user != null;
  bool get isGuest => _guest;

  /// Perlu menampilkan layar login (belum login dan belum memilih tamu).
  bool get needsAuth => _user == null && !_guest;

  static const _kId = 'user_id';
  static const _kName = 'user_name';
  static const _kUsername = 'user_username';

  Future<void> restore() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final id = prefs.getString(_kId);
      final name = prefs.getString(_kName);
      final username = prefs.getString(_kUsername);
      if (id != null && name != null && username != null) {
        _user = AppUser(id: id, name: name, username: username);
      }
    } catch (_) {}
    _ready = true;
    notifyListeners();
  }

  Future<void> login(String username, String password) async {
    final user = await authService.login(username, password);
    await _setUser(user, welcome: true);
  }

  Future<void> register(String name, String username, String password) async {
    final user = await authService.register(
      name: name,
      username: username,
      password: password,
    );
    await _setUser(user, welcome: true);
  }

  Future<void> updateProfile({
    required String name,
    required String username,
    String? currentPassword,
    String? newPassword,
  }) async {
    final current = _user;
    if (current == null) throw BackendException('belum login');
    final updated = await authService.updateProfile(
      user: current,
      name: name,
      username: username,
      currentPassword: currentPassword,
      newPassword: newPassword,
    );
    await _setUser(updated, welcome: false);
  }

  void continueAsGuest() {
    _guest = true;
    notifyListeners();
  }

  Future<void> logout() async {
    _user = null;
    _guest = false;
    _welcomePending = false;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_kId);
      await prefs.remove(_kName);
      await prefs.remove(_kUsername);
    } catch (_) {}
    notifyListeners();
  }

  /// True sekali saja setelah login/daftar baru (untuk dialog sambutan).
  bool consumeWelcome() {
    final w = _welcomePending;
    _welcomePending = false;
    return w;
  }

  Future<void> _setUser(AppUser user, {required bool welcome}) async {
    _user = user;
    _guest = false;
    _welcomePending = welcome;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kId, user.id);
      await prefs.setString(_kName, user.name);
      await prefs.setString(_kUsername, user.username);
    } catch (_) {}
    notifyListeners();
  }
}

final AuthStore authStore = AuthStore();
