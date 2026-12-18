import 'package:flutter/material.dart';

import '../data/history_store.dart';
import '../data/recipe_store.dart';
import '../theme/app_theme.dart';
import '../widgets/motion.dart';
import '../widgets/recipe_card.dart';

/// Riwayat resep yang pernah dibuka (terbaru di atas).
class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key});

  String _ago(DateTime t) {
    final d = DateTime.now().difference(t);
    if (d.inMinutes < 1) return 'Baru saja';
    if (d.inMinutes < 60) return '${d.inMinutes} menit lalu';
    if (d.inHours < 24) return '${d.inHours} jam lalu';
    if (d.inDays < 7) return '${d.inDays} hari lalu';
    return '${t.day}/${t.month}/${t.year}';
  }

  Future<void> _confirmClear(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: const Icon(Icons.delete_sweep_outlined),
        title: const Text('Hapus semua riwayat?'),
        content: const Text('Daftar resep yang pernah kamu buka akan dikosongkan.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (ok == true) await historyStore.clear();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return ListenableBuilder(
      listenable: historyStore,
      builder: (context, _) {
        final entries = historyStore.entries;
        return Scaffold(
          appBar: AppBar(
            title: Text(
              'Riwayat Menu',
              style: theme.textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            actions: [
              if (entries.isNotEmpty)
                IconButton(
                  tooltip: 'Hapus semua',
                  icon: const Icon(Icons.delete_sweep_outlined),
                  onPressed: () => _confirmClear(context),
                ),
            ],
          ),
          body: entries.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: AnimatedEntry(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          CircleAvatar(
                            radius: 44,
                            backgroundColor: scheme.surfaceContainerHigh,
                            child: Icon(Icons.history,
                                size: 44, color: scheme.primary),
                          ),
                          const SizedBox(height: 16),
                          Text('Belum ada riwayat',
                              style: theme.textTheme.titleMedium),
                          const SizedBox(height: 4),
                          const Text(
                            'Resep yang kamu buka akan tercatat di sini.',
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                  itemCount: entries.length,
                  separatorBuilder: (context, index) =>
                      const SizedBox(height: 12),
                  itemBuilder: (context, i) {
                    final e = entries[i];
                    return AnimatedEntry(
                      key: ValueKey('history-${e.id}'),
                      index: i,
                      child: Dismissible(
                        key: ValueKey('history-dismiss-${e.id}'),
                        direction: DismissDirection.endToStart,
                        background: Container(
                          alignment: Alignment.centerRight,
                          padding: const EdgeInsets.symmetric(horizontal: 24),
                          decoration: BoxDecoration(
                            color: scheme.errorContainer,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Icon(Icons.delete_outline,
                              color: scheme.onErrorContainer),
                        ),
                        onDismissed: (_) => historyStore.remove(e.id),
                        child: PressableScale(
                          onTap: () {
                            final recipe = recipeStore.ensureFromHistory(e);
                            openRecipeDetail(
                                context, recipe, 'history-${e.id}');
                          },
                          child: Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: scheme.surfaceContainerLow,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Row(
                              children: [
                                _HistoryThumb(entry: e),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        e.name,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: theme.textTheme.titleSmall
                                            ?.copyWith(
                                                fontWeight: FontWeight.bold),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        e.subtitle,
                                        style: theme.textTheme.bodySmall
                                            ?.copyWith(
                                                color:
                                                    scheme.onSurfaceVariant),
                                      ),
                                      const SizedBox(height: 6),
                                      Row(
                                        children: [
                                          Icon(Icons.history,
                                              size: 14,
                                              color: scheme.primary),
                                          const SizedBox(width: 4),
                                          Text(_ago(e.viewedAt),
                                              style:
                                                  theme.textTheme.bodySmall),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Hapus dari riwayat',
                                  icon: const Icon(Icons.close),
                                  onPressed: () => historyStore.remove(e.id),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
        );
      },
    );
  }
}

class _HistoryThumb extends StatelessWidget {
  const _HistoryThumb({required this.entry});

  final HistoryEntry entry;

  @override
  Widget build(BuildContext context) {
    final cat = categoryByName(entry.category);
    Widget fallback() => Container(
          color: cat.color.withValues(alpha: 0.16),
          alignment: Alignment.center,
          child: Icon(cat.icon, color: cat.color),
        );
    final url = entry.imageUrl;
    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: SizedBox(
        width: 64,
        height: 64,
        child: (url == null || url.isEmpty)
            ? fallback()
            : Image.network(
                url,
                fit: BoxFit.cover,
                loadingBuilder: (context, child, progress) =>
                    progress == null ? child : fallback(),
                errorBuilder: (context, error, stackTrace) => fallback(),
              ),
      ),
    );
  }
}
