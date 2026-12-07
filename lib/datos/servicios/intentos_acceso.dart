import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../../logica/intentos_acceso.dart';
/// URL del Worker (HTTPS), definida al compilar con
/// `--dart-define=EVENTAFLEX_WORKER_URL=https://...`. Sin ella el bloqueo
/// local funciona igual, pero no se envía la alerta.
const urlWorkerEventaFlex = String.fromEnvironment('EVENTAFLEX_WORKER_URL');

/// Aviso al Worker cuando se activa el bloqueo (DERCAS v2.21). Ligero y sin
/// datos de sesión: solo el correo escrito y el tipo de acceso.
abstract class AlertaIntentos {
  Future<void> enviar(String correo);
}

class AlertaIntentosWorker implements AlertaIntentos {
  AlertaIntentosWorker({required this.urlBase, http.Client? cliente}) : _cliente = cliente ?? http.Client();

  final String urlBase;
  final http.Client _cliente;

  bool get disponible {
    final uri = Uri.tryParse(urlBase);
    return uri != null && uri.scheme == 'https' && uri.host.isNotEmpty && !uri.hasQuery;
  }

  @override
  Future<void> enviar(String correo) async {
    if (!disponible) return;
    try {
      await _cliente
          .post(
            Uri.parse('${urlBase.replaceAll(RegExp(r'/+$'), '')}/seguridad/alerta-intentos'),
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode({'correo': correo.trim(), 'tipoAcceso': 'panel_admin'}),
          )
          .timeout(const Duration(seconds: 10));
    } catch (_) {
      // El aviso es de mejor esfuerzo: el bloqueo local funciona igual.
    }
  }
}

final proveedorAlertaIntentos = Provider<AlertaIntentos>((ref) => AlertaIntentosWorker(urlBase: urlWorkerEventaFlex));

/// Reloj (reemplazable en pruebas).
final proveedorRelojAcceso = Provider<DateTime Function()>((ref) => () => DateTime.now().toUtc());

/// Contador de intentos guardado en el navegador (no es dato del negocio):
/// recargar el panel no reinicia el bloqueo.
class ControladorIntentos extends Notifier<EstadoIntentos> {
  static const _claveFallidos = 'acceso.fallidos';
  static const _claveBloqueo = 'acceso.bloqueoHasta';
  bool _tocado = false;

  @override
  EstadoIntentos build() {
    _cargar();
    return const EstadoIntentos();
  }

  DateTime get _ahora => ref.read(proveedorRelojAcceso)();

  Future<void> _cargar() async {
    try {
      final p = await SharedPreferences.getInstance();
      final hasta = p.getInt(_claveBloqueo);
      if (_tocado) return;
      state = EstadoIntentos(
        fallidos: p.getInt(_claveFallidos) ?? 0,
        bloqueoHasta: hasta == null ? null : DateTime.fromMillisecondsSinceEpoch(hasta, isUtc: true),
      );
    } catch (_) {
      // Sin almacenamiento: el contador vive solo en esta sesión.
    }
  }

  /// Aplica el estado al instante; guardarlo en el teléfono no frena la
  /// pantalla (se hace en segundo plano).
  Future<void> _guardar(EstadoIntentos e) async {
    _tocado = true;
    state = e;
    unawaited(_persistir(e));
  }

  Future<void> _persistir(EstadoIntentos e) async {
    try {
      final p = await SharedPreferences.getInstance();
      await p.setInt(_claveFallidos, e.fallidos);
      if (e.bloqueoHasta == null) {
        await p.remove(_claveBloqueo);
      } else {
        await p.setInt(_claveBloqueo, e.bloqueoHasta!.millisecondsSinceEpoch);
      }
    } catch (_) {}
  }

  bool get bloqueado => ControlIntentos.bloqueado(state, _ahora);
  Duration get restante => ControlIntentos.restante(state, _ahora);

  /// Fallo de inicio de sesión con [correo]. Si activa el bloqueo, avisa al
  /// Worker para que el superadministrador lo vea en su bandeja.
  Future<void> registrarFallo(String correo, {bool forzar = false}) async {
    final (nuevo, activado) = ControlIntentos.fallo(state, _ahora, forzar: forzar);
    await _guardar(nuevo);
    if (activado) unawaited(ref.read(proveedorAlertaIntentos).enviar(correo));
  }

  /// Ingreso correcto: el contador vuelve a cero.
  Future<void> reiniciar() => _guardar(const EstadoIntentos());
}

final proveedorIntentos = NotifierProvider<ControladorIntentos, EstadoIntentos>(ControladorIntentos.new);
