/// Solo los campos del documento principal `Negocios/{uid}` que el panel
/// muestra (DERCAS 7.2, v2.10). Nunca datos de subcolecciones (RN-04).
/// Las fechas llegan ya convertidas a DateTime por el repositorio.
class NegocioResumen {
  const NegocioResumen({
    required this.uid,
    required this.nombre,
    required this.correo,
    required this.telefono,
    required this.estado,
    this.rubro = '',
    this.ultimoAcceso,
    this.creadoEn,
    this.accesoWeb = false,
    this.accesoWebActualizadoEn,
    this.accesoWebActualizadoPor = '',
  });

  final String uid;
  final String nombre;
  final String correo;
  final String telefono;

  /// `activo` o `suspendido`.
  final String estado;
  final String rubro;
  final DateTime? ultimoAcceso;
  final DateTime? creadoEn;

  /// v2.30 (DERCAS 5.1 y 7.2): acceso pagado a la App Web. Solo `true` lo
  /// activa; ausente o cualquier otro valor cuenta como sin acceso.
  final bool accesoWeb;

  /// Auditoría del último cambio de [accesoWeb]: cuándo y qué superadmin (uid).
  final DateTime? accesoWebActualizadoEn;
  final String accesoWebActualizadoPor;

  bool get activo => estado == 'activo';

  /// Copia con otro estado o acceso web (el panel no edita nada más).
  NegocioResumen con({String? estado, bool? accesoWeb, DateTime? accesoWebActualizadoEn, String? accesoWebActualizadoPor}) =>
      NegocioResumen(
        uid: uid,
        nombre: nombre,
        correo: correo,
        telefono: telefono,
        estado: estado ?? this.estado,
        rubro: rubro,
        ultimoAcceso: ultimoAcceso,
        creadoEn: creadoEn,
        accesoWeb: accesoWeb ?? this.accesoWeb,
        accesoWebActualizadoEn: accesoWebActualizadoEn ?? this.accesoWebActualizadoEn,
        accesoWebActualizadoPor: accesoWebActualizadoPor ?? this.accesoWebActualizadoPor,
      );

  factory NegocioResumen.desdeMapa(String uid, Map<String, dynamic> m) =>
      NegocioResumen(
        uid: uid,
        nombre: m['nombre'] as String? ?? '',
        correo: m['correo'] as String? ?? '',
        telefono: m['telefono'] as String? ?? '',
        estado: m['estado'] as String? ?? 'activo',
        rubro: m['rubro'] as String? ?? '',
        ultimoAcceso: m['ultimoAcceso'] as DateTime?,
        creadoEn: m['creadoEn'] as DateTime?,
        accesoWeb: m['accesoWeb'] == true,
        accesoWebActualizadoEn: m['accesoWebActualizadoEn'] as DateTime?,
        accesoWebActualizadoPor: m['accesoWebActualizadoPor'] is String ? m['accesoWebActualizadoPor'] as String : '',
      );
}
