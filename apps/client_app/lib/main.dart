import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'widgets/app_shell.dart';

void main() => runApp(const TransferMdApp());

class TransferMdApp extends StatelessWidget {
  const TransferMdApp({super.key});

  /// Янтарно-золотой seed-цвет домена transfer.md (международные перевозки и логистика).
  static const Color domainSeedColor = Color(0xFFF5B800);

  static ThemeData buildTheme() {
    final scheme = ColorScheme.fromSeed(
      seedColor: domainSeedColor,
      brightness: Brightness.dark,
    );
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
    );
    return base.copyWith(
      textTheme: base.textTheme.apply(
        fontFamily: GoogleFonts.manrope().fontFamily,
      ),
      appBarTheme: AppBarTheme(
        centerTitle: false,
        backgroundColor: scheme.surface,
        foregroundColor: scheme.onSurface,
        elevation: 0,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surfaceContainerHigh,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'transfer.md',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      home: const AppShell(),
    );
  }
}
