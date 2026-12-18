import 'package:flutter/material.dart';

import '../data/auth_store.dart';
import '../services/backend.dart';
import '../theme/app_theme.dart';
import '../widgets/app_notification.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key, this.asRoute = false});

  /// Dibuka dari dalam aplikasi (bukan dari layar login awal).
  final bool asRoute;

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();
  bool _obscure = true;
  bool _loading = false;
  String? _error;

  static final RegExp _usernameRule = RegExp(r'^[a-z0-9_.]{3,20}$');

  @override
  void dispose() {
    _nameController.dispose();
    _usernameController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await authStore.register(
        _nameController.text,
        _usernameController.text,
        _passwordController.text,
      );
      if (!mounted) return;
      if (widget.asRoute) {
        authStore.consumeWelcome();
        showAppNotification(
          context,
          title: 'Akun berhasil dibuat',
          message: 'Selamat datang, ${authStore.user?.name ?? ''}!',
          icon: Icons.verified_user_outlined,
          color: Colors.green,
        );
      }
      // Bila dari layar awal, dialog sambutan tampil di Beranda.
      Navigator.of(context).pop(true);
    } on BackendException catch (e) {
      if (mounted) setState(() => _error = 'Gagal mendaftar: ${e.message}');
    } catch (_) {
      if (mounted) setState(() => _error = 'Gagal mendaftar. Coba lagi.');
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
      appBar: AppBar(),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Buat akun baru', style: headingStyle(size: 30)),
                  const SizedBox(height: 8),
                  Text(
                    'Daftar supaya favorit dan ulasanmu tersimpan.',
                    style: theme.textTheme.bodyMedium
                        ?.copyWith(color: scheme.onSurfaceVariant),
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
                    autofillHints: const [AutofillHints.newUsername],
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
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _passwordController,
                    obscureText: _obscure,
                    decoration: _decoration('Password', Icons.lock_outline)
                        .copyWith(
                      suffixIcon: IconButton(
                        icon: Icon(_obscure
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined),
                        onPressed: () => setState(() => _obscure = !_obscure),
                      ),
                    ),
                    validator: (v) => (v == null || v.length < 6)
                        ? 'Password minimal 6 karakter'
                        : null,
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _confirmController,
                    obscureText: _obscure,
                    decoration:
                        _decoration('Ulangi password', Icons.lock_outline),
                    validator: (v) => v != _passwordController.text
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
                      onPressed: _loading ? null : _submit,
                      child: _loading
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(strokeWidth: 2.5),
                            )
                          : const Text('Daftar'),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
