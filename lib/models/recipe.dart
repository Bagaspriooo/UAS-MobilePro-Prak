import 'dart:typed_data';

import 'package:flutter/material.dart';

/// Ulasan (rating + komentar) dari pengguna untuk sebuah resep.
class RecipeComment {
  const RecipeComment({
    this.id,
    this.userId,
    required this.userName,
    required this.text,
    required this.rating,
    required this.createdAt,
  });

  final String? id; // id ulasan di backend
  final String? userId;
  final String userName;
  final String text;
  final int rating; // 1 - 5
  final DateTime createdAt;
}

/// Model resep. Resep dari API ([isRemote]) awalnya hanya berisi data ringkas;
/// bahan, langkah, dan deskripsi diisi belakangan lewat [applyDetail].
class Recipe {
  Recipe({
    required this.id,
    required this.name,
    required this.category,
    required this.emoji,
    required this.color,
    required this.durationMinutes,
    required this.calories,
    required this.servings,
    required this.description,
    required this.ingredients,
    required this.steps,
    this.imageUrl,
    this.imageBytes,
    this.origin,
    this.initialRating = 0,
    this.initialRatingCount = 0,
    this.isFavorite = false,
    this.isRemote = false,
    this.remoteKey,
    this.detailLoaded = false,
    List<RecipeComment>? comments,
  }) : comments = comments ?? <RecipeComment>[];

  final String id;
  final String name;
  final String category;
  final String emoji;
  final Color color;
  final int calories; // 0 = tidak diketahui (API tidak menyediakan kalori)

  int durationMinutes; // 0 = tidak diketahui
  int servings; // 0 = tidak diketahui
  String description;
  List<String> ingredients;
  List<String> steps;

  /// Foto dari internet atau hasil upload ([imageBytes]).
  /// Kalau keduanya kosong, tampil ikon pastel sesuai kategori.
  String? imageUrl;
  final Uint8List? imageBytes;

  /// Negara asal makanan (dalam bahasa Indonesia), null bila tidak diketahui.
  String? origin;

  /// Rating awal (opsional); rating utama dihitung dari ulasan di backend.
  final double initialRating;
  final int initialRatingCount;

  bool isFavorite;
  final List<RecipeComment> comments;

  /// Resep yang berasal dari API.
  final bool isRemote;
  final String? remoteKey;
  bool detailLoaded;

  int get ratingCount => initialRatingCount + comments.length;

  double get averageRating {
    if (ratingCount == 0) return 0;
    final commentSum = comments.fold<int>(0, (sum, c) => sum + c.rating);
    return (initialRating * initialRatingCount + commentSum) / ratingCount;
  }

  String get durationText => durationMinutes > 0 ? '$durationMinutes mnt' : '- mnt';
  String get servingsText => servings > 0 ? '$servings porsi' : '- porsi';
  String get caloriesText => calories > 0 ? '$calories kkal' : '- kkal';

  /// Contoh: "Makanan · Jepang".
  String get subtitle =>
      (origin == null || origin!.isEmpty) ? category : '$category · $origin';

  void applyDetail({
    String? description,
    List<String>? ingredients,
    List<String>? steps,
    int? durationMinutes,
    int? servings,
    String? imageUrl,
    String? origin,
  }) {
    if (description != null && description.isNotEmpty) {
      this.description = description;
    }
    if (ingredients != null && ingredients.isNotEmpty) {
      this.ingredients = ingredients;
    }
    if (steps != null && steps.isNotEmpty) this.steps = steps;
    if (durationMinutes != null && durationMinutes > 0) {
      this.durationMinutes = durationMinutes;
    }
    if (servings != null && servings > 0) this.servings = servings;
    if (imageUrl != null && imageUrl.isNotEmpty) this.imageUrl = imageUrl;
    if (origin != null && origin.isNotEmpty) this.origin = origin;
    detailLoaded = true;
  }
}
