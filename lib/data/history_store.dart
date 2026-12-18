import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/recipe.dart';

/// Satu catatan resep yang pernah dibuka.
class HistoryEntry {
  const HistoryEntry({
    required this.id,
    required this.name,
    required this.category,
    required this.remoteKey,
    required this.viewedAt,
    this.imageUrl,
    this.origin,
  });

  final String id;
  final String name;
  final String category;
  final String remoteKey;
  final String? imageUrl;
  final String? origin;
  final DateTime viewedAt;

  String get subtitle =>
      (origin == null || origin!.isEmpty) ? category : '$category · $origin';

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'category': category,
        'remoteKey': remoteKey,
        'imageUrl': imageUrl,
        'origin': origin,
        'viewedAt': viewedAt.toIso8601String(),
      };

  static HistoryEntry? fromJson(dynamic j) {
    if (j is! Map) return null;
    final id = j['id']?.toString();
    final name = j['name']?.toString();
    final key = j['remoteKey']?.toString();
    if (id == null || name == null || key == null) return null;
    return HistoryEntry(
      id: id,
      name: name,
      category: j['category']?.toString() ?? 'Makanan',
      remoteKey: key,
      imageUrl: j['imageUrl']?.toString(),
      origin: j['origin']?.toString(),
      viewedAt: DateTime.tryParse(j['viewedAt']?.toString() ?? '') ??
          DateTime.now(),
    );
  }
}

/// Riwayat resep yang dibuka, disimpan di perangkat per akun (atau tamu).
/// Hanya resep dari API yang dicatat, karena resep buatan sendiri tidak
/// tersimpan permanen.
class HistoryStore extends ChangeNotifier {
  static const int _maxEntries = 50;

  final List<HistoryEntry> _entries = <HistoryEntry>[];
  String owner = '';

  List<HistoryEntry> get entries => List.unmodifiable(_entries);

  String get _key => 'history_$owner';

  /// Memuat riwayat milik [ownerId] ("guest" untuk tamu).
  Future<void> load(String ownerId) async {
    owner = ownerId;
    _entries.clear();
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_key);
      if (raw != null) {
        final list = jsonDecode(raw);
        if (list is List) {
          for (final j in list) {
            final e = HistoryEntry.fromJson(j);
            if (e != null) _entries.add(e);
          }
        }
      }
    } catch (_) {}
    notifyListeners();
  }

  Future<void> record(Recipe recipe) async {
    final key = recipe.remoteKey;
    if (!recipe.isRemote || key == null) return;
    _entries.removeWhere((e) => e.id == recipe.id);
    _entries.insert(
      0,
      HistoryEntry(
        id: recipe.id,
        name: recipe.name,
        category: recipe.category,
        remoteKey: key,
        imageUrl: recipe.imageUrl,
        origin: recipe.origin,
        viewedAt: DateTime.now(),
      ),
    );
    if (_entries.length > _maxEntries) {
      _entries.removeRange(_maxEntries, _entries.length);
    }
    notifyListeners();
    await _save();
  }

  Future<void> remove(String id) async {
    _entries.removeWhere((e) => e.id == id);
    notifyListeners();
    await _save();
  }

  Future<void> clear() async {
    _entries.clear();
    notifyListeners();
    await _save();
  }

  Future<void> _save() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _key,
        jsonEncode(_entries.map((e) => e.toJson()).toList()),
      );
    } catch (_) {}
  }
}

final HistoryStore historyStore = HistoryStore();
