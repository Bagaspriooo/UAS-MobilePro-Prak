import 'package:flutter/material.dart';

import '../data/recipe_store.dart';
import '../models/recipe.dart';
import '../screens/recipe_detail_screen.dart';
import 'app_notification.dart';
import 'motion.dart';

void openRecipeDetail(BuildContext context, Recipe recipe, String heroTag) {
  Navigator.of(context).push(
    MaterialPageRoute(
      builder: (_) => RecipeDetailScreen(recipe: recipe, heroTag: heroTag),
    ),
  );
}

String ratingLabel(Recipe r) =>
    r.ratingCount == 0 ? 'Baru' : r.averageRating.toStringAsFixed(1);

/// Gambar resep: foto upload > foto dari URL > ikon pastel sesuai kategori.
class RecipeThumb extends StatelessWidget {
  const RecipeThumb({
    super.key,
    required this.recipe,
    this.width,
    this.height,
    this.fontSize = 36,
    this.borderRadius = BorderRadius.zero,
  });

  final Recipe recipe;
  final double? width;
  final double? height;

  /// Ukuran ikon cadangan (dipakai bila tidak ada foto).
  final double fontSize;
  final BorderRadius borderRadius;

  Widget _fallback() {
    final cat = categoryByName(recipe.category);
    return Container(
      width: double.infinity,
      height: double.infinity,
      alignment: Alignment.center,
      color: cat.color.withValues(alpha: 0.16),
      child: Icon(cat.icon, size: fontSize, color: cat.color),
    );
  }

  Widget _image() {
    final bytes = recipe.imageBytes;
    if (bytes != null) {
      return Image.memory(
        bytes,
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
      );
    }
    final url = recipe.imageUrl;
    if (url != null && url.isNotEmpty) {
      return Image.network(
        url,
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
        loadingBuilder: (context, child, progress) =>
            progress == null ? child : _fallback(),
        errorBuilder: (context, error, stackTrace) => _fallback(),
      );
    }
    return _fallback();
  }

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: borderRadius,
      child: SizedBox(width: width, height: height, child: _image()),
    );
  }
}

/// Tombol hati dengan animasi. [overlay] = dipakai di atas foto.
class FavoriteButton extends StatelessWidget {
  const FavoriteButton({super.key, required this.recipe, this.overlay = false});

  final Recipe recipe;
  final bool overlay;

  @override
  Widget build(BuildContext context) {
    final fav = recipe.isFavorite;
    final Color? iconColor =
        fav ? Colors.redAccent : (overlay ? Colors.white : null);
    return IconButton(
      tooltip: fav ? 'Hapus dari favorit' : 'Tambah ke favorit',
      style: overlay
          ? IconButton.styleFrom(
              backgroundColor: Colors.black.withValues(alpha: 0.35),
            )
          : null,
      onPressed: () {
        recipeStore.toggleFavorite(recipe);
        if (recipe.isFavorite) {
          showAppNotification(
            context,
            title: 'Ditambahkan ke favorit',
            message: recipe.name,
            icon: Icons.favorite,
            color: Colors.redAccent,
          );
        }
      },
      icon: AnimatedSwitcher(
        duration: const Duration(milliseconds: 260),
        transitionBuilder: (child, animation) => ScaleTransition(
          scale: CurvedAnimation(parent: animation, curve: Curves.elasticOut),
          child: child,
        ),
        child: Icon(
          fav ? Icons.favorite : Icons.favorite_border,
          key: ValueKey<bool>(fav),
          color: iconColor,
        ),
      ),
    );
  }
}

class _Info extends StatelessWidget {
  const _Info(this.icon, this.label, {this.color});

  final IconData icon;
  final String label;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = color ?? Theme.of(context).colorScheme.onSurfaceVariant;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: c),
        const SizedBox(width: 3),
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(color: c),
        ),
      ],
    );
  }
}

class _RatingPill extends StatelessWidget {
  const _RatingPill(this.recipe);

  final Recipe recipe;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.star_rounded, size: 16, color: Colors.amber),
          const SizedBox(width: 3),
          Text(
            ratingLabel(recipe),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}

/// Kartu besar untuk daftar horizontal (Resep Populer).
class RecipePopularCard extends StatelessWidget {
  const RecipePopularCard({super.key, required this.recipe});

  final Recipe recipe;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cat = categoryByName(recipe.category);
    final tag = 'popular-${recipe.id}';
    return Padding(
      padding: const EdgeInsets.only(right: 14),
      child: SizedBox(
        width: 220,
        child: PressableScale(
          onTap: () => openRecipeDetail(context, recipe, tag),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.14),
                  blurRadius: 16,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Hero(
                    tag: tag,
                    child: RecipeThumb(
                      recipe: recipe,
                      width: double.infinity,
                      height: double.infinity,
                      fontSize: 72,
                    ),
                  ),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.transparent,
                          Colors.black.withValues(alpha: 0.78),
                        ],
                        stops: const [0.4, 1],
                      ),
                    ),
                  ),
                  Positioned(top: 12, left: 12, child: _RatingPill(recipe)),
                  Positioned(
                    top: 4,
                    right: 4,
                    child: FavoriteButton(recipe: recipe, overlay: true),
                  ),
                  Positioned(
                    left: 16,
                    right: 16,
                    bottom: 14,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 8,
                              height: 8,
                              decoration: BoxDecoration(
                                color: cat.color,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                recipe.subtitle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.bodySmall
                                    ?.copyWith(color: Colors.white70),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          recipe.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            _Info(Icons.timer_outlined,
                                recipe.durationText,
                                color: Colors.white70),
                            const SizedBox(width: 12),
                            _Info(Icons.local_fire_department_outlined,
                                recipe.caloriesText,
                                color: Colors.white70),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Kartu baris untuk daftar "Semua Resep" dan halaman Favorit.
/// [heroPrefix] harus berbeda antar daftar yang tampil bersamaan.
class RecipeListCard extends StatelessWidget {
  const RecipeListCard({
    super.key,
    required this.recipe,
    this.heroPrefix = 'list',
  });

  final Recipe recipe;
  final String heroPrefix;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final cat = categoryByName(recipe.category);
    final tag = '$heroPrefix-${recipe.id}';

    return PressableScale(
      onTap: () => openRecipeDetail(context, recipe, tag),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: scheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(22),
        ),
        child: Row(
          children: [
            Hero(
              tag: tag,
              child: RecipeThumb(
                recipe: recipe,
                width: 72,
                height: 72,
                fontSize: 32,
                borderRadius: BorderRadius.circular(18),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    recipe.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    recipe.subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall
                        ?.copyWith(color: scheme.onSurfaceVariant),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: cat.color,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          '${recipe.durationText} · ${recipe.servingsText}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Icon(Icons.star_rounded,
                          size: 14, color: Colors.amber[700]),
                      const SizedBox(width: 2),
                      Text(
                        ratingLabel(recipe),
                        style: theme.textTheme.bodySmall
                            ?.copyWith(fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            FavoriteButton(recipe: recipe),
          ],
        ),
      ),
    );
  }
}
