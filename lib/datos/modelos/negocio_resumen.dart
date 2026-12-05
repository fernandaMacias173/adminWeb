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

  bool get activo => estado == 'activo';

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
      );
}
