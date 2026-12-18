import 'package:flutter/material.dart';

import '../data/recipe_store.dart';
import '../data/auth_store.dart';
import '../data/history_store.dart';
import '../models/recipe.dart';
import '../services/backend.dart';
import '../widgets/app_notification.dart';
import 'login_screen.dart';
import '../theme/app_theme.dart';
import '../widgets/motion.dart';
import '../widgets/recipe_card.dart';

class RecipeDetailScreen extends StatefulWidget {
  const RecipeDetailScreen({super.key, required this.recipe, this.heroTag});

  final Recipe recipe;
  final String? heroTag;

  @override
  State<RecipeDetailScreen> createState() => _RecipeDetailScreenState();
}

class _RecipeDetailScreenState extends State<RecipeDetailScreen> {
  int _tab = 0; // 0 = Bahan, 1 = Langkah, 2 = Ulasan
  final Set<int> _checkedIngredients = <int>{};
  final Set<int> _doneSteps = <int>{};

  final TextEditingController _commentController = TextEditingController();
  int _rating = 0;
  bool _submitting = false;
  bool _reviewsLoading = false;
  String? _reviewsError;

  static const List<String> _ratingLabels = [
    'Pilih rating',
    'Kurang',
    'Cukup',
    'Enak',
    'Sangat enak',
    'Luar biasa',
  ];

  bool _detailLoading = false;
  String? _detailError;

  @override
  void initState() {
    super.initState();
    if (widget.recipe.isRemote && !widget.recipe.detailLoaded) {
      _detailLoading = true;
      _fetchDetail();
    }
    _reviewsLoading = true;
    _fetchReviews();
    // Catat ke riwayat setelah frame pertama (hindari notifikasi saat build).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      historyStore.record(widget.recipe);
    });
  }

  Future<void> _fetchDetail() async {
    try {
      await recipeStore.loadDetail(widget.recipe);
    } catch (_) {
      if (mounted) {
        setState(() => _detailError = 'Gagal memuat detail resep.');
      }
    } finally {
      if (mounted) setState(() => _detailLoading = false);
    }
  }

  void _retryDetail() {
    setState(() {
      _detailLoading = true;
      _detailError = null;
    });
    _fetchDetail();
  }

  Future<void> _fetchReviews() async {
    try {
      await recipeStore.loadReviews(widget.recipe);
      if (mounted) setState(() => _reviewsError = null);
    } catch (e) {
      if (mounted) {
        setState(() => _reviewsError =
            e is BackendException ? e.message : 'gagal memuat ulasan');
      }
    } finally {
      if (mounted) setState(() => _reviewsLoading = false);
    }
  }

  void _retryReviews() {
    setState(() {
      _reviewsLoading = true;
      _reviewsError = null;
    });
    _fetchReviews();
  }

  // Tampilan sementara untuk resep API: memuat / gagal / data kosong.
  Widget? _pendingDetail(bool isEmpty, String emptyText) {
    if (_detailLoading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 32),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (_detailError != null && isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 24),
        child: Column(
          children: [
            Text(_detailError!),
            const SizedBox(height: 12),
            FilledButton.tonal(
              onPressed: _retryDetail,
              child: const Text('Coba lagi'),
            ),
          ],
        ),
      );
    }
    if (isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 24),
        child: Text(emptyText),
      );
    }
    return null;
  }

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(behavior: SnackBarBehavior.floating, content: Text(message)),
      );
  }

  Future<void> _submitReview() async {
    final text = _commentController.text.trim();
    if (_rating == 0) {
      _showMessage('Pilih rating bintang 1-5 terlebih dahulu.');
      return;
    }
    if (text.isEmpty) {
      _showMessage('Komentar tidak boleh kosong.');
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() => _submitting = true);
    try {
      await recipeStore.submitReview(widget.recipe, _rating, text);
      if (!mounted) return;
      _commentController.clear();
      setState(() => _rating = 0);
      showAppNotification(
        context,
        title: 'Ulasan terkirim',
        message: 'Terima kasih sudah berbagi pendapat!',
        icon: Icons.rate_review_outlined,
        color: Colors.green,
      );
    } on BackendException catch (e) {
      if (mounted) _showMessage('Gagal mengirim ulasan: ${e.message}');
    } catch (_) {
      if (mounted) _showMessage('Gagal mengirim ulasan. Coba lagi.');
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  String _formatDate(DateTime d) => '${d.day}/${d.month}/${d.year}';

  @override
  Widget build(BuildContext context) {
    final recipe = widget.recipe;
    final tag = widget.heroTag ?? 'recipe-${recipe.id}';

    return ListenableBuilder(
      listenable: Listenable.merge([recipeStore, authStore]),
      builder: (context, _) {
        return Scaffold(
          body: CustomScrollView(
            slivers: [
              SliverAppBar(
                pinned: true,
                stretch: true,
                expandedHeight: 300,
                leading: Padding(
                  padding: const EdgeInsets.all(8),
                  child: IconButton.filled(
                    style: IconButton.styleFrom(
                      backgroundColor: Colors.black.withValues(alpha: 0.4),
                      foregroundColor: Colors.white,
                    ),
                    tooltip: 'Kembali',
                    onPressed: () => Navigator.of(context).maybePop(),
                    icon: const Icon(Icons.arrow_back),
                  ),
                ),
                actions: [
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: FavoriteButton(recipe: recipe, overlay: true),
                  ),
                ],
                flexibleSpace: FlexibleSpaceBar(
                  stretchModes: const [StretchMode.zoomBackground],
                  background: Stack(
                    fit: StackFit.expand,
                    children: [
                      Hero(
                        tag: tag,
                        child: RecipeThumb(
                          recipe: recipe,
                          width: double.infinity,
                          height: double.infinity,
                          fontSize: 120,
                        ),
                      ),
                      DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.black.withValues(alpha: 0.35),
                              Colors.transparent,
                            ],
                            stops: const [0, 0.4],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 760),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 20, 20, 40),
                      child: _buildContent(context, recipe),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildContent(BuildContext context, Recipe recipe) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          recipe.name,
          style: headingStyle(size: 28),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 12,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: scheme.primaryContainer,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                recipe.category,
                style: TextStyle(
                  color: scheme.onPrimaryContainer,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            if (recipe.origin != null && recipe.origin!.isNotEmpty)
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerHigh,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.public, size: 16, color: scheme.primary),
                    const SizedBox(width: 6),
                    Text(
                      'Asal: ${recipe.origin}',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.star_rounded, color: Colors.amber[700]),
                const SizedBox(width: 4),
                Text(
                  ratingLabel(recipe),
                  style: theme.textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(width: 6),
                Text('(${recipe.ratingCount} ulasan)'),
              ],
            ),
          ],
        ),
        const SizedBox(height: 20),
        Row(
          children: [
            Expanded(
              child: _InfoTile(
                icon: Icons.timer_outlined,
                value: recipe.durationMinutes > 0 ? '${recipe.durationMinutes}' : '-',
                label: 'Menit',
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _InfoTile(
                icon: Icons.local_fire_department_outlined,
                value: recipe.calories > 0 ? '${recipe.calories}' : '-',
                label: 'Kkal',
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _InfoTile(
                icon: Icons.people_outline,
                value: recipe.servings > 0 ? '${recipe.servings}' : '-',
                label: 'Porsi',
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        if (recipe.description.isNotEmpty) ...[
          Text(recipe.description, style: theme.textTheme.bodyLarge),
          const SizedBox(height: 12),
        ],
        if (recipe.isRemote)
          Text(
            'Sumber data: TheMealDB / TheCocktailDB',
            style: theme.textTheme.bodySmall
                ?.copyWith(color: scheme.onSurfaceVariant),
          ),
        const SizedBox(height: 24),
        SizedBox(
          width: double.infinity,
          child: SegmentedButton<int>(
            showSelectedIcon: false,
            segments: [
              const ButtonSegment(value: 0, label: Text('Bahan')),
              const ButtonSegment(value: 1, label: Text('Langkah')),
              ButtonSegment(
                value: 2,
                label: Text('Ulasan (${recipe.comments.length})'),
              ),
            ],
            selected: {_tab},
            onSelectionChanged: (s) => setState(() => _tab = s.first),
          ),
        ),
        const SizedBox(height: 20),
        AnimatedSize(
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
          alignment: Alignment.topCenter,
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            child: KeyedSubtree(
              key: ValueKey<int>(_tab),
              child: switch (_tab) {
                0 => _buildIngredients(context, recipe),
                1 => _buildSteps(context, recipe),
                _ => _buildReviews(context, recipe),
              },
            ),
          ),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------- Bahan
  Widget _buildIngredients(BuildContext context, Recipe recipe) {
    final pending = _pendingDetail(
        recipe.ingredients.isEmpty, 'Bahan belum tersedia untuk resep ini.');
    if (pending != null) return pending;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final total = recipe.ingredients.length;
    final checked = _checkedIngredients.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '$checked dari $total bahan sudah siap',
          style: theme.textTheme.bodyMedium,
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(
            value: total == 0 ? 0 : checked / total,
            minHeight: 8,
          ),
        ),
        const SizedBox(height: 12),
        for (var i = 0; i < total; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Material(
              color: scheme.surfaceContainerLow,
              borderRadius: BorderRadius.circular(16),
              clipBehavior: Clip.antiAlias,
              child: CheckboxListTile(
                controlAffinity: ListTileControlAffinity.leading,
                value: _checkedIngredients.contains(i),
                onChanged: (v) => setState(() {
                  if (v == true) {
                    _checkedIngredients.add(i);
                  } else {
                    _checkedIngredients.remove(i);
                  }
                }),
                title: Text(
                  recipe.ingredients[i],
                  style: TextStyle(
                    decoration: _checkedIngredients.contains(i)
                        ? TextDecoration.lineThrough
                        : null,
                    color: _checkedIngredients.contains(i)
                        ? scheme.onSurfaceVariant
                        : null,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  // -------------------------------------------------------------- Langkah
  Widget _buildSteps(BuildContext context, Recipe recipe) {
    final pending = _pendingDetail(
        recipe.steps.isEmpty, 'Langkah belum tersedia untuk resep ini.');
    if (pending != null) return pending;
    final scheme = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Tap langkah untuk menandai yang sudah selesai.',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        const SizedBox(height: 12),
        for (var i = 0; i < recipe.steps.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              decoration: BoxDecoration(
                color: _doneSteps.contains(i)
                    ? scheme.primaryContainer
                    : scheme.surfaceContainerLow,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () => setState(() {
                    if (!_doneSteps.remove(i)) _doneSteps.add(i);
                  }),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        CircleAvatar(
                          radius: 14,
                          backgroundColor: _doneSteps.contains(i)
                              ? scheme.primary
                              : scheme.surfaceContainerHighest,
                          foregroundColor: _doneSteps.contains(i)
                              ? scheme.onPrimary
                              : scheme.onSurface,
                          child: _doneSteps.contains(i)
                              ? const Icon(Icons.check, size: 16)
                              : Text(
                                  '${i + 1}',
                                  style: const TextStyle(fontSize: 12),
                                ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            recipe.steps[i],
                            style: TextStyle(
                              decoration: _doneSteps.contains(i)
                                  ? TextDecoration.lineThrough
                                  : null,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  // --------------------------------------------------------------- Ulasan
  Widget _buildReviews(BuildContext context, Recipe recipe) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Ringkasan rating
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: scheme.surfaceContainerLow,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            children: [
              Text(
                ratingLabel(recipe),
                style: theme.textTheme.displaySmall
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _StarRow(value: recipe.averageRating, size: 22),
                    const SizedBox(height: 4),
                    Text('Dari ${recipe.ratingCount} ulasan'),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        Text(
          'Beri Rating & Komentar',
          style: theme.textTheme.titleMedium
              ?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        if (!authStore.loggedIn)
          _buildLoginPrompt(context)
        else
          _buildReviewForm(context),
        const SizedBox(height: 28),
        Text(
          'Ulasan Pengguna (${recipe.comments.length})',
          style: theme.textTheme.titleMedium
              ?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        if (!Backend.isConfigured)
          const Text(
            'Ulasan online belum aktif (backend MockAPI belum dikonfigurasi).',
          )
        else if (_reviewsLoading)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (_reviewsError != null)
          Row(
            children: [
              Expanded(child: Text('Gagal memuat ulasan: $_reviewsError')),
              TextButton(
                onPressed: _retryReviews,
                child: const Text('Coba lagi'),
              ),
            ],
          )
        else if (recipe.comments.isEmpty)
          const Text('Belum ada komentar. Jadilah yang pertama!')
        else
          for (final c in recipe.comments)
            AnimatedEntry(
              key: ObjectKey(c),
              child: Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const CircleAvatar(
                          radius: 14,
                          child: Icon(Icons.person, size: 16),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            c.userName,
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                        Text(
                          _formatDate(c.createdAt),
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    _StarRow(value: c.rating.toDouble(), size: 18),
                    const SizedBox(height: 6),
                    Text(c.text),
                  ],
                ),
              ),
            ),
      ],
    );
  }

  Widget _buildLoginPrompt(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Icon(Icons.lock_outline, color: scheme.primary),
          const SizedBox(width: 12),
          const Expanded(
            child: Text('Masuk dulu untuk memberi rating dan komentar.'),
          ),
          const SizedBox(width: 8),
          FilledButton.tonal(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => const LoginScreen(asRoute: true),
              ),
            ),
            child: const Text('Masuk'),
          ),
        ],
      ),
    );
  }

  Widget _buildReviewForm(BuildContext context) {
    final theme = Theme.of(context);
    final user = authStore.user;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (user != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Text(
              'Ulasan sebagai ${user.name}',
              style: theme.textTheme.bodySmall,
            ),
          ),
        Row(
          children: [
            for (var i = 1; i <= 5; i++)
              IconButton(
                visualDensity: VisualDensity.compact,
                tooltip: '$i bintang',
                onPressed: () => setState(() => _rating = i),
                icon: AnimatedScale(
                  scale: i == _rating ? 1.25 : 1,
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOutBack,
                  child: Icon(
                    i <= _rating
                        ? Icons.star_rounded
                        : Icons.star_outline_rounded,
                    size: 36,
                    color: Colors.amber[700],
                  ),
                ),
              ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                _ratingLabels[_rating],
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodyMedium,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _commentController,
          minLines: 3,
          maxLines: 5,
          decoration: InputDecoration(
            labelText: 'Tulis komentar',
            alignLabelWithHint: true,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          height: 50,
          child: FilledButton.icon(
            style: FilledButton.styleFrom(shape: const StadiumBorder()),
            onPressed: _submitting ? null : _submitReview,
            icon: _submitting
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2.5),
                  )
                : const Icon(Icons.send),
            label: const Text('Kirim Ulasan'),
          ),
        ),
      ],
    );
  }

}

class _InfoTile extends StatelessWidget {
  const _InfoTile({
    required this.icon,
    required this.value,
    required this.label,
  });

  final IconData icon;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        children: [
          Icon(icon, color: scheme.primary),
          const SizedBox(height: 6),
          Text(
            value,
            style: theme.textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
          Text(label, style: theme.textTheme.bodySmall),
        ],
      ),
    );
  }
}

class _StarRow extends StatelessWidget {
  const _StarRow({required this.value, required this.size});

  final double value;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 1; i <= 5; i++)
          Icon(
            value >= i
                ? Icons.star_rounded
                : (value >= i - 0.5
                    ? Icons.star_half_rounded
                    : Icons.star_outline_rounded),
            size: size,
            color: Colors.amber[700],
          ),
      ],
    );
  }
}
