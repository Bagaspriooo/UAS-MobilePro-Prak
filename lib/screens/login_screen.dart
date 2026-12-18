import 'package:flutter/material.dart';

import '../data/auth_store.dart';
import '../services/backend.dart';
import '../theme/app_theme.dart';
import '../widgets/app_notification.dart';
import 'register_screen.dart';

/// Layar masuk. [asRoute] = dibuka dari dalam aplikasi (mis. dari halaman
/// ulasan), bukan sebagai layar awal; menutup dirinya sendiri setelah berhasil.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, this.asRoute = false});

  final bool asRoute;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscure = true;
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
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
      await authStore.login(_usernameController.text, _passwordController.text);
      if (!mounted) return;
      if (widget.asRoute) {
        authStore.consumeWelcome();
        showAppNotification(
          context,
          title: 'Berhasil masuk',
          message: 'Halo, ${authStore.user?.name ?? ''}!',
          icon: Icons.verified_user_outlined,
          color: Colors.green,
        );
        Navigator.of(context).pop(true);
      }
      // Bila bukan route, AuthGate otomatis berpindah ke Beranda.
    } on BackendException catch (e) {
      if (mounted) setState(() => _error = 'Gagal masuk: ${e.message}');
    } catch (_) {
      if (mounted) setState(() => _error = 'Gagal masuk. Coba lagi.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _openRegister() async {
    final ok = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => RegisterScreen(asRoute: widget.asRoute),
      ),
    );
    if (ok == true && mounted && widget.asRoute) {
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Scaffold(
      appBar: widget.asRoute
          ? AppBar(
              leading: IconButton(
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.of(context).pop(false),
              ),
            )
          : null,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: scheme.primary,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Icon(Icons.ramen_dining,
                        color: scheme.onPrimary, size: 32),
                  ),
                  const SizedBox(height: 24),
                  Text('Selamat datang kembali, chef!',
                      style: headingStyle(size: 30)),
                  const SizedBox(height: 8),
                  Text(
                    'Masuk untuk menyimpan favorit dan memberi ulasan.',
                    style: theme.textTheme.bodyMedium
                        ?.copyWith(color: scheme.onSurfaceVariant),
                  ),
                  const SizedBox(height: 24),
                  if (!Backend.isConfigured) ...[
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: scheme.tertiaryContainer,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(Icons.info_outline,
                              color: scheme.onTertiaryContainer),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Backend (MockAPI) belum dikonfigurasi, jadi '
                              'login belum bisa dipakai. Isi alamatnya di '
                              'lib/services/backend.dart, atau lanjut sebagai tamu.',
                              style: TextStyle(
                                color: scheme.onTertiaryContainer,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                  TextFormField(
                    controller: _usernameController,
                    autofillHints: const [AutofillHints.username],
                    textInputAction: TextInputAction.next,
                    decoration: _decoration(
                        context, 'Username', Icons.person_outline),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Username wajib diisi'
                        : null,
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _passwordController,
                    obscureText: _obscure,
                    onFieldSubmitted: (_) => _submit(),
                    decoration:
                        _decoration(context, 'Password', Icons.lock_outline)
                            .copyWith(
                      suffixIcon: IconButton(
                        icon: Icon(_obscure
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined),
                        onPressed: () => setState(() => _obscure = !_obscure),
                      ),
                    ),
                    validator: (v) =>
                        (v == null || v.isEmpty) ? 'Password wajib diisi' : null,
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
                          : const Text('Masuk'),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Center(
                    child: TextButton(
                      onPressed: _loading ? null : _openRegister,
                      child: const Text('Belum punya akun? Daftar'),
                    ),
                  ),
                  if (!widget.asRoute) ...[
                    const Divider(height: 28),
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                            shape: const StadiumBorder()),
                        onPressed: _loading ? null : authStore.continueAsGuest,
                        child: const Text('Lanjut sebagai tamu'),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

InputDecoration _decoration(BuildContext context, String label, IconData icon) {
  return InputDecoration(
    labelText: label,
    prefixIcon: Icon(icon),
    filled: true,
    fillColor: Theme.of(context).colorScheme.surfaceContainerLow,
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide.none,
    ),
  );
}
