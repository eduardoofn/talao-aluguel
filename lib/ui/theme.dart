import 'package:flutter/material.dart';

class Cores {
  static const graphite = Color(0xFF2A2E33);
  static const graphite2 = Color(0xFF343A40);
  static const campo = Color(0xFF22262B);
  static const linha = Color(0xFF454B52);
  static const stamp = Color(0xFF9E2B25);
  static const texto = Color(0xFFE8E6E0);
  static const muted = Color(0xFF9BA1A6);
  static const ok = Color(0xFF3F6B4A);
  static const alerta = Color(0xFFE8B04A);
  static const perigo = Color(0xFFE88A84);
}

const rotuloStyle = TextStyle(
  fontFamily: 'ArchivoNarrow',
  fontWeight: FontWeight.w600,
  fontSize: 12,
  letterSpacing: 1.6,
  color: Cores.muted,
);

ThemeData temaTalao() {
  final base = ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    fontFamily: 'Archivo',
    colorScheme: ColorScheme.fromSeed(
      seedColor: Cores.stamp,
      brightness: Brightness.dark,
      primary: Cores.stamp,
      onPrimary: Colors.white,
      surface: Cores.graphite,
    ),
    scaffoldBackgroundColor: Cores.graphite,
  );
  final borda = OutlineInputBorder(
    borderRadius: BorderRadius.circular(8),
    borderSide: const BorderSide(color: Cores.linha),
  );
  return base.copyWith(
    appBarTheme: const AppBarTheme(
      backgroundColor: Cores.graphite,
      foregroundColor: Colors.white,
      elevation: 0,
      titleTextStyle: TextStyle(
        fontFamily: 'ArchivoNarrow',
        fontWeight: FontWeight.w700,
        fontSize: 20,
        letterSpacing: 3,
        color: Colors.white,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Cores.campo,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      border: borda,
      enabledBorder: borda,
      focusedBorder: borda.copyWith(borderSide: const BorderSide(color: Cores.stamp, width: 2)),
      labelStyle: const TextStyle(color: Cores.muted),
    ),
    cardTheme: const CardThemeData(
      color: Cores.graphite2,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(10)),
        side: BorderSide(color: Cores.linha),
      ),
    ),
    dialogTheme: const DialogThemeData(backgroundColor: Cores.graphite2),
    // botões de texto e contornados com texto branco (ex.: Cancelar, Enviar PDF, Imprimir)
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(foregroundColor: Colors.white),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: Colors.white,
        side: const BorderSide(color: Cores.linha),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      ),
    ),
    snackBarTheme: const SnackBarThemeData(
      backgroundColor: Cores.ok,
      contentTextStyle: TextStyle(color: Colors.white),
      behavior: SnackBarBehavior.floating,
    ),
  );
}
