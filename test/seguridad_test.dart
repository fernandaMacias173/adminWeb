import 'package:eventaflex_admin/core/textos.dart';
import 'package:eventaflex_admin/core/widgets/marco_panel.dart';
import 'package:eventaflex_admin/datos/servicios/intentos_acceso.dart';
import 'package:eventaflex_admin/funciones/autenticacion/pantallas/pantalla_acceso.dart';
import 'package:eventaflex_admin/logica/intentos_acceso.dart';
import 'package:firebase_auth/firebase_auth.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'falsos.dart';

/// Recuperación que responde `user-not-found` (cuenta inexistente).
class _AuthSinCuenta extends AutenticacionFalsa {
  @override
  Future<void> recuperarContrasena(String correo) async {
    await super.recuperarContrasena(correo);
    throw FirebaseAuthException(code: 'user-not-found');
  }
}

/// v2.21: bloqueo por intentos fallidos, alertas de seguridad y recuperación.
void main() {
  final inicio = DateTime.utc(2026, 12, 6, 15);
  late DateTime ahora;
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    ahora = inicio;
  });

  Future<void> intentar(WidgetTester tester) async {
    await tester.enterText(find.byKey(const Key('acceso-correo')), 'intruso@ejemplo.ec');
    await tester.enterText(find.byKey(const Key('acceso-clave')), 'equivocada');
    await tester.tap(find.byKey(const Key('acceso-entrar')));
    await tester.pumpAndSettle();
  }

  FilledButton entrar(WidgetTester tester) => tester.widget<FilledButton>(find.byKey(const Key('acceso-entrar')));

  test('contador: 5 fallos seguidos bloquean 15 minutos; too-many-requests bloquea de inmediato', () {
    var e = const EstadoIntentos();
    for (var i = 0; i < 4; i++) {
      e = ControlIntentos.fallo(e, inicio).$1;
    }
    final (bloqueo, activado) = ControlIntentos.fallo(e, inicio);
    expect((activado, ControlIntentos.textoRestante(ControlIntentos.restante(bloqueo, inicio))), (true, '15:00'));
    expect(ControlIntentos.fallo(const EstadoIntentos(), inicio, forzar: true).$2, isTrue);
    expect(ControlIntentos.cuentaComoFallo('network-request-failed'), isFalse);
  });

  test('el aviso al Worker lleva tipo panel_admin y no envía nada sin URL HTTPS', () async {
    final pedidos = <http.Request>[];
    final cliente = MockClient((r) async {
      pedidos.add(r);
      return http.Response('', 202);
    });
    await AlertaIntentosWorker(urlBase: 'https://w.ejemplo.test', cliente: cliente).enviar('a@ejemplo.ec');
    await AlertaIntentosWorker(urlBase: '', cliente: cliente).enviar('a@ejemplo.ec');
    expect(pedidos.single.url.path, '/seguridad/alerta-intentos');
    expect(pedidos.single.body, '{"correo":"a@ejemplo.ec","tipoAcceso":"panel_admin"}');
  });

  testWidgets('5 intentos fallidos: bloquea "Entrar" 15 minutos con el tiempo restante y avisa una vez', (tester) async {
    final avisos = AlertaIntentosFalsa();
    final auth = AutenticacionFalsa()..errorAlEntrar = errorCredenciales;
    await montar(tester, const PantallaAcceso(), auth: auth, alertaIntentos: avisos, reloj: () => ahora);
    for (var i = 0; i < 4; i++) {
      await intentar(tester);
    }
    expect(find.textContaining('Te queda 1 intento'), findsOneWidget);
    await intentar(tester);

    expect(find.byKey(const Key('acceso-bloqueado')), findsOneWidget);
    expect(find.text(Textos.accesoBloqueado), findsOneWidget);
    expect(find.textContaining('Podrás intentarlo de nuevo en 15:00.'), findsOneWidget);
    expect(entrar(tester).onPressed, isNull);
    expect(avisos.enviadas, ['intruso@ejemplo.ec']);

    ahora = inicio.add(const Duration(minutes: 14, seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    expect(find.textContaining('Podrás intentarlo de nuevo en 00:59.'), findsOneWidget);

    ahora = inicio.add(ControlIntentos.duracionBloqueo);
    await tester.pump(const Duration(seconds: 1));
    expect(find.byKey(const Key('acceso-bloqueado')), findsNothing);
    expect(entrar(tester).onPressed, isNotNull);
  });

  testWidgets('too-many-requests de Firebase bloquea y avisa de inmediato', (tester) async {
    final avisos = AlertaIntentosFalsa();
    final auth = AutenticacionFalsa()..errorAlEntrar = FirebaseAuthException(code: 'too-many-requests');
    await montar(tester, const PantallaAcceso(), auth: auth, alertaIntentos: avisos, reloj: () => ahora);
    await intentar(tester);
    expect(find.byKey(const Key('acceso-bloqueado')), findsOneWidget);
    expect(avisos.enviadas, hasLength(1));
  });

  testWidgets('recuperación: mismo mensaje neutro exista o no la cuenta', (tester) async {
    final auth = _AuthSinCuenta();
    await montar(tester, const PantallaAcceso(), auth: auth);
    await tester.enterText(find.byKey(const Key('acceso-correo')), 'nadie@ejemplo.ec');
    await tester.tap(find.byKey(const Key('acceso-recuperar')));
    await tester.pump();
    expect(auth.recuperaciones, ['nadie@ejemplo.ec']);
    expect(find.text(Textos.recuperarEnviado), findsOneWidget);
    expect(find.textContaining('incorrectos'), findsNothing);
  });

  testWidgets('aviso y bandeja de alertas: el admin las ve y las marca como atendidas', (tester) async {
    final alertas = AlertasFalso([
      alerta('a1', reportes: 3),
      alerta('a2', tipo: 'panel_admin'),
      alerta('a3', estado: 'atendida'),
    ]);
    await montar(tester, const MarcoPanel(), alertas: alertas);
    // Aviso inmediato desde el Resumen y contador en el menú.
    expect(find.byKey(const Key('aviso-alertas')), findsOneWidget);
    expect(find.textContaining('Hay 2 alertas de seguridad pendientes'), findsOneWidget);
    await tester.tap(find.byKey(const Key('revisar-alertas')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('aviso-alertas')), findsNothing);
    expect(find.text('a1@intento.ec'), findsOneWidget);
    expect(find.text('3 bloqueos en 15 minutos'), findsOneWidget);
    expect(find.textContaining('Panel de administración ·'), findsOneWidget);
    expect(find.byKey(const Key('alerta-a3')), findsNothing);

    await tester.tap(find.byKey(const Key('atender-a1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('confirmar-atender')));
    await tester.pumpAndSettle();
    expect(alertas.atendidas, ['a1']);
    expect(find.text('a1@intento.ec'), findsNothing);
    expect(find.text('Pendientes (1)'), findsOneWidget);

    await tester.tap(find.byKey(const Key('alertas-todas')));
    await tester.pumpAndSettle();
    expect(find.text('Correo borrado por privacidad'), findsNWidgets(2));
  });

  testWidgets('sin alertas pendientes no hay aviso', (tester) async {
    await montar(tester, const MarcoPanel(), alertas: AlertasFalso([alerta('a3', estado: 'atendida')]));
    expect(find.byKey(const Key('aviso-alertas')), findsNothing);
  });
}
