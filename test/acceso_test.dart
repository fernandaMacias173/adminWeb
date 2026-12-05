import 'package:eventaflex_admin/core/textos.dart';
import 'package:eventaflex_admin/funciones/autenticacion/pantallas/pantalla_acceso.dart';
import 'package:eventaflex_admin/funciones/autenticacion/puerta_admin.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'falsos.dart';

Future<void> _entrar(WidgetTester tester, {String correo = 'jefa@eventaflex.ec'}) async {
  await tester.enterText(find.byKey(const Key('acceso-correo')), correo);
  await tester.enterText(find.byKey(const Key('acceso-clave')), 'clave-segura-123');
  await tester.tap(find.byKey(const Key('acceso-entrar')));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('valida correo y contraseña antes de llamar a Firebase', (tester) async {
    final auth = AutenticacionFalsa();
    await montar(tester, const PantallaAcceso(), auth: auth);
    await tester.tap(find.byKey(const Key('acceso-entrar')));
    await tester.pump();
    expect(find.text('Escribe tu correo.'), findsOneWidget);
    expect(find.text('Escribe tu contraseña.'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('acceso-correo')), 'no-es-correo');
    await tester.tap(find.byKey(const Key('acceso-entrar')));
    await tester.pump();
    expect(find.text('El correo no tiene un formato válido.'), findsOneWidget);
  });

  testWidgets('credenciales incorrectas muestran un mensaje claro', (tester) async {
    final auth = AutenticacionFalsa()..errorAlEntrar = errorCredenciales;
    await montar(tester, const PantallaAcceso(), auth: auth);
    await _entrar(tester);
    expect(find.text('Correo o contraseña incorrectos.'), findsOneWidget);
  });

  testWidgets('recuperar contraseña pide el correo y envía el enlace', (tester) async {
    final auth = AutenticacionFalsa();
    await montar(tester, const PantallaAcceso(), auth: auth);
    await tester.tap(find.byKey(const Key('acceso-recuperar')));
    await tester.pump();
    expect(find.textContaining('escribe primero tu correo'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('acceso-correo')), 'jefa@eventaflex.ec');
    await tester.tap(find.byKey(const Key('acceso-recuperar')));
    await tester.pump();
    expect(auth.recuperaciones, ['jefa@eventaflex.ec']);
    expect(find.text(Textos.recuperarEnviado), findsOneWidget);
  });

  testWidgets('cuenta sin admin: "Acceso restringido", sesión cerrada y sin datos (aceptación 13)',
      (tester) async {
    final auth = AutenticacionFalsa(admin: false);
    final negocios = NegociosFalso([negocio('a', nombre: 'Secreto')]);
    await montar(tester, const PuertaAdmin(), auth: auth, negocios: negocios);
    await _entrar(tester, correo: 'duena@negocio.ec');
    expect(find.byKey(const Key('acceso-restringido')), findsOneWidget);
    expect(find.text(Textos.accesoRestringidoDetalle), findsOneWidget);
    expect(auth.cierres, greaterThanOrEqualTo(1));
    expect(find.text('Secreto'), findsNothing);
    expect(find.text('Resumen de la plataforma'), findsNothing);
  });

  testWidgets('sesión previa sin admin se cierra al abrir el panel', (tester) async {
    final auth = AutenticacionFalsa(admin: false, uidInicial: 'duena');
    await montar(tester, const PuertaAdmin(), auth: auth);
    expect(auth.cierres, 1);
    expect(find.byKey(const Key('acceso-restringido')), findsOneWidget);
  });

  testWidgets('superadmin entra al resumen y puede cerrar sesión', (tester) async {
    final auth = AutenticacionFalsa();
    final negocios = NegociosFalso([negocio('a'), negocio('b', estado: 'suspendido')]);
    await montar(tester, const PuertaAdmin(), auth: auth, negocios: negocios);
    await _entrar(tester);
    expect(find.text('Resumen de la plataforma'), findsOneWidget);
    await tester.tap(find.byKey(const Key('salir')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('confirmar-salir')));
    await tester.pumpAndSettle();
    expect(find.text('Inicia sesión'), findsOneWidget);
  });
}
