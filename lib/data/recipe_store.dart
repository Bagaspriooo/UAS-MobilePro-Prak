import 'dart:async';

import 'package:flutter/material.dart';

import '../models/recipe.dart';
import '../services/backend.dart';
import '../services/recipe_api.dart';
import '../services/review_service.dart';
import 'auth_store.dart';
import 'history_store.dart';

/// Kategori resep (dipakai untuk filter di Beranda & dropdown form tambah).
class RecipeCategory {
  const RecipeCategory({
    required this.name,
    required this.icon,
    required this.emoji,
    required this.color,
  });

  final String name;
  final IconData icon;
  final String emoji;
  final Color color;
}

const List<RecipeCategory> recipeCategories = [
  RecipeCategory(
    name: 'Makanan',
    icon: Icons.restaurant,
    emoji: '🍛',
    color: Colors.orange,
  ),
  RecipeCategory(
    name: 'Minuman',
    icon: Icons.local_drink,
    emoji: '🥤',
    color: Colors.blue,
  ),
  RecipeCategory(
    name: 'Dessert',
    icon: Icons.icecream,
    emoji: '🍨',
    color: Colors.purple,
  ),
  RecipeCategory(
    name: 'Camilan',
    icon: Icons.cookie,
    emoji: '🍪',
    color: Colors.green,
  ),
];

RecipeCategory categoryByName(String name) {
  return recipeCategories.firstWhere(
    (c) => c.name == name,
    orElse: () => recipeCategories.first,
  );
}

/// Penyimpan state resep. Sumber data (tanpa data dummy):
/// 1. resep dari TheMealDB (makanan) dan TheCocktailDB (minuman),
/// 2. resep buatan pengguna lewat form Tambah Menu (disimpan lokal),
/// 3. ulasan dari backend MockAPI (resource `reviews`).
/// Favorit masih disimpan di memori aplikasi.
class RecipeStore extends ChangeNotifier {
  final List<Recipe> _userRecipes = <Recipe>[];
  final List<Recipe> _apiRecipes = <Recipe>[];
  bool _loading = false;
  String? _error;

  bool get isLoading => _loading;

  /// Pesan error terakhir saat memuat dari API (null kalau sukses).
  String? get error => _error;

  int get userRecipeCount => _userRecipes.length;

  List<Recipe> get recipes =>
      List.unmodifiable([..._userRecipes, ..._apiRecipes]);

  List<Recipe> get favorites =>
      recipes.where((r) => r.isFavorite).toList(growable: false);

  void add(Recipe recipe) {
    _userRecipes.insert(0, recipe);
    notifyListeners();
  }

  void toggleFavorite(Recipe recipe) {
    recipe.isFavorite = !recipe.isFavorite;
    notifyListeners();
  }

  // ------------------------------------------------------- Resep (API)
  Future<void> loadFromApi() async {
    if (_loading) return;
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      final fetched = await recipeApi.fetchRecipes();
      if (fetched.isEmpty) {
        throw RecipeApiException('API tidak mengembalikan resep');
      }
      _mergeApi(fetched);
    } catch (e) {
      _error = _friendly(e);
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  /// Mencari ke API lalu menggabungkan hasilnya ke daftar. Error diabaikan
  /// (pencarian lokal tetap jalan).
  Future<void> searchRemote(String query) async {
    if (query.trim().length < 2) return;
    try {
      final found = await recipeApi.search(query);
      if (found.isEmpty) return;
      _mergeApi(found);
      notifyListeners();
    } catch (_) {}
  }

  /// Mengisi bahan, langkah, dan deskripsi resep dari endpoint detail.
  Future<void> loadDetail(Recipe recipe) async {
    final key = recipe.remoteKey;
    if (!recipe.isRemote || recipe.detailLoaded || key == null) return;
    final d = await recipeApi.fetchDetail(key);
    recipe.applyDetail(
      description: d.description,
      ingredients: d.ingredients,
      steps: d.steps,
      durationMinutes: d.durationMinutes,
      servings: d.servings,
      imageUrl: d.imageUrl,
      origin: d.origin,
    );
    notifyListeners();
  }

  // ----------------------------------------------------- Ulasan (API)
  /// Mengambil ulasan sebuah resep dari backend dan menggantikan daftar lokal.
  Future<void> loadReviews(Recipe recipe) async {
    if (!Backend.isConfigured) return;
    final reviews = await reviewService.fetch(recipe.id);
    recipe.comments
      ..clear()
      ..addAll(reviews);
    notifyListeners();
  }

  /// Mengirim ulasan ke backend. Harus sudah login.
  Future<void> submitReview(Recipe recipe, int rating, String text) async {
    final user = authStore.user;
    if (user == null) {
      throw BackendException('masuk dulu untuk memberi ulasan');
    }
    final review = await reviewService.post(
      recipeId: recipe.id,
      user: user,
      rating: rating,
      text: text,
    );
    recipe.comments.insert(0, review);
    notifyListeners();
  }

  /// Mengembalikan resep untuk sebuah catatan riwayat. Bila belum ada di
  /// daftar (mis. setelah aplikasi dibuka ulang), dibuat dari catatan itu.
  Recipe ensureFromHistory(HistoryEntry e) {
    for (final r in recipes) {
      if (r.id == e.id) return r;
    }
    final cat = categoryByName(e.category);
    final recipe = Recipe(
      id: e.id,
      name: e.name,
      category: e.category,
      emoji: cat.emoji,
      color: cat.color,
      imageUrl: e.imageUrl,
      origin: e.origin,
      durationMinutes: 0,
      calories: 0,
      servings: 0,
      description: '',
      ingredients: <String>[],
      steps: <String>[],
      isRemote: true,
      remoteKey: e.remoteKey,
    );
    _apiRecipes.add(recipe);
    notifyListeners();
    return recipe;
  }

  // Resep yang sudah ada dipertahankan (agar favorit & ulasan tidak hilang).

  void _mergeApi(List<Recipe> incoming) {
    final known = <String, Recipe>{for (final r in _apiRecipes) r.id: r};
    for (final r in incoming) {
      known.putIfAbsent(r.id, () => r);
    }
    _apiRecipes
      ..clear()
      ..addAll(known.values);
  }

  String _friendly(Object e) {
    if (e is TimeoutException) return 'koneksi terlalu lama';
    if (e is RecipeApiException) return e.message;
    return 'tidak bisa terhubung ke server';
  }
}

final RecipeStore recipeStore = RecipeStore();
