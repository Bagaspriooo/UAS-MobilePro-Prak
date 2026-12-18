import 'package:flutter/material.dart';

/// Mode tema aplikasi (terang / gelap). Diubah lewat tombol di Beranda.
final ValueNotifier<ThemeMode> themeModeNotifier =
    ValueNotifier<ThemeMode>(ThemeMode.light);
