import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';

import 'intentos_acceso.dart' show urlWorkerEventaFlex;

/// Error con un mensaje en español listo para mostrar.
class ErrorSoporteRemoto implements Exception {
  const ErrorSoporteRemoto(this.mensaje);
  final String mensaje;
  @override
  String toString() => mensaje;
}

/// Código de recuperación de un solo uso (v2.27).
class CodigoRecuperacion {
  const CodigoRecuperacion(this.codigo, this.venceEn);
  final String codigo;
  final DateTime venceEn;
}

/// Soporte técnico remoto (DERCAS v2.27) mediante el Worker: el panel nunca
/// cambia contraseñas ni correos por su cuenta, ni lee subcolecciones.
abstract class SoporteRemoto {
  Future<CodigoRecuperacion> generarCodigo(String negocioId);
  Future<void> cambiarCorreo(String negocioId, String correo);
  Future<void> desbloquearNegocio(String negocioId);
  Future<void> desbloquearAlerta(String alertaId);
  Future<void> resincronizar(String negocioId);
}

class SoporteRemotoWorker implements SoporteRemoto {
  SoporteRemotoWorker({required this.urlBase, required this.token, http.Client? cliente})
      : _cliente = cliente ?? http.Client();

  final String urlBase;

  /// ID token de la sesión del superadmin.
  final Future<String?> Function() token;
  final http.Client _cliente;

  static const sinWorker = 'El soporte remoto no está configurado en esta versión del panel '
      '(falta la dirección del servicio).';

  Future<Map<String, dynamic>> _enviar(Map<String, String> cuerpo) async {
    final uri = Uri.tryParse(urlBase);
    if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) throw const ErrorSoporteRemoto(sinWorker);
    final t = await token();
    if (t == null) throw const ErrorSoporteRemoto('Tu sesión terminó. Vuelve a iniciar sesión.');
    final http.Response r;
    try {
      r = await _cliente
          .post(
            Uri.parse('${urlBase.replaceAll(RegExp(r'/+$'), '')}/admin/soporte'),
            headers: {'Content-Type': 'application/json', 'Authorization': 'Bearer $t'},
            body: jsonEncode(cuerpo),
          )
          .timeout(const Duration(seconds: 20));
    } catch (_) {
      throw const ErrorSoporteRemoto('Sin conexión con el servicio de soporte. Revisa tu internet e inténtalo de nuevo.');
    }
    Map<String, dynamic> datos = {};
    try {
      final d = jsonDecode(r.body);
      if (d is Map<String, dynamic>) datos = d;
    } catch (_) {}
    if (r.statusCode == 200) return datos;
    throw ErrorSoporteRemoto(mensajeDeError(r.statusCode, datos['error'] as String?));
  }

  /// Traduce la respuesta del Worker a un mensaje claro.
  static String mensajeDeError(int estado, String? error) => switch ((estado, error)) {
        (409, 'correo_en_uso') => 'Ese correo ya pertenece a otra cuenta de EventaFlex.',
        (409, 'mismo_correo') => 'Ese ya es el correo de acceso del negocio.',
        (409, 'alerta_atendida') => 'Esta alerta ya fue atendida.',
        (409, _) => 'No se puede hacer en esta cuenta (tiene un borrado en curso o es de administración).',
        (404, _) => 'No encontramos ese negocio o alerta.',
        (401, _) || (403, _) => 'Tu sesión no tiene permiso de superadministrador. Vuelve a iniciar sesión.',
        (400, _) => 'Revisa los datos e inténtalo de nuevo.',
        _ => 'El servicio de soporte no respondió. Inténtalo de nuevo en unos minutos.',
      };

  @override
  Future<CodigoRecuperacion> generarCodigo(String negocioId) async {
    final d = await _enviar({'accion': 'recuperacion', 'negocioId': negocioId});
    final codigo = d['codigo'], vence = DateTime.tryParse(d['venceEn'] as String? ?? '');
    if (codigo is! String || vence == null) throw ErrorSoporteRemoto(mensajeDeError(503, null));
    return CodigoRecuperacion(codigo, vence.toLocal());
  }

  @override
  Future<void> cambiarCorreo(String negocioId, String correo) =>
      _enviar({'accion': 'correo', 'negocioId': negocioId, 'correo': correo.trim()});

  @override
  Future<void> desbloquearNegocio(String negocioId) => _enviar({'accion': 'desbloquear', 'negocioId': negocioId});

  @override
  Future<void> desbloquearAlerta(String alertaId) => _enviar({'accion': 'desbloquear', 'alertaId': alertaId});

  @override
  Future<void> resincronizar(String negocioId) => _enviar({'accion': 'resincronizar', 'negocioId': negocioId});
}

final proveedorSoporteRemoto = Provider<SoporteRemoto>((ref) => SoporteRemotoWorker(
      urlBase: urlWorkerEventaFlex,
      token: () async => FirebaseAuth.instance.currentUser?.getIdToken(),
    ));

/// Abre un enlace (WhatsApp) en otra pestaña. Reemplazable en pruebas.
final proveedorAbrirEnlace = Provider<Future<bool> Function(Uri)>(
  (ref) => (uri) => launchUrl(uri, mode: LaunchMode.externalApplication, webOnlyWindowName: '_blank'),
);
