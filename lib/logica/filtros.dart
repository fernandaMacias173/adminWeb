import '../core/utilidades/formato.dart';
import '../datos/modelos/negocio_resumen.dart';
import '../datos/modelos/solicitud_soporte.dart';

/// Filtros puros del panel (F9.2 y F9.4).
class Filtros {
  Filtros._();

  /// Busca por nombre, correo o rubro (sin tildes ni mayúsculas), filtra por
  /// estado (null = todos) y ordena por último acceso, el más reciente
  /// primero; los que nunca accedieron van al final.
  static List<NegocioResumen> negocios(
    Iterable<NegocioResumen> lista, {
    String texto = '',
    String? estado,
  }) {
    final q = Formato.normalizar(texto);
    final r = lista.where((n) {
      if (estado != null && n.estado != estado) return false;
      if (q.isEmpty) return true;
      return Formato.normalizar('${n.nombre} ${n.correo} ${n.rubro}')
          .contains(q);
    }).toList()
      ..sort((a, b) {
        final fa = a.ultimoAcceso;
        final fb = b.ultimoAcceso;
        if (fa == null && fb == null) return a.nombre.compareTo(b.nombre);
        if (fa == null) return 1;
        if (fb == null) return -1;
        return fb.compareTo(fa);
      });
    return r;
  }

  static const _prioridad = {'abierto': 0, 'respondido': 1, 'cerrado': 2};

  /// Filtra por estado (null = todas). Abiertas primero; dentro de cada
  /// estado, la más reciente primero.
  static List<SolicitudSoporte> soporte(
    Iterable<SolicitudSoporte> lista, {
    String? estado,
  }) {
    final r = lista.where((s) => estado == null || s.estado == estado).toList()
      ..sort((a, b) {
        final p = (_prioridad[a.estado] ?? 3).compareTo(_prioridad[b.estado] ?? 3);
        if (p != 0) return p;
        final fa = a.creadoEn ?? DateTime.fromMillisecondsSinceEpoch(0);
        final fb = b.creadoEn ?? DateTime.fromMillisecondsSinceEpoch(0);
        return fb.compareTo(fa);
      });
    return r;
  }

  /// Número de solicitudes por estado, para los chips de filtro.
  static Map<String, int> conteoSoporte(Iterable<SolicitudSoporte> lista) {
    final m = {for (final e in SolicitudSoporte.estados.keys) e: 0};
    for (final s in lista) {
      m[s.estado] = (m[s.estado] ?? 0) + 1;
    }
    return m;
  }
}
