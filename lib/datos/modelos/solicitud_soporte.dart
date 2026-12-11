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
    this.correoContacto = '',
    this.telefonoContacto = '',
    this.categoria = 'consulta',
    this.prioridad = 'media',
    this.origen = 'app_autenticada',
    this.subtipo = '',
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

  // v2.11: contacto y clasificación. Las solicitudes antiguas no los tienen:
  // se leen con los mismos valores por defecto que usan las reglas.
  final String correoContacto;
  final String telefonoContacto;

  /// `acceso`, `cobro`, `tecnico` o `consulta`.
  final String categoria;

  /// `critica`, `media` o `baja`.
  final String prioridad;

  /// `pre_login` (sin sesión) o `app_autenticada`.
  final String origen;

  /// v2.27: tipo del reporte técnico (`sincronizacion`, `almacenamiento`,
  /// `red` u `otro`); vacío en las demás solicitudes.
  final String subtipo;

  bool get esTecnico => categoria == 'tecnico';

  bool get preLogin => origen == 'pre_login';

  /// v2.27: pedido de código desde "Recuperar por WhatsApp" (lo crea el Worker).
  bool get recuperacionWhatsapp => origen == 'recuperacion_whatsapp';

  static const prioridades = <String, String>{
    'critica': 'Crítica',
    'media': 'Media',
    'baja': 'Baja',
  };

  static const categorias = <String, String>{
    'acceso': 'Acceso',
    'cobro': 'Cobro',
    'tecnico': 'Técnico',
    'consulta': 'Consulta',
  };

  static const subtipos = <String, String>{
    'sincronizacion': 'Sincronización',
    'almacenamiento': 'Almacenamiento',
    'red': 'Red o conexión',
    'otro': 'Otro problema técnico',
  };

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
        correoContacto: m['correoContacto'] as String? ?? '',
        telefonoContacto: m['telefonoContacto'] as String? ?? '',
        categoria: m['categoria'] as String? ?? 'consulta',
        prioridad: m['prioridad'] as String? ?? 'media',
        origen: m['origen'] as String? ?? 'app_autenticada',
        subtipo: m['subtipo'] as String? ?? '',
      );
}
