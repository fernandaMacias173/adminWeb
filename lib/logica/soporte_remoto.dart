/// Soporte técnico remoto (DERCAS v2.27): textos y enlaces puros, sin
/// Flutter ni Firebase, para probarlos con pruebas unitarias.
class SoporteRemotoTextos {
  SoporteRemotoTextos._();

  /// Número para `wa.me` (solo dígitos, con código de país). Los celulares
  /// de Ecuador que empiezan por 0 (`0991234567`) pasan a `593991234567`.
  /// Devuelve null si no parece un teléfono.
  static String? numeroWhatsapp(String telefono) {
    var d = telefono.replaceAll(RegExp(r'\D'), '');
    if (d.startsWith('00')) d = d.substring(2);
    if (d.length == 10 && d.startsWith('0')) d = '593${d.substring(1)}';
    return d.length >= 8 && d.length <= 15 ? d : null;
  }

  static Uri? enlaceWhatsapp(String telefono, String mensaje) {
    final n = numeroWhatsapp(telefono);
    return n == null ? null : Uri.https('wa.me', '/$n', {'text': mensaje});
  }

  static String _saludo(String negocio) => negocio.trim().isEmpty ? 'Hola' : 'Hola, ${negocio.trim()}';

  static String contacto(String negocio) =>
      '${_saludo(negocio)}. Te escribe el equipo de soporte de EventaFlex. '
      '¿En qué podemos ayudarte con tu cuenta?';

  /// Mensaje con el código de recuperación. No incluye ninguna contraseña:
  /// el dueño elige la suya en la app.
  static String codigo(String negocio, String codigo, String vence) =>
      '${_saludo(negocio)}. Te escribe soporte de EventaFlex.\n'
      'Tu código para recuperar el acceso es: $codigo\n'
      'Vence a las $vence y sirve una sola vez.\n'
      'En la app toca "Tengo un código de soporte", escribe tu correo, este código '
      'y la contraseña nueva que tú elijas. Nadie de soporte conocerá tu contraseña.';

  static String desbloqueo(String negocio) =>
      '${_saludo(negocio)}. Ya desbloqueamos tu acceso a EventaFlex. '
      'En la pantalla de ingreso toca "Ya me desbloquearon" y vuelve a intentarlo.';

  static String? validarCorreo(String? v) {
    final t = (v ?? '').trim();
    if (t.isEmpty) return 'Escribe el correo nuevo.';
    if (t.length > 100) return 'Máximo 100 caracteres.';
    if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(t)) {
      return 'Revisa el correo: debe tener un formato como nombre@dominio.com.';
    }
    return null;
  }
}
