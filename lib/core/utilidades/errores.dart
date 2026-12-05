import 'package:firebase_auth/firebase_auth.dart';

/// Mensajes en español para Firebase (DERCAS 7.5).
class ErroresAdmin {
  ErroresAdmin._();

  static const sinPermiso = 'No tienes acceso a esta información.';
  static const sinConexion =
      'Sin conexión a internet. El panel necesita conexión para funcionar.';

  static String mensaje(Object error) {
    if (error is FirebaseAuthException) {
      return switch (error.code) {
        'invalid-email' => 'El correo no tiene un formato válido.',
        'user-disabled' => 'Esta cuenta está deshabilitada.',
        'user-not-found' ||
        'wrong-password' ||
        'invalid-credential' =>
          'Correo o contraseña incorrectos.',
        'too-many-requests' =>
          'Demasiados intentos. Espera un momento e inténtalo de nuevo.',
        'network-request-failed' => sinConexion,
        _ => 'No se pudo iniciar sesión. Inténtalo de nuevo.',
      };
    }
    if (error is FirebaseException) {
      return switch (error.code) {
        'permission-denied' => sinPermiso,
        'unavailable' || 'deadline-exceeded' => sinConexion,
        _ => 'Ocurrió un error con los datos. Inténtalo de nuevo.',
      };
    }
    return 'Ocurrió un error. Inténtalo de nuevo.';
  }
}
