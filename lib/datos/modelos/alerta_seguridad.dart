/// Alerta de intentos fallidos de acceso: `AlertasSeguridad/{id}` (DERCAS 22.1, v2.21).
class AlertaSeguridad {
  const AlertaSeguridad({
    required this.id,
    required this.correo,
    required this.tipoAcceso,
    required this.estado,
    this.reportes = 1,
    this.creadaEn,
    this.atendidaEn,
  });

  final String id;

  /// Correo escrito en el intento; vacío cuando ya se atendió (LOPDP).
  final String correo;

  /// `app_dueno_negocio` o `panel_admin`.
  final String tipoAcceso;

  /// `pendiente` o `atendida`.
  final String estado;

  /// Bloqueos agrupados en la misma ventana de 15 minutos.
  final int reportes;
  final DateTime? creadaEn;
  final DateTime? atendidaEn;

  bool get pendiente => estado == 'pendiente';

  String get tipoTexto => tipoAcceso == 'panel_admin' ? 'Panel de administración' : 'App del dueño de negocio';

  factory AlertaSeguridad.desdeMapa(String id, Map<String, dynamic> m) => AlertaSeguridad(
        id: id,
        correo: m['correo'] as String? ?? '',
        tipoAcceso: m['tipoAcceso'] as String? ?? '',
        estado: m['estado'] as String? ?? 'pendiente',
        reportes: (m['reportes'] as num?)?.toInt() ?? 1,
        creadaEn: m['creadaEn'] as DateTime?,
        atendidaEn: m['atendidaEn'] as DateTime?,
      );
}
