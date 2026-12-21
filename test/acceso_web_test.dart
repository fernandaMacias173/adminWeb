// v2.30 (DERCAS 5.1 y 7.2): acceso web pagado en la ficha del negocio. Con el
// repositorio falso: sin red ni Firebase. Las reglas que respaldan este cambio
// se prueban en BACK (npm test).
import 'package:eventaflex_admin/datos/modelos/negocio_resumen.dart';
import 'package:eventaflex_admin/funciones/negocios/pantallas/pantalla_negocios.dart';
import 'package:eventaflex_admin/funciones/negocios/widgets/acceso_web_negocio.dart';
import 'package:firebase_core/firebase_core.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'falsos.dart';

Future<void> tocar(WidgetTester tester, String clave) async {
  await tester.ensureVisible(find.byKey(Key(clave)));
  await tester.tap(find.byKey(Key(clave)));
  await tester.pumpAndSettle();
}

Future<NegociosFalso> abrirFicha(WidgetTester tester, NegocioResumen n, {Size tamano = const Size(1400, 1000)}) async {
  final repo = NegociosFalso([n]);
  await montar(tester, const PantallaNegocios(), negocios: repo, tamano: tamano);
  await tester.tap(find.byKey(Key('negocio-${n.uid}')));
  await tester.pumpAndSettle();
  return repo;
}

String texto(WidgetTester tester, String clave) => tester.widget<Text>(find.byKey(Key(clave))).data!;

void main() {
  test('el modelo solo acepta true como acceso; lo demás es sin acceso', () {
    expect(NegocioResumen.desdeMapa('a', const {}).accesoWeb, isFalse);
    expect(NegocioResumen.desdeMapa('a', const {'accesoWeb': 'true'}).accesoWeb, isFalse);
    expect(NegocioResumen.desdeMapa('a', const {'accesoWeb': 1}).accesoWeb, isFalse);
    final n = NegocioResumen.desdeMapa('a', {'accesoWeb': true, 'accesoWebActualizadoPor': 'admin1',
      'accesoWebActualizadoEn': DateTime.utc(2026, 12, 20)});
    expect((n.accesoWeb, n.accesoWebActualizadoPor, n.accesoWebActualizadoEn), (true, 'admin1', DateTime.utc(2026, 12, 20)));
    expect(NegocioResumen.desdeMapa('a', const {'accesoWebActualizadoPor': 5}).accesoWebActualizadoPor, '');
  });

  testWidgets('sin acceso: se ve el estado, se confirma y queda registrado quién y cuándo', (tester) async {
    final repo = await abrirFicha(tester, negocio('a', nombre: 'Pastelería Dulce'));
    expect(find.byKey(const Key('acceso-web-inactivo')), findsOneWidget);
    expect(texto(tester, 'acceso-web-auditoria'), 'Nunca se ha cambiado.');
    expect(find.text('Activar acceso web'), findsOneWidget);

    await tocar(tester, 'cambiar-acceso-web');
    expect(find.text('¿Activar el acceso web de Pastelería Dulce?'), findsOneWidget);
    expect(repo.cambiosAccesoWeb, isEmpty, reason: 'primero pide confirmación');
    await tocar(tester, 'confirmar-acceso-web');

    expect(repo.cambiosAccesoWeb, [('a', true)]);
    expect(repo.cambiosEstado, isEmpty, reason: 'no toca el estado del negocio');
    expect(find.text('Pastelería Dulce ya tiene acceso web.'), findsOneWidget);
    // La ficha se actualiza sola, sin cerrarla.
    expect(find.byKey(const Key('acceso-web-activo')), findsOneWidget);
    expect(texto(tester, 'acceso-web-auditoria'), 'Último cambio: 20/12/2026 10:00 por ti.');
    expect(find.text('Quitar acceso web'), findsOneWidget);
  });

  testWidgets('quitar el acceso explica el corte; cancelar no cambia nada', (tester) async {
    final repo = await abrirFicha(tester, negocio('a', nombre: 'Carpas Max', accesoWeb: true,
        accesoWebEn: DateTime.utc(2026, 12, 19, 20, 30), accesoWebPor: 'otroAdmin'));
    expect(find.byKey(const Key('acceso-web-activo')), findsOneWidget);
    expect(texto(tester, 'acceso-web-auditoria'), 'Último cambio: 19/12/2026 15:30 por otro superadministrador (otroAdmin).');

    await tocar(tester, 'cambiar-acceso-web');
    expect(find.textContaining('dejará de ver sus datos en ese momento'), findsOneWidget);
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    expect(repo.cambiosAccesoWeb, isEmpty);
    expect(find.byKey(const Key('acceso-web-activo')), findsOneWidget);

    await tocar(tester, 'cambiar-acceso-web');
    await tocar(tester, 'confirmar-acceso-web');
    expect(repo.cambiosAccesoWeb, [('a', false)]);
    expect(find.byKey(const Key('acceso-web-inactivo')), findsOneWidget);
  });

  testWidgets('si las reglas lo rechazan, avisa y el estado no cambia', (tester) async {
    final repo = NegociosFalso([negocio('a')])
      ..errorAccesoWeb = FirebaseException(plugin: 'cloud_firestore', code: 'permission-denied');
    await montar(tester, const PantallaNegocios(), negocios: repo);
    await tester.tap(find.byKey(const Key('negocio-a')));
    await tester.pumpAndSettle();
    await tocar(tester, 'cambiar-acceso-web');
    await tocar(tester, 'confirmar-acceso-web');
    expect(find.textContaining('No se pudo cambiar el acceso web.'), findsOneWidget);
    expect(find.byKey(const Key('acceso-web-inactivo')), findsOneWidget);
    expect(find.byKey(const Key('cambiar-acceso-web')), findsOneWidget, reason: 'el botón vuelve a estar disponible');
  });

  testWidgets('negocio suspendido con acceso web: avisa que no puede entrar', (tester) async {
    await abrirFicha(tester, negocio('b', estado: 'suspendido', accesoWeb: true));
    expect(find.byKey(const Key('acceso-web-suspendido')), findsOneWidget);
    await tester.tap(find.text('Cerrar'));
    await tester.pumpAndSettle();
  });

  testWidgets('el bloque cabe sin desbordes en un ancho de teléfono', (tester) async {
    // Solo el bloque nuevo: a 380 px la ficha ya se desbordaba antes por el
    // bloque de soporte remoto (pendiente aparte).
    await montar(tester, const Scaffold(body: Center(child: SizedBox(width: 300, child: BloqueAccesoWeb(uid: 'a')))),
        negocios: NegociosFalso([negocio('a', estado: 'suspendido', accesoWeb: true,
            accesoWebEn: DateTime.utc(2026, 12, 19), accesoWebPor: 'otroAdminConUnIdentificadorLargo')]),
        tamano: const Size(380, 800));
    expect(find.byKey(const Key('bloque-acceso-web')), findsOneWidget);
    expect(find.byKey(const Key('acceso-web-suspendido')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
