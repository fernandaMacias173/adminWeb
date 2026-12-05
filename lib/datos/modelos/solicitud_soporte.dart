/// Documento de `Soporte/{id}` (DERCAS 7.4 y 22.1). Las fechas llegan ya
/// convertidas a DateTime por el repositorio (modelo sin Firebase).
class SolicitudSoporte {
  const SolicitudSoporte({
    required this.id,
    required this.negocioId,
    required this.nombreNegocio,
    required this.mensaje,
    required this.estado,
    this.respuesta = '',
    this.respondidoEn,
    this.creadoEn,
  });

  final String id;
  final String negocioId;
  final String nombreNegocio;
  final String mensaje;

  /// `abierto`, `respondido` o `cerrado`.
  final String estado;
  final String respuesta;
  final DateTime? respondidoEn;
  final DateTime? creadoEn;

  static const estados = <String, String>{
    'abierto': 'Abierta',
    'respondido': 'Respondida',
    'cerrado': 'Cerrada',
  };

  factory SolicitudSoporte.desdeMapa(String id, Map<String, dynamic> m) =>
      SolicitudSoporte(
        id: id,
        negocioId: m['negocioId'] as String? ?? '',
        nombreNegocio: m['nombreNegocio'] as String? ?? '',
        mensaje: m['mensaje'] as String? ?? '',
        estado: m['estado'] as String? ?? 'abierto',
        respuesta: m['respuesta'] as String? ?? '',
        respondidoEn: m['respondidoEn'] as DateTime?,
        creadoEn: m['creadoEn'] as DateTime?,
      );
}
