import 'dart:async';

import 'package:eventaflex_admin/core/tema/tema_admin.dart';
import 'package:eventaflex_admin/datos/modelos/alerta_seguridad.dart';
import 'package:eventaflex_admin/datos/modelos/negocio_resumen.dart';
import 'package:eventaflex_admin/datos/modelos/solicitud_soporte.dart';
import 'package:eventaflex_admin/datos/repositorios/alertas_repositorio.dart';
import 'package:eventaflex_admin/datos/repositorios/autenticacion_repositorio.dart';
import 'package:eventaflex_admin/datos/repositorios/negocios_repositorio.dart';
import 'package:eventaflex_admin/datos/repositorios/soporte_repositorio.dart';
import 'package:eventaflex_admin/datos/servicios/intentos_acceso.dart';
import 'package:eventaflex_admin/datos/servicios/soporte_remoto_servicio.dart';
import 'package:firebase_auth/firebase_auth.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class AutenticacionFalsa implements AutenticacionRepositorio {
  AutenticacionFalsa({this.admin = true, String? uidInicial}) : _uid = uidInicial;

  bool admin;
  String? _uid;
  final _cambios = StreamController<String?>.broadcast();
  int cierres = 0;
  final recuperaciones = <String>[];
  Object? errorAlEntrar;

  @override
  Stream<String?> get sesion async* {
    yield _uid;
    yield* _cambios.stream;
  }

  void _emitir(String? uid) {
    _uid = uid;
    _cambios.add(uid);
  }

  @override
  Future<bool> esAdmin() async => _uid != null && admin;

  @override
  Future<void> iniciarSesion(String correo, String contrasena) async {
    if (errorAlEntrar != null) throw errorAlEntrar!;
    _emitir('uid-$correo');
    if (!admin) {
      await cerrarSesion();
      throw const AccesoRestringido();
    }
  }

  @override
  Future<void> recuperarContrasena(String correo) async => recuperaciones.add(correo);

  @override
  Future<void> cerrarSesion() async {
    cierres++;
    _emitir(null);
  }
}

class NegociosFalso implements NegociosRepositorio {
  NegociosFalso(List<NegocioResumen> iniciales) : _lista = [...iniciales];

  List<NegocioResumen> _lista;
  final _cambios = StreamController<List<NegocioResumen>>.broadcast();
  final cambiosEstado = <(String, String)>[];
  Object? error;

  @override
  Stream<List<NegocioResumen>> observar() async* {
    if (error != null) throw error!;
    yield _lista;
    yield* _cambios.stream;
  }

  @override
  Future<void> cambiarEstado(String uid, String estado) async {
    cambiosEstado.add((uid, estado));
    _lista = [for (final n in _lista) n.uid == uid ? n.con(estado: estado) : n];
    _cambios.add(_lista);
  }

  final cambiosAccesoWeb = <(String, bool)>[];

  /// Si no es null, cambiarAccesoWeb falla con este error (p. ej. reglas viejas).
  Object? errorAccesoWeb;

  @override
  Future<void> cambiarAccesoWeb(String uid, bool acceso) async {
    if (errorAccesoWeb != null) throw errorAccesoWeb!;
    cambiosAccesoWeb.add((uid, acceso));
    _lista = [
      for (final n in _lista)
        n.uid == uid
            ? n.con(accesoWeb: acceso, accesoWebActualizadoEn: DateTime.utc(2026, 12, 20, 15), accesoWebActualizadoPor: 'admin1')
            : n,
    ];
    _cambios.add(_lista);
  }
}

class SoporteFalso implements SoporteRepositorio {
  SoporteFalso(List<SolicitudSoporte> iniciales) : _lista = [...iniciales];

  List<SolicitudSoporte> _lista;
  final _cambios = StreamController<List<SolicitudSoporte>>.broadcast();
  final respuestas = <(String, String)>[];
  final cerradas = <String>[];

  @override
  Stream<List<SolicitudSoporte>> observar() async* {
    yield _lista;
    yield* _cambios.stream;
  }

  SolicitudSoporte _con(SolicitudSoporte s, String estado, {String? respuesta}) => SolicitudSoporte(
        id: s.id, negocioId: s.negocioId, nombreNegocio: s.nombreNegocio, mensaje: s.mensaje,
        estado: estado, respuesta: respuesta ?? s.respuesta,
        respondidoEn: respuesta != null ? DateTime.utc(2026, 12, 4, 15) : s.respondidoEn,
        creadoEn: s.creadoEn, correoContacto: s.correoContacto, telefonoContacto: s.telefonoContacto,
        categoria: s.categoria, prioridad: s.prioridad, origen: s.origen,
      );

  void _actualizar(String id, SolicitudSoporte Function(SolicitudSoporte) f) {
    _lista = [for (final s in _lista) s.id == id ? f(s) : s];
    _cambios.add(_lista);
  }

  @override
  Future<void> responder(String id, String respuesta) async {
    respuestas.add((id, respuesta));
    _actualizar(id, (s) => _con(s, 'respondido', respuesta: respuesta));
  }

  @override
  Future<void> cerrar(String id) async {
    cerradas.add(id);
    _actualizar(id, (s) => _con(s, 'cerrado'));
  }
}

class AlertasFalso implements AlertasRepositorio {
  AlertasFalso(List<AlertaSeguridad> iniciales) : _lista = [...iniciales];

  List<AlertaSeguridad> _lista;
  final _cambios = StreamController<List<AlertaSeguridad>>.broadcast();
  final atendidas = <String>[];

  @override
  Stream<List<AlertaSeguridad>> observar() async* {
    yield _lista;
    yield* _cambios.stream;
  }

  @override
  Future<void> atender(String id) async {
    atendidas.add(id);
    _lista = [
      for (final a in _lista)
        a.id == id
            ? AlertaSeguridad(
                id: a.id, correo: '', tipoAcceso: a.tipoAcceso, estado: 'atendida', reportes: a.reportes,
                creadaEn: a.creadaEn, atendidaEn: DateTime.utc(2026, 12, 6, 16),
              )
            : a,
    ];
    _cambios.add(_lista);
  }
}

/// Soporte remoto falso (v2.27): registra cada llamada; [error] simula un fallo del Worker.
class SoporteRemotoFalso implements SoporteRemoto {
  final llamadas = <String>[];
  ErrorSoporteRemoto? error;

  Future<void> _registrar(String llamada) async {
    llamadas.add(llamada);
    if (error != null) throw error!;
  }

  @override
  Future<CodigoRecuperacion> generarCodigo(String negocioId) async {
    await _registrar('codigo:$negocioId');
    return CodigoRecuperacion('K7PM-3QXD', DateTime(2026, 12, 11, 15, 30));
  }

  @override
  Future<void> cambiarCorreo(String negocioId, String correo) => _registrar('correo:$negocioId:$correo');

  @override
  Future<void> desbloquearNegocio(String negocioId) => _registrar('desbloquear:$negocioId');

  @override
  Future<void> desbloquearAlerta(String alertaId) => _registrar('alerta:$alertaId');

  @override
  Future<void> resincronizar(String negocioId) => _registrar('resincronizar:$negocioId');
}

class AlertaIntentosFalsa implements AlertaIntentos {
  final enviadas = <String>[];
  @override
  Future<void> enviar(String correo) async => enviadas.add(correo);
}

AlertaSeguridad alerta(String id, {String estado = 'pendiente', String tipo = 'app_dueno_negocio', int reportes = 1}) =>
    AlertaSeguridad(
      id: id,
      correo: estado == 'pendiente' ? '$id@intento.ec' : '',
      tipoAcceso: tipo,
      estado: estado,
      reportes: reportes,
      creadaEn: DateTime.utc(2026, 12, 6, 15),
    );

NegocioResumen negocio(
  String uid, {
  String nombre = 'Negocio',
  String estado = 'activo',
  String rubro = '',
  DateTime? acceso,
  bool accesoWeb = false,
  DateTime? accesoWebEn,
  String accesoWebPor = '',
}) =>
    NegocioResumen(
      uid: uid,
      nombre: nombre,
      correo: '$uid@negocio.ec',
      telefono: '0999999999',
      estado: estado,
      rubro: rubro,
      ultimoAcceso: acceso,
      creadoEn: DateTime.utc(2026, 1, 15, 17),
      accesoWeb: accesoWeb,
      accesoWebActualizadoEn: accesoWebEn,
      accesoWebActualizadoPor: accesoWebPor,
    );

SolicitudSoporte solicitud(String id,
        {String estado = 'abierto', DateTime? creada, String respuesta = '', String prioridad = 'media',
        String origen = 'app_autenticada', String correo = '', String telefono = '',
        String categoria = 'consulta', String subtipo = ''}) =>
    SolicitudSoporte(
      id: id,
      negocioId: 'n-$id',
      nombreNegocio: 'Negocio $id',
      mensaje: 'Mensaje $id',
      estado: estado,
      respuesta: respuesta,
      creadoEn: creada ?? DateTime.utc(2026, 12, 1),
      prioridad: prioridad,
      origen: origen,
      correoContacto: correo,
      telefonoContacto: telefono,
      categoria: categoria,
      subtipo: subtipo,
    );

final errorPermisos = FirebaseException(plugin: 'cloud_firestore', code: 'permission-denied');
final errorCredenciales = FirebaseAuthException(code: 'invalid-credential');

/// Monta [hijo] con el tema del panel y repositorios falsos.
Future<void> montar(
  WidgetTester tester,
  Widget hijo, {
  AutenticacionFalsa? auth,
  NegociosFalso? negocios,
  SoporteFalso? soporte,
  AlertasFalso? alertas,
  AlertaIntentosFalsa? alertaIntentos,
  SoporteRemotoFalso? soporteRemoto,
  List<Uri>? enlaces,
  DateTime Function()? reloj,
  Size tamano = const Size(1400, 1000),
}) async {
  tester.view.physicalSize = tamano;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(ProviderScope(
    retry: (_, _) => null,
    overrides: [
      proveedorAutenticacion.overrideWithValue(auth ?? AutenticacionFalsa()),
      proveedorNegocios.overrideWithValue(negocios ?? NegociosFalso(const [])),
      proveedorUidAdmin.overrideWithValue(() => 'admin1'),
      proveedorSoporte.overrideWithValue(soporte ?? SoporteFalso(const [])),
      proveedorAlertas.overrideWithValue(alertas ?? AlertasFalso(const [])),
      proveedorAlertaIntentos.overrideWithValue(alertaIntentos ?? AlertaIntentosFalsa()),
      proveedorSoporteRemoto.overrideWithValue(soporteRemoto ?? SoporteRemotoFalso()),
      proveedorAbrirEnlace.overrideWithValue((uri) async {
        enlaces?.add(uri);
        return true;
      }),
      if (reloj != null) proveedorRelojAcceso.overrideWithValue(reloj),
    ],
    child: MaterialApp(theme: TemaAdmin.claro, home: hijo is Scaffold ? hijo : Scaffold(body: hijo)),
  ));
  await tester.pumpAndSettle();
}

extension SolicitudConNegocio on SolicitudSoporte {
  /// Copia enlazada a un negocio registrado (v2.27).
  SolicitudSoporte copiarNegocio(String negocioId) => SolicitudSoporte(
        id: id, negocioId: negocioId, nombreNegocio: nombreNegocio, mensaje: mensaje, estado: estado,
        respuesta: respuesta, creadoEn: creadoEn, prioridad: prioridad, origen: origen, categoria: categoria,
        correoContacto: correoContacto, telefonoContacto: telefonoContacto, subtipo: subtipo,
      );
}
