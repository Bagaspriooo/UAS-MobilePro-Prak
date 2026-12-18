import 'dart:async';

import 'package:flutter/material.dart';

import '../data/recipe_store.dart';
import '../models/recipe.dart';
import '../theme/app_theme.dart';
import '../theme/theme_controller.dart';
import '../widgets/motion.dart';
import '../widgets/recipe_card.dart';
import '../data/auth_store.dart';
import '../widgets/app_notification.dart';
import 'add_recipe_screen.dart';
import 'favorite_screen.dart';
import 'profile_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;
  String _query = '';
  String? _selectedCategory; // null = semua kategori
  final TextEditingController _searchController = TextEditingController();
  Timer? _searchTimer;

  @override
  void initState() {
    super.initState();
    recipeStore.loadFromApi();
    // Dialog sambutan setelah login / daftar.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final user = authStore.user;
      if (authStore.consumeWelcome() && user != null) {
        showWelcomeDialog(context, user.name);
      }
    });
  }

  @override
  void dispose() {
    _searchTimer?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  // Cari berdasarkan nama masakan ATAU bahan.
  List<Recipe> _applyFilter(List<Recipe> all) {
    final q = _query.trim().toLowerCase();
    return all.where((r) {
      final matchCategory =
          _selectedCategory == null || r.category == _selectedCategory;
      final matchQuery = q.isEmpty ||
          r.name.toLowerCase().contains(q) ||
          r.ingredients.any((i) => i.toLowerCase().contains(q));
      return matchCategory && matchQuery;
    }).toList();
  }

  void _resetFilter() {
    _searchController.clear();
    setState(() {
      _query = '';
      _selectedCategory = null;
    });
  }

  Future<void> _openAddRecipe() async {
    final added = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const AddRecipeScreen()),
    );
    if (added == true && mounted) {
      showAppNotification(
        context,
        title: 'Resep ditambahkan',
        message: 'Resep barumu sudah masuk ke daftar.',
        icon: Icons.check_circle_outline,
        color: Colors.green,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return ListenableBuilder(
      listenable: recipeStore,
      builder: (context, _) {
        final favCount = recipeStore.favorites.length;
        return Scaffold(
          body: SafeArea(
            bottom: false,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              child: KeyedSubtree(
                key: ValueKey<int>(_currentIndex),
                child: switch (_currentIndex) {
                  0 => _buildHome(context),
                  1 => const FavoriteScreen(),
                  _ => const ProfileScreen(),
                },
              ),
            ),
          ),
          bottomNavigationBar: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Tombol merah lebar hanya muncul di tab Beranda.
              AnimatedSize(
                duration: const Duration(milliseconds: 250),
                curve: Curves.easeOut,
                child: _currentIndex == 0
                    ? Container(
                        color: scheme.surface,
                        padding: const EdgeInsets.fromLTRB(20, 10, 20, 10),
                        child: SizedBox(
                          width: double.infinity,
                          height: 56,
                          child: FilledButton.icon(
                            style: FilledButton.styleFrom(
                              shape: const StadiumBorder(),
                              textStyle: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            onPressed: _openAddRecipe,
                            icon: const Icon(Icons.add),
                            label: const Text('Tambah Menu'),
                          ),
                        ),
                      )
                    : const SizedBox(width: double.infinity),
              ),
              NavigationBar(
                selectedIndex: _currentIndex,
                onDestinationSelected: (i) =>
                    setState(() => _currentIndex = i),
                destinations: [
                  const NavigationDestination(
                    icon: Icon(Icons.home_outlined),
                    selectedIcon: Icon(Icons.home),
                    label: 'Beranda',
                  ),
                  NavigationDestination(
                    icon: Badge(
                      isLabelVisible: favCount > 0,
                      label: Text('$favCount'),
                      child: const Icon(Icons.favorite_border),
                    ),
                    selectedIcon: Badge(
                      isLabelVisible: favCount > 0,
                      label: Text('$favCount'),
                      child: const Icon(Icons.favorite),
                    ),
                    label: 'Favorit',
                  ),
                  const NavigationDestination(
                    icon: Icon(Icons.person_outline),
                    selectedIcon: Icon(Icons.person),
                    label: 'Profil',
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildHome(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    final filtered = _applyFilter(recipeStore.recipes);
    final sorted = [...filtered]
      ..sort((a, b) => b.averageRating.compareTo(a.averageRating));
    final popular = sorted.take(5).toList();
    final filterActive = _query.trim().isNotEmpty || _selectedCategory != null;

    return RefreshIndicator(
      onRefresh: recipeStore.loadFromApi,
      child: CustomScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
        // ---------------------------------------------- Logo + judul + cari
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: scheme.primary,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(Icons.ramen_dining,
                          color: scheme.onPrimary, size: 24),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Nusantara Rasa',
                        style: theme.textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),
                    ),
                    IconButton(
                      tooltip: isDark ? 'Mode terang' : 'Mode gelap',
                      onPressed: () {
                        themeModeNotifier.value =
                            isDark ? ThemeMode.light : ThemeMode.dark;
                      },
                      icon: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 300),
                        transitionBuilder: (child, animation) =>
                            RotationTransition(
                          turns: Tween<double>(begin: 0.75, end: 1)
                              .animate(animation),
                          child:
                              FadeTransition(opacity: animation, child: child),
                        ),
                        child: Icon(
                          isDark
                              ? Icons.light_mode_outlined
                              : Icons.dark_mode_outlined,
                          key: ValueKey<bool>(isDark),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 22),
                Text('Mau masak apa, chef?', style: headingStyle(size: 30)),
                const SizedBox(height: 16),
                TextField(
                  controller: _searchController,
                  onChanged: (v) {
                    setState(() => _query = v);
                    // Cari juga ke API (ditunda 0,5 detik setelah berhenti mengetik).
                    _searchTimer?.cancel();
                    _searchTimer = Timer(
                      const Duration(milliseconds: 500),
                      () => recipeStore.searchRemote(v),
                    );
                  },
                  textInputAction: TextInputAction.search,
                  decoration: InputDecoration(
                    hintText: 'Cari masakan atau bahan',
                    filled: true,
                    fillColor: scheme.surfaceContainerLow,
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _query.isEmpty
                        ? null
                        : IconButton(
                            icon: const Icon(Icons.clear),
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _query = '');
                            },
                          ),
                    contentPadding: const EdgeInsets.symmetric(vertical: 16),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),

        // ------------------------------------------------- Chip kategori
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.only(top: 18),
            child: SizedBox(
              height: 42,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                itemCount: recipeCategories.length + 1,
                separatorBuilder: (context, index) => const SizedBox(width: 10),
                itemBuilder: (context, i) {
                  if (i == 0) {
                    return _FilterPill(
                      label: 'Semua',
                      selected: _selectedCategory == null,
                      onTap: () => setState(() => _selectedCategory = null),
                    );
                  }
                  final cat = recipeCategories[i - 1];
                  return _FilterPill(
                    label: cat.name,
                    icon: cat.icon,
                    selected: _selectedCategory == cat.name,
                    onTap: () => setState(() {
                      // Tekan lagi untuk membatalkan filter kategori.
                      _selectedCategory =
                          _selectedCategory == cat.name ? null : cat.name;
                    }),
                  );
                },
              ),
            ),
          ),
        ),

        // ------------------------------------- Status memuat / error API
        if (recipeStore.isLoading)
          const SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.fromLTRB(20, 14, 20, 0),
              child: ClipRRect(
                borderRadius: BorderRadius.all(Radius.circular(8)),
                child: LinearProgressIndicator(minHeight: 4),
              ),
            ),
          ),
        if (recipeStore.error != null)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
              child: Container(
                padding: const EdgeInsets.fromLTRB(14, 8, 8, 8),
                decoration: BoxDecoration(
                  color: scheme.errorContainer,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    Icon(Icons.cloud_off, color: scheme.onErrorContainer),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Tidak bisa memuat resep dari API '
                        '(${recipeStore.error}).',
                        style: TextStyle(
                          color: scheme.onErrorContainer,
                          fontSize: 13,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: () => recipeStore.loadFromApi(),
                      child: const Text('Coba lagi'),
                    ),
                  ],
                ),
              ),
            ),
          ),

        // ------------------------------------------------ Resep Populer
        if (popular.isNotEmpty) ...[
          const SliverToBoxAdapter(
            child: _SectionHeader(title: 'Resep Populer'),
          ),
          SliverToBoxAdapter(
            child: SizedBox(
              height: 280,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(20, 4, 6, 20),
                itemCount: popular.length,
                itemBuilder: (context, i) => AnimatedEntry(
                  key: ValueKey('popular-${popular[i].id}'),
                  index: i,
                  child: RecipePopularCard(recipe: popular[i]),
                ),
              ),
            ),
          ),
        ],

        // ------------------------------------------------- Semua Resep
        SliverToBoxAdapter(
          child: _SectionHeader(
            title: _selectedCategory ?? 'Semua Resep',
            trailing: filterActive
                ? TextButton.icon(
                    onPressed: _resetFilter,
                    icon: const Icon(Icons.close, size: 18),
                    label: const Text('Reset'),
                  )
                : Text(
                    '${filtered.length} resep',
                    style: theme.textTheme.bodyMedium
                        ?.copyWith(color: scheme.onSurfaceVariant),
                  ),
          ),
        ),
        if (filtered.isEmpty)
          SliverToBoxAdapter(child: _buildEmpty(context))
        else
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
            sliver: SliverList(
              delegate: SliverChildBuilderDelegate(
                (context, i) => AnimatedEntry(
                  key: ValueKey('list-${filtered[i].id}'),
                  index: i,
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: RecipeListCard(recipe: filtered[i]),
                  ),
                ),
                childCount: filtered.length,
              ),
            ),
          ),
      ],
      ),
    );
  }

  Widget _buildEmpty(BuildContext context) {
    final theme = Theme.of(context);
    // Belum ada resep sama sekali: sedang memuat atau API gagal.
    if (recipeStore.recipes.isEmpty) {
      if (recipeStore.isLoading) return const SizedBox(height: 160);
      return Padding(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 40),
        child: Column(
          children: [
            CircleAvatar(
              radius: 40,
              backgroundColor: theme.colorScheme.surfaceContainerHigh,
              child: Icon(Icons.cloud_off,
                  size: 40, color: theme.colorScheme.primary),
            ),
            const SizedBox(height: 16),
            Text('Resep belum bisa dimuat', style: theme.textTheme.titleMedium),
            const SizedBox(height: 4),
            const Text('Periksa koneksi internet lalu coba lagi.'),
            const SizedBox(height: 12),
            FilledButton.tonal(
              onPressed: () => recipeStore.loadFromApi(),
              child: const Text('Coba lagi'),
            ),
          ],
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 40),
      child: AnimatedEntry(
        child: Column(
          children: [
            CircleAvatar(
              radius: 40,
              backgroundColor: theme.colorScheme.surfaceContainerHigh,
              child: Icon(
                Icons.search_off,
                size: 40,
                color: theme.colorScheme.primary,
              ),
            ),
            const SizedBox(height: 16),
            Text('Resep tidak ditemukan', style: theme.textTheme.titleMedium),
            const SizedBox(height: 4),
            const Text('Coba kata kunci atau kategori lain.'),
            const SizedBox(height: 12),
            FilledButton.tonal(
              onPressed: _resetFilter,
              child: const Text('Reset filter'),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, this.trailing});

  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 14),
      child: Row(
        children: [
          Expanded(child: Text(title, style: headingStyle(size: 20))),
          ?trailing,
        ],
      ),
    );
  }
}

class _FilterPill extends StatelessWidget {
  const _FilterPill({
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final fg = selected ? scheme.surface : scheme.onSurface;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOut,
      decoration: BoxDecoration(
        color: selected ? scheme.onSurface : scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[
                  Icon(icon, size: 16, color: fg),
                  const SizedBox(width: 6),
                ],
                Text(
                  label,
                  style: TextStyle(
                    color: fg,
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
