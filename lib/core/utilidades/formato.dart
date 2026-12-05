/// Fechas en hora de Ecuador (UTC-5, DERCAS 3) y textos para búsquedas.
class Formato {
  Formato._();

  static DateTime _ecuador(DateTime fecha) =>
      fecha.toUtc().subtract(const Duration(hours: 5));

  static String _dos(int n) => n.toString().padLeft(2, '0');

  /// `04/12/2026`, o `—` si no hay fecha.
  static String fecha(DateTime? fecha) {
    if (fecha == null) return '—';
    final d = _ecuador(fecha);
    return '${_dos(d.day)}/${_dos(d.month)}/${d.year}';
  }

  /// `04/12/2026 22:15`, o `—` si no hay fecha.
  static String fechaHora(DateTime? fecha) {
    if (fecha == null) return '—';
    final d = _ecuador(fecha);
    return '${Formato.fecha(fecha)} ${_dos(d.hour)}:${_dos(d.minute)}';
  }

  /// Minúsculas sin tildes para buscar "Pastelería" escribiendo "pasteleria".
  static String normalizar(String texto) {
    const con = 'áéíóúüñÁÉÍÓÚÜÑ';
    const sin = 'aeiouunaeiouun';
    final buffer = StringBuffer();
    for (final c in texto.trim().toLowerCase().split('')) {
      final i = con.indexOf(c);
      buffer.write(i >= 0 ? sin[i] : c);
    }
    return buffer.toString();
  }
}
