// v2.27: soporte técnico remoto en el panel (ficha del negocio, Seguridad y
// Soporte) con el Worker falso. Sin red ni Firebase.
import 'package:eventaflex_admin/datos/servicios/soporte_remoto_servicio.dart';
import 'package:eventaflex_admin/funciones/negocios/pantallas/pantalla_negocios.dart';
import 'package:eventaflex_admin/funciones/seguridad/pantallas/pantalla_alertas.dart';
import 'package:eventaflex_admin/funciones/soporte/pantallas/pantalla_soporte.dart';
import 'package:eventaflex_admin/logica/filtros.dart';
import 'package:eventaflex_admin/logica/soporte_remoto.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'falsos.dart';

final _negocios = [
  negocio('a', nombre: 'Pastelería Dulce'),
  negocio('b', nombre: 'Carpas Max', estado: 'suspendido'),
];

Future<void> abrirFicha(WidgetTester tester, String uid) async {
  await tester.tap(find.byKey(Key('negocio-$uid')));
  await tester.pumpAndSettle();
}

Future<void> tocar(WidgetTester tester, String clave) async {
  await tester.ensureVisible(find.byKey(Key(clave)));
  await tester.tap(find.byKey(Key(clave)));
  await tester.pumpAndSettle();
}

void main() {
  group('lógica', () {
    test('número de WhatsApp: celular ecuatoriano con 0 inicial pasa a 593', () {
      expect(SoporteRemotoTextos.numeroWhatsapp('099 123 4567'), '593991234567');
      expect(SoporteRemotoTextos.numeroWhatsapp('+593 99 123 4567'), '593991234567');
      expect(SoporteRemotoTextos.numeroWhatsapp('123'), isNull);
      final uri = SoporteRemotoTextos.enlaceWhatsapp('0991234567', 'Hola')!;
      expect(uri.host, 'wa.me');
      expect(uri.path, '/593991234567');
      expect(uri.queryParameters['text'], 'Hola');
    });

    test('el mensaje del código no lleva contraseñas y explica que el dueño elige la suya', () {
      final m = SoporteRemotoTextos.codigo('Dulce', 'K7PM-3QXD', '15:30');
      expect(m, contains('K7PM-3QXD'));
      expect(m, contains('15:30'));
      expect(m, contains('Nadie de soporte conocerá tu contraseña'));
    });

    test('mensajes de error del Worker en español', () {
      expect(SoporteRemotoWorker.mensajeDeError(409, 'correo_en_uso'), contains('otra cuenta'));
      expect(SoporteRemotoWorker.mensajeDeError(403, null), contains('superadministrador'));
      expect(SoporteRemotoWorker.mensajeDeError(503, null), contains('no respondió'));
    });

    test('sin la URL del Worker, el servicio avisa en vez de fallar en silencio', () async {
      final s = SoporteRemotoWorker(urlBase: '', token: () async => 't');
      expect(() => s.resincronizar('a'), throwsA(isA<ErrorSoporteRemoto>()));
    });

    test('filtro de reportes técnicos', () {
      final lista = [
        solicitud('t1', categoria: 'tecnico', subtipo: 'red'),
        solicitud('c1'),
      ];
      expect(Filtros.soporte(lista, soloTecnicos: true).map((s) => s.id), ['t1']);
      expect(Filtros.soporte(lista).length, 2);
    });
  });

  group('ficha del negocio', () {
    testWidgets('muestra el bloque con las 5 herramientas, sin datos privados', (tester) async {
      await montar(tester, const PantallaNegocios(), negocios: NegociosFalso(_negocios));
      await abrirFicha(tester, 'a');
      expect(find.byKey(const Key('soporte-remoto')), findsOneWidget);
      for (final id in ['codigo', 'correo', 'desbloquear', 'resincronizar', 'whatsapp']) {
        expect(find.byKey(Key('soporte-$id')), findsOneWidget, reason: id);
      }
      expect(find.textContaining('no muestra clientes, eventos'), findsOneWidget);
    });

    testWidgets('código de recuperación: confirma, lo muestra, lo copia y lo envía por WhatsApp', (tester) async {
      final remoto = SoporteRemotoFalso(), enlaces = <Uri>[];
      await montar(tester, const PantallaNegocios(),
          negocios: NegociosFalso(_negocios), soporteRemoto: remoto, enlaces: enlaces);
      await abrirFicha(tester, 'a');
      await tocar(tester, 'soporte-codigo');
      expect(remoto.llamadas, isEmpty, reason: 'primero pide confirmación');
      await tocar(tester, 'confirmar-soporte');
      expect(remoto.llamadas, ['codigo:a']);
      expect(find.text('K7PM-3QXD'), findsOneWidget);
      await tocar(tester, 'codigo-whatsapp');
      expect(enlaces.single.path, '/593999999999');
      expect(enlaces.single.queryParameters['text'], contains('K7PM-3QXD'));
    });

    testWidgets('actualizar correo valida el formato y llama al Worker', (tester) async {
      final remoto = SoporteRemotoFalso();
      await montar(tester, const PantallaNegocios(), negocios: NegociosFalso(_negocios), soporteRemoto: remoto);
      await abrirFicha(tester, 'a');
      await tocar(tester, 'soporte-correo');
      await tester.enterText(find.byKey(const Key('correo-nuevo')), 'no-es-correo');
      await tocar(tester, 'confirmar-correo');
      expect(find.textContaining('Revisa el correo'), findsOneWidget);
      expect(remoto.llamadas, isEmpty);
      await tester.enterText(find.byKey(const Key('correo-nuevo')), 'nuevo@negocio.ec');
      await tocar(tester, 'confirmar-correo');
      expect(remoto.llamadas, ['correo:a:nuevo@negocio.ec']);
      expect(find.textContaining('Correo actualizado'), findsOneWidget);
    });

    testWidgets('desbloquear y re-sincronizar; un error del Worker se muestra en español', (tester) async {
      final remoto = SoporteRemotoFalso();
      await montar(tester, const PantallaNegocios(), negocios: NegociosFalso(_negocios), soporteRemoto: remoto);
      await abrirFicha(tester, 'a');
      await tocar(tester, 'soporte-desbloquear');
      await tocar(tester, 'confirmar-soporte');
      await tocar(tester, 'soporte-resincronizar');
      await tocar(tester, 'confirmar-soporte');
      expect(remoto.llamadas, ['desbloquear:a', 'resincronizar:a']);
      remoto.error = const ErrorSoporteRemoto('El servicio de soporte no respondió.');
      await tocar(tester, 'soporte-resincronizar');
      await tocar(tester, 'confirmar-soporte');
      expect(find.text('El servicio de soporte no respondió.'), findsOneWidget);
    });

    testWidgets('un negocio suspendido no recibe código ni desbloqueo', (tester) async {
      await montar(tester, const PantallaNegocios(), negocios: NegociosFalso(_negocios));
      await abrirFicha(tester, 'b');
      expect(find.byKey(const Key('soporte-suspendido')), findsOneWidget);
      for (final id in ['codigo', 'desbloquear', 'resincronizar']) {
        final boton = tester.widget<OutlinedButton>(find.byKey(Key('soporte-$id')));
        expect(boton.onPressed, isNull, reason: id);
      }
    });
  });

  group('Seguridad', () {
    testWidgets('"Desbloquear cuenta" solo en alertas de la app y con confirmación', (tester) async {
      final remoto = SoporteRemotoFalso();
      await montar(tester, const PantallaAlertas(),
          alertas: AlertasFalso([alerta('app1'), alerta('panel1', tipo: 'panel_admin')]), soporteRemoto: remoto);
      expect(find.byKey(const Key('desbloquear-app1')), findsOneWidget);
      expect(find.byKey(const Key('desbloquear-panel1')), findsNothing);
      await tocar(tester, 'desbloquear-app1');
      await tocar(tester, 'confirmar-desbloquear');
      expect(remoto.llamadas, ['alerta:app1']);
      expect(find.textContaining('Cuenta desbloqueada'), findsOneWidget);
    });
  });

  group('Soporte', () {
    testWidgets('filtra reportes técnicos y muestra su tipo', (tester) async {
      await montar(tester, const PantallaSoporte(),
          soporte: SoporteFalso([
            solicitud('t1', categoria: 'tecnico', subtipo: 'sincronizacion', prioridad: 'critica'),
            solicitud('c1'),
          ]));
      expect(find.byKey(const Key('solicitud-c1')), findsOneWidget);
      expect(find.byKey(const Key('subtipo-t1')), findsOneWidget);
      expect(find.text('Sincronización'), findsOneWidget);
      await tocar(tester, 'tipo-tecnicos');
      expect(find.byKey(const Key('solicitud-c1')), findsNothing);
      expect(find.byKey(const Key('solicitud-t1')), findsOneWidget);
    });
  });

  group('Recuperación por WhatsApp', () {
    testWidgets('la solicitud se marca y abre la ficha del negocio para generar el código', (tester) async {
      final remoto = SoporteRemotoFalso();
      await montar(tester, const PantallaSoporte(),
          negocios: NegociosFalso(_negocios),
          soporteRemoto: remoto,
          soporte: SoporteFalso([
            solicitud('w1', prioridad: 'critica', origen: 'recuperacion_whatsapp', categoria: 'acceso').copiarNegocio('a'),
            solicitud('s2'),
          ]));
      expect(find.byKey(const Key('whatsapp-w1')), findsOneWidget);
      expect(find.byKey(const Key('ficha-s2')), findsNothing, reason: 'sin negocio registrado no hay ficha');
      await tocar(tester, 'ficha-w1');
      expect(find.byKey(const Key('soporte-remoto')), findsOneWidget);
      await tocar(tester, 'soporte-codigo');
      await tocar(tester, 'confirmar-soporte');
      expect(remoto.llamadas, ['codigo:a']);
      expect(find.text('K7PM-3QXD'), findsOneWidget);
    });
  });
}
