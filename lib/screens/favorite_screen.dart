import 'package:flutter/material.dart';

import '../data/recipe_store.dart';
import '../theme/app_theme.dart';
import '../widgets/motion.dart';
import '../widgets/recipe_card.dart';

/// Halaman Resep Favorit. Dipakai sebagai isi tab "Favorit" di HomeScreen.
/// Geser kartu ke kiri/kanan untuk menghapus dari favorit (ada tombol Urungkan).
class FavoriteScreen extends StatelessWidget {
  const FavoriteScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return ListenableBuilder(
      listenable: recipeStore,
      builder: (context, _) {
        final favorites = recipeStore.favorites;

        return SafeArea(
          bottom: false,
          child: CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Favorit',
                        style: headingStyle(size: 30),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        favorites.isEmpty
                            ? 'Belum ada resep tersimpan'
                            : '${favorites.length} resep tersimpan  •  geser kartu untuk menghapus',
                        style: theme.textTheme.bodyMedium
                            ?.copyWith(color: scheme.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
              ),
              if (favorites.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.all(32),
                      child: AnimatedEntry(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            CircleAvatar(
                              radius: 48,
                              backgroundColor: scheme.surfaceContainerHigh,
                              child: Icon(
                                Icons.favorite_border,
                                size: 48,
                                color: scheme.primary,
                              ),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'Belum ada resep favorit',
                              style: theme.textTheme.titleMedium,
                            ),
                            const SizedBox(height: 4),
                            const Text(
                              'Tekan ikon hati pada resep untuk menyimpannya di sini.',
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, i) {
                        final recipe = favorites[i];
                        return AnimatedEntry(
                          key: ValueKey('fav-entry-${recipe.id}'),
                          index: i,
                          child: Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: Dismissible(
                              key: ValueKey('fav-${recipe.id}'),
                              direction: DismissDirection.horizontal,
                              background: _dismissBackground(
                                  context, Alignment.centerLeft),
                              secondaryBackground: _dismissBackground(
                                  context, Alignment.centerRight),
                              onDismissed: (_) {
                                recipeStore.toggleFavorite(recipe);
                                ScaffoldMessenger.of(context)
                                  ..hideCurrentSnackBar()
                                  ..showSnackBar(
                                    SnackBar(
                                      behavior: SnackBarBehavior.floating,
                                      content: Text(
                                          '${recipe.name} dihapus dari favorit'),
                                      action: SnackBarAction(
                                        label: 'Urungkan',
                                        onPressed: () =>
                                            recipeStore.toggleFavorite(recipe),
                                      ),
                                    ),
                                  );
                              },
                              child: RecipeListCard(recipe: recipe, heroPrefix: 'fav'),
                            ),
                          ),
                        );
                      },
                      childCount: favorites.length,
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _dismissBackground(BuildContext context, Alignment alignment) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      alignment: alignment,
      padding: const EdgeInsets.symmetric(horizontal: 24),
      decoration: BoxDecoration(
        color: scheme.errorContainer,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Icon(Icons.delete_outline, color: scheme.onErrorContainer),
    );
  }
}
