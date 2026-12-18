import 'package:flutter/material.dart';

import '../data/auth_store.dart';
import '../data/history_store.dart';
import 'home_screen.dart';
import 'login_screen.dart';

/// Menentukan layar awal: login (belum masuk) atau Beranda (sudah masuk / tamu).
/// Juga memuat riwayat menu milik akun yang sedang aktif.
class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  @override
  void initState() {
    super.initState();
    authStore.addListener(_syncHistory);
    authStore.restore();
  }

  @override
  void dispose() {
    authStore.removeListener(_syncHistory);
    super.dispose();
  }

  void _syncHistory() {
    if (!authStore.ready) return;
    final owner = authStore.user?.id ?? 'guest';
    if (historyStore.owner != owner) historyStore.load(owner);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: authStore,
      builder: (context, _) {
        if (!authStore.ready) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        return authStore.needsAuth ? const LoginScreen() : const HomeScreen();
      },
    );
  }
}
