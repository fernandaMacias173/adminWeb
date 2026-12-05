// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'colores.dart';

/// Tema del panel: misma marca que la app móvil, pensado para escritorio.
class TemaAdmin {
  TemaAdmin._();

  static ThemeData get claro {
    const esquema = ColorScheme(
      brightness: Brightness.light,
      primary: ColoresAdmin.azulNoche,
      onPrimary: ColoresAdmin.blanco,
      primaryContainer: ColoresAdmin.lila,
      onPrimaryContainer: ColoresAdmin.azulNoche,
      secondary: ColoresAdmin.lila,
      onSecondary: ColoresAdmin.azulNoche,
      secondaryContainer: ColoresAdmin.lila,
      onSecondaryContainer: ColoresAdmin.azulNoche,
      tertiary: ColoresAdmin.menta,
      onTertiary: ColoresAdmin.azulNoche,
      error: ColoresAdmin.coral,
      onError: ColoresAdmin.azulNoche,
      surface: ColoresAdmin.blanco,
      onSurface: ColoresAdmin.azulNoche,
      surfaceContainerLowest: ColoresAdmin.blanco,
      surfaceContainerLow: ColoresAdmin.fondo,
      surfaceContainer: ColoresAdmin.fondo,
      surfaceContainerHigh: ColoresAdmin.fondo,
      surfaceContainerHighest: ColoresAdmin.fondo,
      onSurfaceVariant: ColoresAdmin.azulNoche,
      outline: ColoresAdmin.azulNoche,
      outlineVariant: ColoresAdmin.fondo,
      shadow: ColoresAdmin.azulNoche,
      scrim: ColoresAdmin.azulNoche,
      inverseSurface: ColoresAdmin.azulNoche,
      onInverseSurface: ColoresAdmin.blanco,
      inversePrimary: ColoresAdmin.lila,
      surfaceTint: ColoresAdmin.blanco,
    );
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: esquema,
      scaffoldBackgroundColor: ColoresAdmin.fondo,
      fontFamily: 'Montserrat',
    );
    const boton = TextStyle(
      fontFamily: 'Montserrat',
      fontSize: 15,
      fontWeight: FontWeight.w600,
    );
    OutlineInputBorder borde(Color color, [double ancho = 1]) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: color, width: ancho),
        );
    final texto = base.textTheme.apply(
      fontFamily: 'Montserrat',
      bodyColor: ColoresAdmin.azulNoche,
      displayColor: ColoresAdmin.azulNoche,
    );
    return base.copyWith(
      textTheme: texto.copyWith(
        headlineMedium: texto.headlineMedium?.copyWith(fontWeight: FontWeight.w700),
        titleLarge: texto.titleLarge?.copyWith(fontWeight: FontWeight.w700),
        titleMedium: texto.titleMedium?.copyWith(fontWeight: FontWeight.w600),
        bodyMedium: texto.bodyMedium?.copyWith(fontSize: 14, height: 1.45),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(48, 48),
          backgroundColor: ColoresAdmin.azulNoche,
          foregroundColor: ColoresAdmin.blanco,
          textStyle: boton,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(48, 48),
          foregroundColor: ColoresAdmin.azulNoche,
          side: const BorderSide(color: ColoresAdmin.azulNoche),
          textStyle: boton,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(48, 48),
          foregroundColor: ColoresAdmin.azulNoche,
          textStyle: boton,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: ColoresAdmin.blanco,
        border: borde(ColoresAdmin.azulNoche),
        enabledBorder: borde(ColoresAdmin.azulNoche.withValues(alpha: 0.35)),
        focusedBorder: borde(ColoresAdmin.azulNoche, 2),
        errorBorder: borde(ColoresAdmin.coral, 1.5),
        focusedErrorBorder: borde(ColoresAdmin.coral, 2),
        errorStyle: const TextStyle(color: ColoresAdmin.azulNoche, fontSize: 13),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      ),
      chipTheme: base.chipTheme.copyWith(
        selectedColor: ColoresAdmin.lila,
        backgroundColor: ColoresAdmin.blanco,
        labelStyle: const TextStyle(color: ColoresAdmin.azulNoche, fontFamily: 'Montserrat'),
        side: const BorderSide(color: ColoresAdmin.fondo),
        checkmarkColor: ColoresAdmin.azulNoche,
      ),
      dialogTheme: const DialogThemeData(backgroundColor: ColoresAdmin.blanco),
      snackBarTheme: const SnackBarThemeData(
        backgroundColor: ColoresAdmin.azulNoche,
        contentTextStyle: TextStyle(color: ColoresAdmin.blanco, fontFamily: 'Montserrat'),
        behavior: SnackBarBehavior.floating,
      ),
      dividerTheme: const DividerThemeData(color: ColoresAdmin.fondo, thickness: 1),
    );
  }
}
