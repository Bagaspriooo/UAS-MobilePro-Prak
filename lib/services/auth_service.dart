import 'dart:convert';

import 'package:crypto/crypto.dart';

import '../models/app_user.dart';
import 'backend.dart';

/// Daftar, masuk, dan ubah profil memakai resource `users` di MockAPI.
/// Login memakai username. Password disimpan sebagai hash SHA-256 (bukan
/// teks asli). Ini cukup untuk tugas kuliah; aplikasi sungguhan sebaiknya
/// memakai server autentikasi.
class AuthService {
  String _hash(String password) =>
      sha256.convert(utf8.encode(password)).toString();

  String normalize(String username) => username.trim().toLowerCase();

  Future<List<Map<String, dynamic>>> _findByUsername(String username) async {
    final data = await Backend.get('/users', query: {'username': username});
    if (data is! List) return <Map<String, dynamic>>[];
    // Filter MockAPI bisa mencocokkan sebagian teks, jadi dicek ulang persis.
    return data
        .whereType<Map>()
        .map((m) => Map<String, dynamic>.from(m))
        .where(
          (m) => (m['username']?.toString().toLowerCase() ?? '') == username,
        )
        .toList();
  }

  Future<AppUser> register({
    required String name,
    required String username,
    required String password,
  }) async {
    final u = normalize(username);
    if ((await _findByUsername(u)).isNotEmpty) {
      throw BackendException('username sudah dipakai');
    }
    final created = await Backend.post('/users', {
      'name': name.trim(),
      'username': u,
      'passwordHash': _hash(password),
      'createdAt': DateTime.now().toIso8601String(),
    });
    if (created is! Map || created['id'] == null) {
      throw BackendException('respons server tidak dikenali');
    }
    return AppUser(id: created['id'].toString(), name: name.trim(), username: u);
  }

  Future<AppUser> login(String username, String password) async {
    final u = normalize(username);
    final matches = await _findByUsername(u);
    if (matches.isEmpty) throw BackendException('username belum terdaftar');
    final user = matches.first;
    if (user['passwordHash']?.toString() != _hash(password)) {
      throw BackendException('password salah');
    }
    return AppUser(
      id: user['id'].toString(),
      name: user['name']?.toString() ?? u,
      username: u,
    );
  }

  /// Mengubah nama, username, dan (opsional) password.
  Future<AppUser> updateProfile({
    required AppUser user,
    required String name,
    required String username,
    String? currentPassword,
    String? newPassword,
  }) async {
    final data = await Backend.get('/users/${user.id}');
    if (data is! Map) throw BackendException('data akun tidak ditemukan');
    final record = Map<String, dynamic>.from(data);

    final newUsername = normalize(username);
    if (newUsername != user.username) {
      final taken = (await _findByUsername(newUsername))
          .any((m) => m['id']?.toString() != user.id);
      if (taken) throw BackendException('username sudah dipakai');
    }

    if (newPassword != null && newPassword.isNotEmpty) {
      if (record['passwordHash']?.toString() != _hash(currentPassword ?? '')) {
        throw BackendException('password lama salah');
      }
      record['passwordHash'] = _hash(newPassword);
    }

    record['name'] = name.trim();
    record['username'] = newUsername;
    await Backend.put('/users/${user.id}', record);

    return AppUser(id: user.id, name: name.trim(), username: newUsername);
  }
}

final AuthService authService = AuthService();
