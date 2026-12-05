// Compatibilidad: material_ui no es una dependencia aprobada (AGENTS 6.2).
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

/// Paleta de EventaFlex (DERCAS 19.2 y 19.3). Definida una sola vez: no se
/// escriben códigos de color sueltos en las pantallas.
class ColoresAdmin {
  ColoresAdmin._();

  static const Color azulNoche = Color(0xFF23205E); // Primario
  static const Color lila = Color(0xFFB79CED); // Secundario
  static const Color menta = Color(0xFF8FD6B4); // Terciario / éxito
  static const Color fondo = Color(0xFFF4F4F6); // Blanco humo
  static const Color blanco = Color(0xFFFFFFFF); // Superficie
  static const Color ambar = Color(0xFFF5C84C); // Estado intermedio
  static const Color coral = Color(0xFFE4606D); // Suspendido, errores

  // Texto sobre Lila, Menta, Ámbar y Coral: siempre Azul noche.
  // Texto blanco: solo sobre Azul noche.
}
