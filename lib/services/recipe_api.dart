import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../data/recipe_store.dart' show categoryByName;
import '../models/recipe.dart';

class RecipeApiException implements Exception {
  RecipeApiException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Detail resep (bahan, langkah, dst.).
class RecipeDetail {
  const RecipeDetail({
    required this.description,
    required this.ingredients,
    required this.steps,
    required this.durationMinutes,
    required this.servings,
    required this.imageUrl,
    this.origin,
  });

  final String description;
  final List<String> ingredients;
  final List<String> steps;
  final int durationMinutes;
  final int servings;
  final String imageUrl;
  final String? origin; // negara asal (bahasa Indonesia)
}

/// Nama area TheMealDB (kata sifat) -> nama negara dalam bahasa Indonesia.
const Map<String, String> _areaCountry = {
  'American': 'Amerika Serikat',
  'British': 'Inggris',
  'Canadian': 'Kanada',
  'Chinese': 'Tiongkok',
  'Croatian': 'Kroasia',
  'Dutch': 'Belanda',
  'Egyptian': 'Mesir',
  'Filipino': 'Filipina',
  'French': 'Prancis',
  'Greek': 'Yunani',
  'Indian': 'India',
  'Indonesian': 'Indonesia',
  'Irish': 'Irlandia',
  'Italian': 'Italia',
  'Jamaican': 'Jamaika',
  'Japanese': 'Jepang',
  'Kenyan': 'Kenya',
  'Malaysian': 'Malaysia',
  'Mexican': 'Meksiko',
  'Moroccan': 'Maroko',
  'Polish': 'Polandia',
  'Portuguese': 'Portugal',
  'Russian': 'Rusia',
  'Spanish': 'Spanyol',
  'Thai': 'Thailand',
  'Tunisian': 'Tunisia',
  'Turkish': 'Turki',
  'Ukrainian': 'Ukraina',
  'Uruguayan': 'Uruguay',
  'Vietnamese': 'Vietnam',
};

/// Negara asal dari nama area; null bila tidak diketahui.
String? countryOf(String area) {
  final a = area.trim();
  if (a.isEmpty || a.toLowerCase() == 'unknown') return null;
  return _areaCountry[a] ?? a;
}

/// Klien untuk API publik gratis (kunci uji "1"):
/// - TheMealDB     (https://www.themealdb.com)      -> resep makanan
/// - TheCocktailDB (https://www.thecocktaildb.com)  -> minuman non-alkohol
///
/// Isi datanya berbahasa Inggris. Durasi, kalori, dan porsi tidak disediakan
/// API, jadi tampil sebagai "-".
class RecipeApi {
  RecipeApi({http.Client? client}) : _client = client ?? http.Client();

  static const String _mealBase = 'https://www.themealdb.com/api/json/v1/1';
  static const String _drinkBase =
      'https://www.thecocktaildb.com/api/json/v1/1';

  final http.Client _client;

  /// Kategori TheMealDB yang dimuat di Beranda -> kategori aplikasi.
  /// Kategori "Pork" sengaja tidak dimuat.
  static const Map<String, String> _mealCategories = {
    'Beef': 'Makanan',
    'Chicken': 'Makanan',
    'Seafood': 'Makanan',
    'Lamb': 'Makanan',
    'Pasta': 'Makanan',
    'Vegetarian': 'Makanan',
    'Breakfast': 'Makanan',
    'Miscellaneous': 'Makanan',
    'Dessert': 'Dessert',
    'Starter': 'Camilan',
    'Side': 'Camilan',
  };

  // ----------------------------------------------------------- HTTP
  Future<dynamic> _getJson(String url) async {
    final res =
        await _client.get(Uri.parse(url)).timeout(const Duration(seconds: 20));
    if (res.statusCode != 200) {
      throw RecipeApiException('server membalas ${res.statusCode}');
    }
    return jsonDecode(utf8.decode(res.bodyBytes));
  }

  List<Map<String, dynamic>> _list(dynamic json, String key) {
    if (json is! Map) return <Map<String, dynamic>>[];
    final v = json[key];
    if (v is! List) return <Map<String, dynamic>>[];
    return v
        .whereType<Map>()
        .map((m) => Map<String, dynamic>.from(m))
        .toList();
  }

  // ------------------------------------------------------ Daftar resep
  /// Memuat beberapa kategori sekaligus. Gagal di sebagian kategori
  /// diabaikan; error hanya dilempar bila semuanya gagal.
  Future<List<Recipe>> fetchRecipes() async {
    final jobs = <Future<List<Recipe>>>[
      _mealArea('Indonesian', 'Makanan'),
      for (final e in _mealCategories.entries) _mealFilter(e.key, e.value),
      _drinks(),
    ];

    final areaFuture =
        _areaMap().catchError((Object _) => <String, String>{});

    var failures = 0;
    final results = await Future.wait(
      jobs.map(
        (f) => f.catchError((Object _) {
          failures++;
          return <Recipe>[];
        }),
      ),
    );
    if (failures == jobs.length) {
      throw RecipeApiException(
        'tidak bisa terhubung ke server (cek internet)',
      );
    }

    // Selang-seling antar kategori supaya Beranda bervariasi.
    final merged = <Recipe>[];
    var i = 0;
    var added = true;
    while (added) {
      added = false;
      for (final list in results) {
        if (i < list.length) {
          merged.add(list[i]);
          added = true;
        }
      }
      i++;
    }
    // Isi negara asal dari daftar per area TheMealDB.
    final areaMap = await areaFuture;
    for (final r in merged) {
      final key = r.remoteKey;
      if (r.origin == null && key != null && key.startsWith('meal:')) {
        r.origin = areaMap[key.substring(5)];
      }
    }
    return merged;
  }

  /// id resep -> negara asal. Gagal sebagian diabaikan.
  Future<Map<String, String>> _areaMap() async {
    final json = await _getJson('$_mealBase/list.php?a=list');
    final areas = _list(json, 'meals')
        .map((m) => _str(m['strArea']))
        .where((a) => a.isNotEmpty && a.toLowerCase() != 'unknown')
        .toList();

    final map = <String, String>{};
    await Future.wait(
      areas.map((area) async {
        try {
          final country = countryOf(area);
          if (country == null) return;
          final j = await _getJson(
            '$_mealBase/filter.php?a=${Uri.encodeQueryComponent(area)}',
          );
          for (final m in _list(j, 'meals')) {
            final id = _str(m['idMeal']);
            if (id.isNotEmpty) map[id] = country;
          }
        } catch (_) {}
      }),
    );
    return map;
  }

  Future<List<Recipe>> _mealFilter(String category, String appCategory) async {
    final json = await _getJson('$_mealBase/filter.php?c=$category');
    return _list(json, 'meals')
        .take(10)
        .map((m) => _summary(m, kind: 'meal', category: appCategory))
        .whereType<Recipe>()
        .toList();
  }

  // Bila area "Indonesian" tidak ada di API, hasilnya kosong (diabaikan).
  Future<List<Recipe>> _mealArea(String area, String appCategory) async {
    final json = await _getJson('$_mealBase/filter.php?a=$area');
    final recipes = _list(json, 'meals')
        .take(20)
        .map((m) => _summary(m, kind: 'meal', category: appCategory))
        .whereType<Recipe>()
        .toList();
    final country = countryOf(area);
    for (final r in recipes) {
      r.origin = country;
    }
    return recipes;
  }

  Future<List<Recipe>> _drinks() async {
    final json = await _getJson('$_drinkBase/filter.php?a=Non_Alcoholic');
    return _list(json, 'drinks')
        .take(15)
        .map((m) => _summary(m, kind: 'drink', category: 'Minuman'))
        .whereType<Recipe>()
        .toList();
  }

  // --------------------------------------------------------- Pencarian
  Future<List<Recipe>> search(String query) async {
    final q = Uri.encodeQueryComponent(query.trim());
    final out = <Recipe>[];
    try {
      final json = await _getJson('$_mealBase/search.php?s=$q');
      for (final m in _list(json, 'meals')) {
        if (_str(m['strCategory']) == 'Pork') continue;
        final r = _fullMeal(m);
        if (r != null) out.add(r);
      }
    } catch (_) {}
    try {
      final json = await _getJson('$_drinkBase/search.php?s=$q');
      for (final m in _list(json, 'drinks')) {
        if (!_isNonAlcoholic(m)) continue;
        final r = _fullDrink(m);
        if (r != null) out.add(r);
      }
    } catch (_) {}
    return out;
  }

  // ------------------------------------------------------------ Detail
  /// [key] berbentuk `meal:<id>` atau `drink:<id>`.
  Future<RecipeDetail> fetchDetail(String key) async {
    final parts = key.split(':');
    final kind = parts.first;
    final id = parts.length > 1 ? parts.last : '';
    if (id.isEmpty) throw RecipeApiException('kode resep tidak valid');

    if (kind == 'drink') {
      final json = await _getJson('$_drinkBase/lookup.php?i=$id');
      final list = _list(json, 'drinks');
      if (list.isEmpty) throw RecipeApiException('resep tidak ditemukan');
      return _drinkDetail(list.first);
    }
    final json = await _getJson('$_mealBase/lookup.php?i=$id');
    final list = _list(json, 'meals');
    if (list.isEmpty) throw RecipeApiException('resep tidak ditemukan');
    return _mealDetail(list.first);
  }

  // --------------------------------------------------------- Pemetaan
  Recipe? _summary(
    Map<String, dynamic> m, {
    required String kind,
    required String category,
  }) {
    final id = _str(m['idMeal'] ?? m['idDrink']);
    final name = _str(m['strMeal'] ?? m['strDrink']);
    if (id.isEmpty || name.isEmpty) return null;
    final cat = categoryByName(category);
    final thumb = _str(m['strMealThumb'] ?? m['strDrinkThumb']);
    return Recipe(
      id: 'api-$kind-$id',
      name: name,
      category: category,
      emoji: cat.emoji,
      color: cat.color,
      imageUrl: thumb.isEmpty ? null : thumb,
      durationMinutes: 0,
      calories: 0,
      servings: 0,
      description: '',
      ingredients: <String>[],
      steps: <String>[],
      isRemote: true,
      remoteKey: '$kind:$id',
    );
  }

  Recipe? _fullMeal(Map<String, dynamic> m) {
    final id = _str(m['idMeal']);
    final name = _str(m['strMeal']);
    if (id.isEmpty || name.isEmpty) return null;
    final category = _mealCategories[_str(m['strCategory'])] ?? 'Makanan';
    final cat = categoryByName(category);
    final d = _mealDetail(m);
    return Recipe(
      id: 'api-meal-$id',
      name: name,
      category: category,
      emoji: cat.emoji,
      color: cat.color,
      imageUrl: d.imageUrl.isEmpty ? null : d.imageUrl,
      durationMinutes: 0,
      calories: 0,
      servings: 0,
      description: d.description,
      ingredients: d.ingredients,
      steps: d.steps,
      isRemote: true,
      remoteKey: 'meal:$id',
      origin: d.origin,
      detailLoaded: true,
    );
  }

  Recipe? _fullDrink(Map<String, dynamic> m) {
    final id = _str(m['idDrink']);
    final name = _str(m['strDrink']);
    if (id.isEmpty || name.isEmpty) return null;
    final cat = categoryByName('Minuman');
    final d = _drinkDetail(m);
    return Recipe(
      id: 'api-drink-$id',
      name: name,
      category: 'Minuman',
      emoji: cat.emoji,
      color: cat.color,
      imageUrl: d.imageUrl.isEmpty ? null : d.imageUrl,
      durationMinutes: 0,
      calories: 0,
      servings: 0,
      description: d.description,
      ingredients: d.ingredients,
      steps: d.steps,
      isRemote: true,
      remoteKey: 'drink:$id',
      detailLoaded: true,
    );
  }

  RecipeDetail _mealDetail(Map<String, dynamic> m) {
    final area = _str(m['strArea']);
    final category = _str(m['strCategory']);
    final desc = [
      if (area.isNotEmpty) 'Masakan $area',
      if (category.isNotEmpty) 'kategori $category',
    ].join(' · ');
    return RecipeDetail(
      description: desc,
      ingredients: _ingredients(m, 20),
      steps: _steps(_str(m['strInstructions'])),
      durationMinutes: 0,
      servings: 0,
      imageUrl: _str(m['strMealThumb']),
      origin: countryOf(area),
    );
  }

  RecipeDetail _drinkDetail(Map<String, dynamic> m) {
    final category = _str(m['strCategory']);
    final glass = _str(m['strGlass']);
    final desc = [
      'Minuman non-alkohol',
      if (category.isNotEmpty) category,
      if (glass.isNotEmpty) 'disajikan dalam $glass',
    ].join(' · ');
    return RecipeDetail(
      description: desc,
      ingredients: _ingredients(m, 15),
      steps: _steps(_str(m['strInstructions'])),
      durationMinutes: 0,
      servings: 0,
      imageUrl: _str(m['strDrinkThumb']),
    );
  }

  bool _isNonAlcoholic(Map<String, dynamic> m) =>
      _str(m['strAlcoholic']).toLowerCase().contains('non');

  String _str(dynamic v) => v == null ? '' : v.toString().trim();

  /// Menggabungkan strMeasureN + strIngredientN.
  List<String> _ingredients(Map<String, dynamic> m, int max) {
    final out = <String>[];
    for (var i = 1; i <= max; i++) {
      final ing = _str(m['strIngredient$i']);
      if (ing.isEmpty) continue;
      final measure = _str(m['strMeasure$i']);
      out.add(measure.isEmpty ? ing : '$measure $ing');
    }
    return out;
  }

  /// Memecah teks instruksi menjadi langkah-langkah.
  List<String> _steps(String text) {
    if (text.isEmpty) return <String>[];
    final numbering = RegExp(
      r'^(step\s*\d+[\s:.\-]*|\d+[\.\)]\s*)',
      caseSensitive: false,
    );
    final byLine = text
        .split(RegExp(r'\r?\n+'))
        .map((s) => s.trim().replaceFirst(numbering, '').trim())
        .where((s) => s.isNotEmpty)
        .toList();

    // Bila isinya satu paragraf panjang, pecah per kalimat.
    if (byLine.length <= 2) {
      final bySentence = text
          .split(RegExp(r'(?<=[.!?])\s+'))
          .map((s) => s.trim())
          .where((s) => s.isNotEmpty)
          .toList();
      if (bySentence.length > byLine.length) return bySentence;
    }
    return byLine;
  }
}

final RecipeApi recipeApi = RecipeApi();
