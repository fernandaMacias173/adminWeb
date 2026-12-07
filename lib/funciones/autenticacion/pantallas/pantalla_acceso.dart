import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart' show FirebaseAuthException;
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../core/tema/colores.dart';
import '../../../core/textos.dart';
import '../../../core/utilidades/errores.dart';
import '../../../core/widgets/estado_vista.dart';
import '../../../datos/repositorios/autenticacion_repositorio.dart';
import '../../../datos/servicios/intentos_acceso.dart';
import '../../../logica/intentos_acceso.dart';

/// Inicio de sesión exclusivo del superadministrador (F9.1). Sin registro.
class PantallaAcceso extends ConsumerStatefulWidget {
  const PantallaAcceso({super.key, this.restringido = false, this.alIntentar});

  /// La puerta detectó una cuenta sin `admin: true` y cerró la sesión.
  final bool restringido;
  final VoidCallback? alIntentar;

  @override
  ConsumerState<PantallaAcceso> createState() => _PantallaAccesoState();
}

class _PantallaAccesoState extends ConsumerState<PantallaAcceso> {
  final _form = GlobalKey<FormState>();
  final _correo = TextEditingController();
  final _clave = TextEditingController();
  bool _enviando = false;
  bool _verClave = false;
  String? _error;

  /// Refresca cada segundo el tiempo restante del bloqueo (v2.21).
  Timer? _reloj;

  @override
  void dispose() {
    _reloj?.cancel();
    _correo.dispose();
    _clave.dispose();
    super.dispose();
  }

  String? _validarCorreo(String? v) {
    final t = (v ?? '').trim();
    if (t.isEmpty) return 'Escribe tu correo.';
    if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(t)) {
      return 'El correo no tiene un formato válido.';
    }
    return null;
  }

  void _vigilarBloqueo(bool bloqueado) {
    if (bloqueado && _reloj == null) {
      _reloj = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted) return;
        if (!ref.read(proveedorIntentos.notifier).bloqueado) {
          _reloj?.cancel();
          _reloj = null;
        }
        setState(() {});
      });
    } else if (!bloqueado && _reloj != null) {
      _reloj!.cancel();
      _reloj = null;
    }
  }

  /// Cuenta el fallo y, si quedan pocos intentos, lo avisa.
  Future<String> _fallo(String mensaje, {bool forzar = false}) async {
    final intentos = ref.read(proveedorIntentos.notifier);
    await intentos.registrarFallo(_correo.text, forzar: forzar);
    final quedan = ControlIntentos.quedan(ref.read(proveedorIntentos));
    if (intentos.bloqueado || quedan > 2) return mensaje;
    return '$mensaje Te ${quedan == 1 ? 'queda 1 intento' : 'quedan $quedan intentos'} antes de un bloqueo de 15 minutos.';
  }

  Future<void> _entrar() async {
    widget.alIntentar?.call();
    setState(() => _error = null);
    final intentos = ref.read(proveedorIntentos.notifier);
    if (intentos.bloqueado) return;
    if (!_form.currentState!.validate()) return;
    setState(() => _enviando = true);
    try {
      await ref.read(proveedorAutenticacion).iniciarSesion(_correo.text, _clave.text);
      await intentos.reiniciar();
    } on AccesoRestringido {
      // Una cuenta sin permisos de administración también cuenta como fallo.
      await _fallo(Textos.accesoRestringido);
      if (mounted) setState(() => _error = Textos.accesoRestringido);
    } on FirebaseAuthException catch (e) {
      final mensaje = ControlIntentos.cuentaComoFallo(e.code)
          ? await _fallo(ErroresAdmin.mensaje(e), forzar: e.code == 'too-many-requests')
          : ErroresAdmin.mensaje(e);
      if (mounted) setState(() => _error = mensaje);
    } catch (e) {
      if (mounted) setState(() => _error = ErroresAdmin.mensaje(e));
    } finally {
      if (mounted) setState(() => _enviando = false);
    }
  }

  Future<void> _recuperar() async {
    final error = _validarCorreo(_correo.text);
    if (error != null) {
      setState(() => _error = 'Para recuperar la contraseña, escribe primero tu correo.');
      return;
    }
    try {
      try {
        await ref.read(proveedorAutenticacion).recuperarContrasena(_correo.text);
      } on FirebaseAuthException catch (e) {
        // Mismo mensaje exista o no la cuenta (sin enumeración de correos).
        if (e.code != 'user-not-found') rethrow;
      }
      if (mounted) mostrarAviso(context, Textos.recuperarEnviado);
    } catch (e) {
      if (mounted) mostrarAviso(context, ErroresAdmin.mensaje(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final ancho = MediaQuery.sizeOf(context).width;
    final formulario = _formulario(context);
    return Scaffold(
      body: ancho >= 900
          ? Row(children: [
              const Expanded(flex: 5, child: _Portada()),
              Expanded(flex: 6, child: Center(child: formulario)),
            ])
          : SafeArea(
              child: Center(
                child: SingleChildScrollView(
                  child: Column(children: [
                    const SizedBox(height: 24),
                    SvgPicture.asset('assets/logo/logo_eventaflex.svg', height: 72),
                    formulario,
                  ]),
                ),
              ),
            ),
    );
  }

  Widget _formulario(BuildContext context) {
    final tema = Theme.of(context).textTheme;
    ref.watch(proveedorIntentos);
    final intentos = ref.read(proveedorIntentos.notifier);
    final bloqueado = intentos.bloqueado;
    _vigilarBloqueo(bloqueado);
    final restringido = !bloqueado && (widget.restringido || _error == Textos.accesoRestringido);
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 420),
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Form(
          key: _form,
          child: AutofillGroup(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Inicia sesión', style: tema.headlineMedium),
                const SizedBox(height: 8),
                const Text('Solo para la administración de EventaFlex.'),
                const SizedBox(height: 28),
                if (bloqueado)
                  _Alerta(
                    key: const Key('acceso-bloqueado'),
                    titulo: Textos.accesoBloqueado,
                    texto: 'Podrás intentarlo de nuevo en ${ControlIntentos.textoRestante(intentos.restante)}. '
                        'Si olvidaste tu contraseña, puedes recuperarla.',
                  )
                else if (restringido)
                  const _Alerta(
                    key: Key('acceso-restringido'),
                    titulo: Textos.accesoRestringido,
                    texto: Textos.accesoRestringidoDetalle,
                  )
                else if (_error != null)
                  _Alerta(key: const Key('acceso-error'), titulo: _error!),
                TextFormField(
                  key: const Key('acceso-correo'),
                  controller: _correo,
                  keyboardType: TextInputType.emailAddress,
                  autofillHints: const [AutofillHints.email],
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Correo',
                    prefixIcon: Icon(Icons.alternate_email),
                  ),
                  validator: _validarCorreo,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  key: const Key('acceso-clave'),
                  controller: _clave,
                  obscureText: !_verClave,
                  autofillHints: const [AutofillHints.password],
                  onFieldSubmitted: (_) => _enviando ? null : _entrar(),
                  decoration: InputDecoration(
                    labelText: 'Contraseña',
                    prefixIcon: const Icon(Icons.lock_outline),
                    suffixIcon: IconButton(
                      tooltip: _verClave ? 'Ocultar contraseña' : 'Mostrar contraseña',
                      icon: Icon(_verClave ? Icons.visibility_off : Icons.visibility),
                      onPressed: () => setState(() => _verClave = !_verClave),
                    ),
                  ),
                  validator: (v) => (v ?? '').isEmpty ? 'Escribe tu contraseña.' : null,
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    key: const Key('acceso-recuperar'),
                    onPressed: _enviando ? null : _recuperar,
                    child: const Text('¿Olvidaste tu contraseña?'),
                  ),
                ),
                const SizedBox(height: 8),
                FilledButton(
                  key: const Key('acceso-entrar'),
                  onPressed: _enviando || bloqueado ? null : _entrar,
                  child: _enviando
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: ColoresAdmin.blanco,
                          ),
                        )
                      : const Text('Entrar al panel'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Portada extends StatelessWidget {
  const _Portada();

  @override
  Widget build(BuildContext context) => Container(
        color: ColoresAdmin.azulNoche,
        padding: const EdgeInsets.all(56),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: ColoresAdmin.blanco,
                borderRadius: BorderRadius.circular(24),
              ),
              child: SvgPicture.asset('assets/logo/logo_eventaflex.svg', height: 88),
            ),
            const SizedBox(height: 40),
            const Text(
              'Panel de administración',
              style: TextStyle(
                color: ColoresAdmin.blanco,
                fontSize: 34,
                fontWeight: FontWeight.w700,
                height: 1.15,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Revisa la adopción, activa o suspende negocios y responde las '
              'solicitudes de soporte. Los datos internos de cada negocio '
              'nunca se muestran aquí.',
              style: TextStyle(color: ColoresAdmin.blanco, fontSize: 16, height: 1.55),
            ),
          ],
        ),
      );
}

class _Alerta extends StatelessWidget {
  const _Alerta({super.key, required this.titulo, this.texto});

  final String titulo;
  final String? texto;

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(bottom: 20),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: ColoresAdmin.coral,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.gpp_bad_outlined, color: ColoresAdmin.azulNoche),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(titulo, style: const TextStyle(fontWeight: FontWeight.w700)),
                  if (texto != null) ...[const SizedBox(height: 4), Text(texto!)],
                ],
              ),
            ),
          ],
        ),
      );
}
