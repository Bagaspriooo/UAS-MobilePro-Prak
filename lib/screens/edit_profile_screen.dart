import 'package:flutter/material.dart';

import '../data/auth_store.dart';
import '../services/backend.dart';
import '../theme/app_theme.dart';
import '../widgets/app_notification.dart';

/// Ubah nama, username, dan (opsional) password.
class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _usernameController;
  final _currentController = TextEditingController();
  final _newController = TextEditingController();
  final _confirmController = TextEditingController();
  bool _obscure = true;
  bool _loading = false;
  String? _error;

  static final RegExp _usernameRule = RegExp(r'^[a-z0-9_.]{3,20}$');

  @override
  void initState() {
    super.initState();
    final user = authStore.user;
    _nameController = TextEditingController(text: user?.name ?? '');
    _usernameController = TextEditingController(text: user?.username ?? '');
  }

  @override
  void dispose() {
    _nameController.dispose();
    _usernameController.dispose();
    _currentController.dispose();
    _newController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await authStore.updateProfile(
        name: _nameController.text,
        username: _usernameController.text,
        currentPassword: _currentController.text,
        newPassword: _newController.text,
      );
      if (!mounted) return;
      showAppNotification(
        context,
        title: 'Profil diperbarui',
        message: 'Perubahanmu sudah tersimpan.',
        icon: Icons.check_circle_outline,
        color: Colors.green,
      );
      Navigator.of(context).pop(true);
    } on BackendException catch (e) {
      if (mounted) setState(() => _error = 'Gagal menyimpan: ${e.message}');
    } catch (_) {
      if (mounted) setState(() => _error = 'Gagal menyimpan. Coba lagi.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  InputDecoration _decoration(String label, IconData icon, {String? helper}) {
    return InputDecoration(
      labelText: label,
      helperText: helper,
      prefixIcon: Icon(icon),
      filled: true,
      fillColor: Theme.of(context).colorScheme.surfaceContainerLow,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Edit profil',
          style: theme.textTheme.titleMedium
              ?.copyWith(fontWeight: FontWeight.bold),
        ),
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: CircleAvatar(
                      radius: 40,
                      backgroundColor: scheme.primary,
                      child: Text(
                        (authStore.user?.initial ?? '?'),
                        style:
                            headingStyle(size: 36, color: scheme.onPrimary),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  TextFormField(
                    controller: _nameController,
                    textCapitalization: TextCapitalization.words,
                    decoration: _decoration('Nama', Icons.badge_outlined),
                    validator: (v) => (v == null || v.trim().length < 2)
                        ? 'Nama minimal 2 huruf'
                        : null,
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _usernameController,
                    decoration: _decoration(
                      'Username',
                      Icons.alternate_email,
                      helper: '3-20 karakter: huruf, angka, titik, atau _',
                    ),
                    validator: (v) {
                      final t = (v ?? '').trim().toLowerCase();
                      if (t.isEmpty) return 'Username wajib diisi';
                      if (!_usernameRule.hasMatch(t)) {
                        return 'Username tidak valid';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'Ganti password (opsional)',
                    style: theme.textTheme.titleSmall
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Kosongkan bila tidak ingin mengganti password.',
                    style: theme.textTheme.bodySmall
                        ?.copyWith(color: scheme.onSurfaceVariant),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _currentController,
                    obscureText: _obscure,
                    decoration:
                        _decoration('Password lama', Icons.lock_outline),
                    validator: (v) {
                      if (_newController.text.isNotEmpty &&
                          (v == null || v.isEmpty)) {
                        return 'Isi password lama';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _newController,
                    obscureText: _obscure,
                    decoration: _decoration('Password baru', Icons.lock_reset)
                        .copyWith(
                      suffixIcon: IconButton(
                        icon: Icon(_obscure
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined),
                        onPressed: () => setState(() => _obscure = !_obscure),
                      ),
                    ),
                    validator: (v) {
                      if (v == null || v.isEmpty) return null;
                      return v.length < 6 ? 'Minimal 6 karakter' : null;
                    },
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _confirmController,
                    obscureText: _obscure,
                    decoration:
                        _decoration('Ulangi password baru', Icons.lock_reset),
                    validator: (v) => v != _newController.text
                        ? 'Password tidak sama'
                        : null,
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 14),
                    Text(_error!, style: TextStyle(color: scheme.error)),
                  ],
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    height: 54,
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        shape: const StadiumBorder(),
                        textStyle: const TextStyle(
                            fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                      onPressed: _loading ? null : _save,
                      child: _loading
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(strokeWidth: 2.5),
                            )
                          : const Text('Simpan perubahan'),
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
