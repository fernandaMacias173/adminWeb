import 'package:eventaflex_admin/core/utilidades/formato.dart';
import 'package:eventaflex_admin/datos/modelos/solicitud_soporte.dart';
import 'package:eventaflex_admin/logica/filtros.dart';
import 'package:eventaflex_admin/logica/metricas.dart';
import 'package:flutter_test/flutter_test.dart';

import 'falsos.dart';

void main() {
  group('MetricasAdopcion (F9.3)', () {
    test('cuenta registrados, activos y suspendidos', () {
      final m = MetricasAdopcion.calcular([
        negocio('a'),
        negocio('b', estado: 'suspendido'),
        negocio('c'),
      ]);
      expect(m.registrados, 3);
      expect(m.activos, 2);
      expect(m.suspendidos, 1);
      expect(m.proporcionActivos, closeTo(2 / 3, 1e-9));
    });

    test('sin negocios no divide entre cero', () {
      final m = MetricasAdopcion.calcular(const []);
      expect(m.registrados, 0);
      expect(m.proporcionActivos, 0);
      expect(m.rubros, isEmpty);
    });

    test('rubros de mayor a menor, empates por nombre y "Sin rubro"', () {
      final m = MetricasAdopcion.calcular([
        negocio('a', rubro: 'Decoración'),
        negocio('b', rubro: 'Catering y Banquetes'),
        negocio('c', rubro: 'Decoración'),
        negocio('d', rubro: '  '),
        negocio('e', rubro: 'Bocaditos'),
      ]);
      expect(m.rubros.map((e) => '${e.key}:${e.value}').toList(), [
        'Decoración:2',
        'Bocaditos:1',
        'Catering y Banquetes:1',
        'Sin rubro:1',
      ]);
    });
  });

  group('Filtros.negocios (F9.2)', () {
    final lista = [
      negocio('a', nombre: 'Pastelería Dulce', rubro: 'Repostería y Postres', acceso: DateTime.utc(2026, 12, 1)),
      negocio('b', nombre: 'Carpas Max', estado: 'suspendido', acceso: DateTime.utc(2026, 12, 3)),
      negocio('c', nombre: 'Nunca entró'),
      negocio('d', nombre: 'Luz y Sonido', rubro: 'Sonido', acceso: DateTime.utc(2026, 11, 20)),
    ];

    test('ordena por último acceso; sin acceso al final', () {
      expect(Filtros.negocios(lista).map((n) => n.uid).toList(), ['b', 'a', 'd', 'c']);
    });

    test('busca sin tildes ni mayúsculas en nombre, correo y rubro', () {
      expect(Filtros.negocios(lista, texto: 'PASTELERIA').map((n) => n.uid), ['a']);
      expect(Filtros.negocios(lista, texto: 'reposteria').map((n) => n.uid), ['a']);
      expect(Filtros.negocios(lista, texto: 'd@negocio').map((n) => n.uid), ['d']);
      expect(Filtros.negocios(lista, texto: 'zzz'), isEmpty);
    });

    test('filtra por estado', () {
      expect(Filtros.negocios(lista, estado: 'suspendido').map((n) => n.uid), ['b']);
      expect(Filtros.negocios(lista, estado: 'activo').length, 3);
    });
  });

  group('Filtros.soporte (F9.4)', () {
    final lista = [
      solicitud('viejaAbierta', creada: DateTime.utc(2026, 11, 1)),
      solicitud('cerrada', estado: 'cerrado', creada: DateTime.utc(2026, 12, 3)),
      solicitud('respondida', estado: 'respondido'),
      solicitud('nuevaAbierta', creada: DateTime.utc(2026, 12, 2)),
    ];

    test('abiertas primero y las más recientes arriba', () {
      expect(Filtros.soporte(lista).map((s) => s.id).toList(),
          ['nuevaAbierta', 'viejaAbierta', 'respondida', 'cerrada']);
    });

    test('filtra y cuenta por estado', () {
      expect(Filtros.soporte(lista, estado: 'cerrado').map((s) => s.id), ['cerrada']);
      expect(Filtros.conteoSoporte(lista), {'abierto': 2, 'respondido': 1, 'cerrado': 1});
    });
  });

  group('Soporte por emergencia (v2.11)', () {
    final lista = [
      solicitud('mediaNueva', creada: DateTime.utc(2026, 12, 5)),
      solicitud('criticaVieja', prioridad: 'critica', creada: DateTime.utc(2026, 12, 1)),
      solicitud('baja', prioridad: 'baja', creada: DateTime.utc(2026, 12, 4)),
      solicitud('criticaNueva', prioridad: 'critica', origen: 'pre_login', creada: DateTime.utc(2026, 12, 3)),
      solicitud('criticaCerrada', prioridad: 'critica', estado: 'cerrado', creada: DateTime.utc(2026, 12, 6)),
    ];

    test('abiertas críticas primero (recientes arriba); luego el resto de abiertas por fecha', () {
      expect(Filtros.soporte(lista).map((s) => s.id).toList(),
          ['criticaNueva', 'criticaVieja', 'mediaNueva', 'baja', 'criticaCerrada']);
    });

    test('filtra y cuenta por emergencia', () {
      expect(Filtros.soporte(lista, estado: 'abierto', prioridad: 'critica').map((s) => s.id),
          ['criticaNueva', 'criticaVieja']);
      expect(Filtros.soporte(lista, prioridad: 'baja').map((s) => s.id), ['baja']);
      expect(Filtros.conteoPrioridad(lista), {'critica': 3, 'media': 1, 'baja': 1});
    });

    test('solicitudes antiguas sin campos v2.11 se leen como media y autenticadas', () {
      final s = SolicitudSoporte.desdeMapa('x', {'nombreNegocio': 'N', 'mensaje': 'M', 'estado': 'abierto'});
      expect((s.prioridad, s.categoria, s.preLogin, s.correoContacto), ('media', 'consulta', false, ''));
      final p = SolicitudSoporte.desdeMapa('y', {
        'nombreNegocio': 'N', 'mensaje': 'M', 'estado': 'abierto', 'prioridad': 'critica',
        'categoria': 'acceso', 'origen': 'pre_login', 'correoContacto': 'a@b.ec', 'telefonoContacto': '0991234567',
      });
      expect((p.prioridad, p.categoria, p.preLogin, p.telefonoContacto), ('critica', 'acceso', true, '0991234567'));
    });
  });

  group('Formato', () {
    test('fechas en hora de Ecuador (UTC-5)', () {
      // 04:30 UTC del 16 = 23:30 del 15 en Ecuador (prueba de aceptación 12).
      final f = DateTime.utc(2026, 12, 16, 4, 30);
      expect(Formato.fecha(f), '15/12/2026');
      expect(Formato.fechaHora(f), '15/12/2026 23:30');
      expect(Formato.fecha(null), '—');
    });

    test('normaliza tildes, ñ y mayúsculas', () {
      expect(Formato.normalizar('  Diseño ÁÉÍÓÚ '), 'diseno aeiou');
    });
  });
}
