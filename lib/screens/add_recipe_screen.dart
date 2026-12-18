import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../data/recipe_store.dart';
import '../models/recipe.dart';
import '../theme/app_theme.dart';

class AddRecipeScreen extends StatefulWidget {
  const AddRecipeScreen({super.key});

  @override
  State<AddRecipeScreen> createState() => _AddRecipeScreenState();
}

class _AddRecipeScreenState extends State<AddRecipeScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _durationController = TextEditingController();
  final _caloriesController = TextEditingController();
  final _servingsController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _ingredientsController = TextEditingController();
  final _stepsController = TextEditingController();
  final _originController = TextEditingController();

  final ImagePicker _picker = ImagePicker();
  Uint8List? _imageBytes;

  String _category = recipeCategories.first.name;

  @override
  void dispose() {
    _nameController.dispose();
    _durationController.dispose();
    _caloriesController.dispose();
    _servingsController.dispose();
    _descriptionController.dispose();
    _ingredientsController.dispose();
    _stepsController.dispose();
    _originController.dispose();
    super.dispose();
  }

  // ------------------------------------------------------------- Foto
  Future<void> _pickImage(ImageSource source) async {
    try {
      final file = await _picker.pickImage(
        source: source,
        maxWidth: 1280,
        imageQuality: 85,
      );
      if (file == null) return;
      final bytes = await file.readAsBytes();
      if (!mounted) return;
      setState(() => _imageBytes = bytes);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Gagal memilih foto. Coba lagi.')),
      );
    }
  }

  Future<void> _choosePhoto() async {
    // Kamera tidak tersedia di web, langsung buka pemilih file.
    if (kIsWeb) {
      await _pickImage(ImageSource.gallery);
      return;
    }
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Pilih dari galeri'),
              onTap: () => Navigator.of(ctx).pop(ImageSource.gallery),
            ),
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Ambil dengan kamera'),
              onTap: () => Navigator.of(ctx).pop(ImageSource.camera),
            ),
          ],
        ),
      ),
    );
    if (source != null) await _pickImage(source);
  }

  // -------------------------------------------------------- Validasi
  List<String> _splitLines(String text) => text
      .split('\n')
      .map((e) => e.trim())
      .where((e) => e.isNotEmpty)
      .toList();

  String? _requiredText(String? v, String label) =>
      (v == null || v.trim().isEmpty) ? '$label wajib diisi' : null;

  String? _positiveNumber(String? v) {
    final n = int.tryParse(v?.trim() ?? '');
    if (n == null || n <= 0) return 'Isi angka';
    return null;
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;

    final cat = categoryByName(_category);
    final recipe = Recipe(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      name: _nameController.text.trim(),
      category: cat.name,
      emoji: cat.emoji,
      color: cat.color,
      imageBytes: _imageBytes,
      origin: _originController.text.trim().isEmpty
          ? null
          : _originController.text.trim(),
      durationMinutes: int.parse(_durationController.text.trim()),
      calories: int.parse(_caloriesController.text.trim()),
      servings: int.parse(_servingsController.text.trim()),
      description: _descriptionController.text.trim(),
      ingredients: _splitLines(_ingredientsController.text),
      steps: _splitLines(_stepsController.text),
    );
    recipeStore.add(recipe);
    Navigator.of(context).pop(true);
  }

  // ---------------------------------------------------------- Tampilan
  InputDecoration _decoration(
    BuildContext context, {
    String? hint,
    String? suffix,
    String? helper,
  }) {
    return InputDecoration(
      hintText: hint,
      suffixText: suffix,
      helperText: helper,
      filled: true,
      fillColor: Theme.of(context).colorScheme.surfaceContainerLow,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
    );
  }

  Widget _numberField(
    TextEditingController controller,
    String hint,
    String suffix,
  ) {
    return TextFormField(
      controller: controller,
      keyboardType: TextInputType.number,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      decoration: _decoration(context, hint: hint, suffix: suffix),
      validator: _positiveNumber,
    );
  }

  Widget _buildPhotoPicker(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    if (_imageBytes != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: SizedBox(
              height: 190,
              width: double.infinity,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.memory(_imageBytes!, fit: BoxFit.cover),
                  Positioned(
                    top: 6,
                    right: 6,
                    child: IconButton.filledTonal(
                      tooltip: 'Hapus foto',
                      onPressed: () => setState(() => _imageBytes = null),
                      icon: const Icon(Icons.close),
                    ),
                  ),
                ],
              ),
            ),
          ),
          TextButton.icon(
            onPressed: _choosePhoto,
            icon: const Icon(Icons.swap_horiz),
            label: const Text('Ganti foto'),
          ),
        ],
      );
    }

    return Material(
      color: scheme.surfaceContainerLow,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: _choosePhoto,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              SizedBox(
                width: 64,
                height: 64,
                child: CustomPaint(
                  painter: _DashedBorderPainter(
                    color: scheme.outline,
                    radius: 16,
                  ),
                  child: Center(
                    child: Icon(Icons.photo_camera_outlined,
                        color: scheme.onSurface),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              const Expanded(
                child: Text(
                  'Pamerkan masakanmu',
                  style: TextStyle(fontWeight: FontWeight.w500),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCategoryPicker(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = (constraints.maxWidth - 12) / 2;
        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            for (final cat in recipeCategories)
              SizedBox(
                width: width,
                child: _CategoryChoice(
                  category: cat,
                  selected: _category == cat.name,
                  onTap: () => setState(() => _category = cat.name),
                ),
              ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        centerTitle: true,
        leading: IconButton(
          tooltip: 'Tutup',
          icon: const Icon(Icons.close),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          'Resep baru',
          style: theme.textTheme.bodyMedium
              ?.copyWith(color: scheme.onSurfaceVariant),
        ),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          children: [
            Text('Ada masakan andalan baru, chef?',
                style: headingStyle(size: 28)),
            const SizedBox(height: 6),
            Text(
              'Tulis resepnya supaya jadi milikmu selamanya.',
              style: theme.textTheme.bodyMedium
                  ?.copyWith(color: scheme.onSurfaceVariant),
            ),
            const SizedBox(height: 24),
            _Labeled(
              label: 'Nama masakan',
              child: TextFormField(
                controller: _nameController,
                textCapitalization: TextCapitalization.words,
                decoration: _decoration(context, hint: 'Contoh: Nasi Liwet'),
                validator: (v) => _requiredText(v, 'Nama masakan'),
              ),
            ),
            _Labeled(
              label: 'Foto · opsional',
              child: _buildPhotoPicker(context),
            ),
            _Labeled(
              label: 'Jenis masakan',
              child: _buildCategoryPicker(context),
            ),
            _Labeled(
              label: 'Asal negara · opsional',
              child: TextFormField(
                controller: _originController,
                textCapitalization: TextCapitalization.words,
                decoration: _decoration(context, hint: 'Contoh: Indonesia'),
              ),
            ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: _Labeled(
                    label: 'Durasi',
                    child: _numberField(_durationController, '30', 'mnt'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _Labeled(
                    label: 'Kalori',
                    child: _numberField(_caloriesController, '250', 'kkal'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _Labeled(
                    label: 'Porsi',
                    child: _numberField(_servingsController, '4', ''),
                  ),
                ),
              ],
            ),
            _Labeled(
              label: 'Deskripsi',
              child: TextFormField(
                controller: _descriptionController,
                minLines: 2,
                maxLines: 4,
                decoration: _decoration(
                  context,
                  hint: 'Ceritakan singkat tentang masakan ini',
                ),
                validator: (v) => _requiredText(v, 'Deskripsi'),
              ),
            ),
            _Labeled(
              label: 'Bahan-bahan',
              child: TextFormField(
                controller: _ingredientsController,
                minLines: 4,
                maxLines: 8,
                keyboardType: TextInputType.multiline,
                decoration: _decoration(
                  context,
                  hint: '2 butir telur\n3 siung bawang putih',
                  helper: 'Satu bahan per baris',
                ),
                validator: (v) => _splitLines(v ?? '').isEmpty
                    ? 'Isi minimal satu bahan'
                    : null,
              ),
            ),
            _Labeled(
              label: 'Langkah memasak',
              child: TextFormField(
                controller: _stepsController,
                minLines: 4,
                maxLines: 10,
                keyboardType: TextInputType.multiline,
                decoration: _decoration(
                  context,
                  hint: 'Haluskan bumbu\nTumis hingga harum',
                  helper: 'Satu langkah per baris',
                ),
                validator: (v) => _splitLines(v ?? '').isEmpty
                    ? 'Isi minimal satu langkah'
                    : null,
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
          child: SizedBox(
            height: 56,
            width: double.infinity,
            child: FilledButton(
              style: FilledButton.styleFrom(
                shape: const StadiumBorder(),
                textStyle: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              onPressed: _save,
              child: const Text('Simpan ke buku resep'),
            ),
          ),
        ),
      ),
    );
  }
}

/// Label kecil di atas kolom isian (gaya referensi).
class _Labeled extends StatelessWidget {
  const _Labeled({required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              fontWeight: FontWeight.w600,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 8),
          child,
        ],
      ),
    );
  }
}

/// Pilihan jenis masakan: kotak dengan titik warna kategori.
class _CategoryChoice extends StatelessWidget {
  const _CategoryChoice({
    required this.category,
    required this.selected,
    required this.onTap,
  });

  final RecipeCategory category;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      decoration: BoxDecoration(
        color: selected
            ? category.color.withValues(alpha: 0.16)
            : scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: selected ? category.color : Colors.transparent,
          width: 1.6,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
            child: Row(
              children: [
                Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: category.color,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    category.name,
                    style: const TextStyle(fontWeight: FontWeight.w600),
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

class _DashedBorderPainter extends CustomPainter {
  _DashedBorderPainter({required this.color, required this.radius});

  final Color color;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;
    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(radius)),
      );
    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        canvas.drawPath(metric.extractPath(distance, distance + 6), paint);
        distance += 10;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedBorderPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.radius != radius;
}
