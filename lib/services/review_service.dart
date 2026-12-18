import '../models/app_user.dart';
import '../models/recipe.dart';
import 'backend.dart';

/// Ulasan resep disimpan di resource `reviews` pada MockAPI.
class ReviewService {
  Future<List<RecipeComment>> fetch(String recipeId) async {
    final data = await Backend.get('/reviews', query: {'recipeId': recipeId});
    if (data is! List) return const [];

    final out = <RecipeComment>[];
    for (final item in data) {
      if (item is! Map) continue;
      // Filter MockAPI bisa mencocokkan sebagian teks, jadi dicek ulang di sini.
      if (item['recipeId']?.toString() != recipeId) continue;
      final rating = int.tryParse('${item['rating']}') ?? 0;
      out.add(
        RecipeComment(
          id: item['id']?.toString(),
          userId: item['userId']?.toString(),
          userName: item['userName']?.toString() ?? 'Pengguna',
          text: item['comment']?.toString() ?? '',
          rating: rating.clamp(1, 5),
          createdAt: DateTime.tryParse(item['createdAt']?.toString() ?? '') ??
              DateTime.now(),
        ),
      );
    }
    out.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return out;
  }

  Future<RecipeComment> post({
    required String recipeId,
    required AppUser user,
    required int rating,
    required String text,
  }) async {
    final now = DateTime.now();
    final created = await Backend.post('/reviews', {
      'recipeId': recipeId,
      'userId': user.id,
      'userName': user.name,
      'rating': rating,
      'comment': text,
      'createdAt': now.toIso8601String(),
    });
    return RecipeComment(
      id: created is Map ? created['id']?.toString() : null,
      userId: user.id,
      userName: user.name,
      text: text,
      rating: rating,
      createdAt: now,
    );
  }
}

final ReviewService reviewService = ReviewService();
