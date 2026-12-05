import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Se lanza cuando la cuenta existe pero no tiene el claim `admin: true`.
class AccesoRestringido implements Exception {
  const AccesoRestringido();
}

/// Sesión del superadministrador (DERCAS 7.1, F9.1). No hay registro público.
abstract class AutenticacionRepositorio {
  /// uid de la sesión actual o null.
  Stream<String?> get sesion;

  /// Lee el token renovado: el claim se asigna desde el script B5.
  Future<bool> esAdmin();

  /// Inicia sesión y exige `admin: true`; si falta, cierra la sesión y lanza
  /// [AccesoRestringido] sin haber leído ningún dato.
  Future<void> iniciarSesion(String correo, String contrasena);

  Future<void> recuperarContrasena(String correo);

  Future<void> cerrarSesion();
}

class AutenticacionFirebase implements AutenticacionRepositorio {
  AutenticacionFirebase(this._auth);

  final FirebaseAuth _auth;

  @override
  Stream<String?> get sesion => _auth.authStateChanges().map((u) => u?.uid);

  @override
  Future<bool> esAdmin() async {
    final usuario = _auth.currentUser;
    if (usuario == null) return false;
    final token = await usuario.getIdTokenResult(true);
    return token.claims?['admin'] == true;
  }

  @override
  Future<void> iniciarSesion(String correo, String contrasena) async {
    await _auth.signInWithEmailAndPassword(
      email: correo.trim(),
      password: contrasena,
    );
    if (!await esAdmin()) {
      await _auth.signOut();
      throw const AccesoRestringido();
    }
  }

  @override
  Future<void> recuperarContrasena(String correo) =>
      _auth.sendPasswordResetEmail(email: correo.trim());

  @override
  Future<void> cerrarSesion() => _auth.signOut();
}

final proveedorAutenticacion = Provider<AutenticacionRepositorio>(
  (ref) => AutenticacionFirebase(FirebaseAuth.instance),
);
