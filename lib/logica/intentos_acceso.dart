/// Bloqueo temporal por intentos fallidos de inicio de sesión (DERCAS v2.21, panel de administración).
/// Lógica pura: sin Flutter ni Firebase, para probarla con pruebas unitarias.
///
/// Es una protección local del dispositivo y complementa (no reemplaza) el
/// límite propio de Firebase Auth (`too-many-requests`).
class EstadoIntentos {
  const EstadoIntentos({this.fallidos = 0, this.bloqueoHasta});

  /// Intentos fallidos seguidos desde el último éxito o bloqueo.
  final int fallidos;

  /// Fin del bloqueo (UTC); null si no hay bloqueo.
  final DateTime? bloqueoHasta;
}

class ControlIntentos {
  ControlIntentos._();

  static const maximo = 5;
  static const duracionBloqueo = Duration(minutes: 15);

  /// Códigos de Firebase Auth que cuentan como intento fallido. Los errores
  /// de red u otros no castigan a la persona.
  static const codigosFallo = {'wrong-password', 'invalid-credential', 'user-not-found', 'user-disabled', 'too-many-requests'};

  static bool cuentaComoFallo(String codigo) => codigosFallo.contains(codigo);

  static bool bloqueado(EstadoIntentos e, DateTime ahora) => e.bloqueoHasta != null && ahora.isBefore(e.bloqueoHasta!);

  static Duration restante(EstadoIntentos e, DateTime ahora) =>
      bloqueado(e, ahora) ? e.bloqueoHasta!.difference(ahora) : Duration.zero;

  /// Registra un fallo. Al quinto seguido, o si Firebase ya respondió
  /// `too-many-requests` ([forzar]), empieza un bloqueo de 15 minutos.
  /// Devuelve el nuevo estado y si el bloqueo se activó ahora.
  static (EstadoIntentos, bool) fallo(EstadoIntentos e, DateTime ahora, {bool forzar = false}) {
    if (bloqueado(e, ahora)) return (e, false);
    final fallidos = e.fallidos + 1;
    if (forzar || fallidos >= maximo) {
      return (EstadoIntentos(bloqueoHasta: ahora.add(duracionBloqueo)), true);
    }
    return (EstadoIntentos(fallidos: fallidos), false);
  }

  /// Intentos que quedan antes del bloqueo.
  static int quedan(EstadoIntentos e) => (maximo - e.fallidos).clamp(0, maximo);

  /// "14:05" (minutos:segundos), redondeando hacia arriba el segundo.
  static String textoRestante(Duration d) {
    final segundos = (d.inMilliseconds / 1000).ceil();
    return '${(segundos ~/ 60).toString().padLeft(2, '0')}:${(segundos % 60).toString().padLeft(2, '0')}';
  }
}
