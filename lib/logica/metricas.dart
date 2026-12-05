import '../datos/modelos/negocio_resumen.dart';

/// Conteos de adopción (DERCAS 7.3, v2.10). Solo usa documentos principales:
/// sin datos operativos ni ventanas temporales.
class MetricasAdopcion {
  const MetricasAdopcion({
    required this.registrados,
    required this.activos,
    required this.suspendidos,
    required this.rubros,
  });

  final int registrados;
  final int activos;
  final int suspendidos;

  /// Rubro → número de negocios, de mayor a menor (empates por nombre).
  /// Los negocios sin rubro se agrupan como "Sin rubro".
  final List<MapEntry<String, int>> rubros;

  static const sinRubro = 'Sin rubro';

  /// Proporción de negocios activos (0 si no hay registrados).
  double get proporcionActivos => registrados == 0 ? 0 : activos / registrados;

  factory MetricasAdopcion.calcular(Iterable<NegocioResumen> negocios) {
    var activos = 0;
    var suspendidos = 0;
    final porRubro = <String, int>{};
    for (final n in negocios) {
      if (n.activo) {
        activos++;
      } else {
        suspendidos++;
      }
      final rubro = n.rubro.trim().isEmpty ? sinRubro : n.rubro.trim();
      porRubro[rubro] = (porRubro[rubro] ?? 0) + 1;
    }
    final rubros = porRubro.entries.toList()
      ..sort((a, b) {
        final c = b.value.compareTo(a.value);
        return c != 0 ? c : a.key.compareTo(b.key);
      });
    return MetricasAdopcion(
      registrados: activos + suspendidos,
      activos: activos,
      suspendidos: suspendidos,
      rubros: rubros,
    );
  }
}
