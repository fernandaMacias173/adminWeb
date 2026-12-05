import 'package:eventaflex_admin/core/utilidades/errores.dart';
import 'package:eventaflex_admin/core/widgets/marco_panel.dart';
import 'package:eventaflex_admin/funciones/metricas/pantallas/pantalla_metricas.dart';
import 'package:eventaflex_admin/funciones/negocios/pantallas/pantalla_negocios.dart';
import 'package:eventaflex_admin/funciones/soporte/pantallas/pantalla_soporte.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'falsos.dart';

final _negocios = [
  negocio('a', nombre: 'Pastelería Dulce', rubro: 'Repostería y Postres', acceso: DateTime.utc(2026, 12, 3)),
  negocio('b', nombre: 'Carpas Max', rubro: 'Decoración', estado: 'suspendido', acceso: DateTime.utc(2026, 12, 1)),
  negocio('c', nombre: 'Flores Lindas', rubro: 'Decoración', acceso: DateTime.utc(2026, 11, 2)),
];

void main() {
  group('Resumen (F9.3)', () {
    testWidgets('muestra registrados, activos, suspendidos y rubros', (tester) async {
      await montar(tester, const PantallaMetricas(), negocios: NegociosFalso(_negocios));
      expect(find.textContaining('negocios registrados'), findsOneWidget);
      expect(find.text('2 activos'), findsOneWidget);
      expect(find.text('1 suspendido'), findsOneWidget);
      expect(find.text('67 %'), findsOneWidget);
      expect(find.descendant(of: find.byKey(const Key('rubro-0')), matching: find.text('Decoración')),
          findsOneWidget);
      expect(find.text('Últimos accesos'), findsOneWidget);
    });

    testWidgets('sin negocios muestra el estado vacío', (tester) async {
      await montar(tester, const PantallaMetricas());
      expect(find.text('Aún no hay negocios registrados'), findsOneWidget);
    });

    testWidgets('error de permisos muestra mensaje en español', (tester) async {
      final repo = NegociosFalso(const [])..error = errorPermisos;
      await montar(tester, const PantallaMetricas(), negocios: repo);
      expect(find.text(ErroresAdmin.sinPermiso), findsOneWidget);
      expect(find.text('Reintentar'), findsOneWidget);
    });
  });

  group('Negocios (F9.2)', () {
    testWidgets('busca sin tildes y filtra por estado', (tester) async {
      await montar(tester, const PantallaNegocios(), negocios: NegociosFalso(_negocios));
      expect(find.text('Carpas Max'), findsOneWidget);
      await tester.enterText(find.byKey(const Key('buscar-negocio')), 'pasteleria');
      await tester.pump();
      expect(find.text('Pastelería Dulce'), findsOneWidget);
      expect(find.text('Carpas Max'), findsNothing);
      await tester.enterText(find.byKey(const Key('buscar-negocio')), '');
      await tester.tap(find.byKey(const Key('filtro-suspendido')));
      await tester.pump();
      expect(find.text('Carpas Max'), findsOneWidget);
      expect(find.text('Flores Lindas'), findsNothing);
    });

    testWidgets('suspender pide confirmación y solo cambia estado', (tester) async {
      final repo = NegociosFalso(_negocios);
      await montar(tester, const PantallaNegocios(), negocios: repo);
      await tester.tap(find.byKey(const Key('estado-a')));
      await tester.pumpAndSettle();
      expect(find.text('¿Suspender Pastelería Dulce?'), findsOneWidget);
      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();
      expect(repo.cambiosEstado, isEmpty);

      await tester.tap(find.byKey(const Key('estado-a')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('confirmar-estado')));
      await tester.pumpAndSettle();
      expect(repo.cambiosEstado, [('a', 'suspendido')]);
      expect(find.text('Pastelería Dulce quedó suspendido.'), findsOneWidget);
      expect(find.descendant(of: find.byKey(const Key('estado-a')), matching: find.text('Activar')),
          findsOneWidget);
    });

    testWidgets('activar un negocio suspendido', (tester) async {
      final repo = NegociosFalso(_negocios);
      await montar(tester, const PantallaNegocios(), negocios: repo);
      await tester.tap(find.byKey(const Key('estado-b')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('confirmar-estado')));
      await tester.pumpAndSettle();
      expect(repo.cambiosEstado, [('b', 'activo')]);
    });

    testWidgets('la ficha es de solo lectura y no muestra datos internos', (tester) async {
      await montar(tester, const PantallaNegocios(), negocios: NegociosFalso(_negocios));
      await tester.tap(find.byKey(const Key('negocio-c')));
      await tester.pumpAndSettle();
      expect(find.text('c@negocio.ec'), findsWidgets);
      expect(find.text('15/01/2026'), findsWidgets);
      expect(find.textContaining('no muestra clientes, eventos'), findsOneWidget);
      expect(find.byKey(const Key('confirmar-estado')), findsNothing);
    });
  });

  group('Soporte (F9.4)', () {
    final solicitudes = [
      solicitud('s1'),
      solicitud('s2', estado: 'respondido', respuesta: 'Ya quedó'),
      solicitud('s3', estado: 'cerrado'),
    ];

    testWidgets('muestra abiertas por defecto con conteos', (tester) async {
      await montar(tester, const PantallaSoporte(), soporte: SoporteFalso(solicitudes));
      expect(find.text('Abiertas (1)'), findsOneWidget);
      expect(find.text('Mensaje s1'), findsOneWidget);
      expect(find.text('Mensaje s3'), findsNothing);
      await tester.tap(find.byKey(const Key('soporte-todas')));
      await tester.pump();
      expect(find.text('Mensaje s3'), findsOneWidget);
    });

    testWidgets('responder exige texto, guarda y pasa a respondida', (tester) async {
      final repo = SoporteFalso(solicitudes);
      await montar(tester, const PantallaSoporte(), soporte: repo);
      await tester.tap(find.byKey(const Key('responder-s1')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('enviar-respuesta')));
      await tester.pump();
      expect(find.text('Escribe una respuesta.'), findsOneWidget);
      await tester.enterText(find.byKey(const Key('texto-respuesta')), '  Ya lo revisamos  ');
      await tester.tap(find.byKey(const Key('enviar-respuesta')));
      await tester.pumpAndSettle();
      expect(repo.respuestas, [('s1', 'Ya lo revisamos')]);
      expect(find.text('Respuesta enviada.'), findsOneWidget);
      await tester.tap(find.byKey(const Key('soporte-respondido')));
      await tester.pump();
      expect(find.byKey(const Key('respuesta-s1')), findsOneWidget);
    });

    testWidgets('v2.11: insignias, pre-login, contacto visible, orden y filtro por emergencia', (tester) async {
      final repo = SoporteFalso([
        solicitud('media', creada: DateTime.utc(2026, 12, 5)),
        solicitud('urgente', prioridad: 'critica', origen: 'pre_login', creada: DateTime.utc(2026, 12, 2),
            correo: 'ana@correo.ec', telefono: '+593 99 123 4567'),
        solicitud('baja', prioridad: 'baja', creada: DateTime.utc(2026, 12, 4)),
      ]);
      await montar(tester, const PantallaSoporte(), soporte: repo);
      // La crítica va primero aunque sea la más antigua.
      final y = {
        for (final id in ['urgente', 'media', 'baja']) id: tester.getTopLeft(find.byKey(Key('solicitud-$id'))).dy,
      };
      expect(y['urgente']! < y['media']! && y['media']! < y['baja']!, isTrue);
      expect(find.descendant(of: find.byKey(const Key('prioridad-urgente')), matching: find.text('Crítica')), findsOneWidget);
      expect(find.byKey(const Key('prelogin-urgente')), findsOneWidget);
      expect(find.byKey(const Key('prelogin-media')), findsNothing);
      expect(find.text('Sin acceso (pre-login)'), findsOneWidget);
      expect(find.byKey(const Key('telefono-urgente')), findsOneWidget);
      expect(find.text('ana@correo.ec'), findsOneWidget);
      expect(find.text('+593 99 123 4567'), findsOneWidget);
      expect(find.text('Crítica (1)'), findsOneWidget);

      await tester.tap(find.byKey(const Key('emergencia-critica')));
      await tester.pump();
      expect(find.byKey(const Key('solicitud-urgente')), findsOneWidget);
      expect(find.byKey(const Key('solicitud-media')), findsNothing);
      await tester.tap(find.byKey(const Key('emergencia-baja')));
      await tester.pump();
      expect(find.byKey(const Key('solicitud-baja')), findsOneWidget);
      expect(find.byKey(const Key('solicitud-urgente')), findsNothing);
      await tester.tap(find.byKey(const Key('emergencia-todas')));
      await tester.pump();
      expect(find.byKey(const Key('solicitud-media')), findsOneWidget);
    });

    testWidgets('marcar como cerrada', (tester) async {
      final repo = SoporteFalso(solicitudes);
      await montar(tester, const PantallaSoporte(), soporte: repo);
      await tester.tap(find.byKey(const Key('cerrar-s1')));
      await tester.pumpAndSettle();
      expect(repo.cerradas, ['s1']);
      expect(find.text('No hay solicitudes pendientes'), findsOneWidget);
    });
  });

  group('Marco del panel', () {
    testWidgets('navega por las secciones y avisa solicitudes abiertas', (tester) async {
      await montar(tester, const MarcoPanel(),
          negocios: NegociosFalso(_negocios), soporte: SoporteFalso([solicitud('s1'), solicitud('s2')]));
      expect(find.text('Resumen de la plataforma'), findsOneWidget);
      expect(find.text('2'), findsWidgets);
      await tester.tap(find.byKey(const Key('menu-1')));
      await tester.pumpAndSettle();
      expect(find.text('Carpas Max'), findsOneWidget);
      await tester.tap(find.byKey(const Key('menu-2')));
      await tester.pumpAndSettle();
      expect(find.text('Mensaje s1'), findsOneWidget);
    });

    for (final ancho in [380.0, 800.0]) {
      testWidgets('se adapta a pantallas pequeñas sin desbordes ($ancho px)', (tester) async {
        await montar(tester, const MarcoPanel(),
            negocios: NegociosFalso(_negocios),
            soporte: SoporteFalso([solicitud('s1')]),
            tamano: Size(ancho, 900));
        for (final seccion in ['Negocios', 'Soporte', 'Resumen']) {
          await tester.tap(find.text(seccion).last);
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        }
      });
    }
  });
}
