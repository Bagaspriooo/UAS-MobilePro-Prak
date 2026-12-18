import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/material.dart';

import 'screens/auth_gate.dart';
import 'theme/app_theme.dart';
import 'theme/theme_controller.dart';

void main() {
  runApp(const MyApp());
}

/// Agar daftar horizontal (Resep Populer, chip kategori) bisa di-drag
/// memakai mouse di web.
class _AppScrollBehavior extends MaterialScrollBehavior {
  const _AppScrollBehavior();

  @override
  Set<PointerDeviceKind> get dragDevices => {
        PointerDeviceKind.touch,
        PointerDeviceKind.mouse,
        PointerDeviceKind.trackpad,
        PointerDeviceKind.stylus,
      };
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: themeModeNotifier,
      builder: (context, mode, _) {
        return MaterialApp(
          title: 'Nusantara Rasa',
          debugShowCheckedModeBanner: false,
          scrollBehavior: const _AppScrollBehavior(),
          theme: buildAppTheme(Brightness.light),
          darkTheme: buildAppTheme(Brightness.dark),
          themeMode: mode,
          // Di layar lebar (web) tampilan dibatasi selebar HP agar rapi.
          builder: (context, child) {
            final dark = Theme.of(context).brightness == Brightness.dark;
            return ColoredBox(
              color: dark ? Colors.black : const Color(0xFFEDEDF0),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 560),
                  child: child,
                ),
              ),
            );
          },
          home: const AuthGate(),
        );
      },
    );
  }
}
