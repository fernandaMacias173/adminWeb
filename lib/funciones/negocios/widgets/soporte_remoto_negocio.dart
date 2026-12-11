// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/tema/colores.dart';
import '../../../core/widgets/estado_vista.dart';
import '../../../datos/modelos/negocio_resumen.dart';
import '../../../datos/servicios/soporte_remoto_servicio.dart';
import '../../../logica/soporte_remoto.dart';

/// Bloque "Soporte técnico remoto" de la ficha del negocio (DERCAS v2.27).
/// Todo pasa por el Worker con auditoría; el panel nunca ve contraseñas ni
/// datos de subcolecciones.
class BloqueSoporteRemoto extends ConsumerStatefulWidget {
  const BloqueSoporteRemoto({super.key, required this.negocio});

  final NegocioResumen negocio;

  @override
  ConsumerState<BloqueSoporteRemoto> createState() => _BloqueSoporteRemotoState();
}

class _BloqueSoporteRemotoState extends ConsumerState<BloqueSoporteRemoto> {
  String? _ocupado;

  NegocioResumen get n => widget.negocio;
  SoporteRemoto get _servicio => ref.read(proveedorSoporteRemoto);
  String get _nombre => n.nombre.isEmpty ? 'este negocio' : n.nombre;

  Future<bool> _confirmar(String titulo, String texto, String accion, {Key? clave}) async =>
      await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: Text(titulo),
          content: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 420), child: Text(texto)),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancelar')),
            FilledButton(key: clave ?? const Key('confirmar-soporte'), onPressed: () => Navigator.pop(c, true), child: Text(accion)),
          ],
        ),
      ) ==
      true;

  Future<T?> _ejecutar<T>(String id, Future<T> Function() accion) async {
    setState(() => _ocupado = id);
    try {
      return await accion();
    } on ErrorSoporteRemoto catch (e) {
      if (mounted) mostrarAviso(context, e.mensaje);
    } catch (_) {
      if (mounted) mostrarAviso(context, 'No se pudo completar. Inténtalo de nuevo.');
    } finally {
      if (mounted) setState(() => _ocupado = null);
    }
    return null;
  }

  Future<void> _whatsapp(String mensaje) async {
    final uri = SoporteRemotoTextos.enlaceWhatsapp(n.telefono, mensaje);
    if (uri == null) {
      mostrarAviso(context, 'El negocio no tiene un teléfono válido registrado.');
      return;
    }
    final ok = await ref.read(proveedorAbrirEnlace)(uri);
    if (!ok && mounted) mostrarAviso(context, 'No se pudo abrir WhatsApp.');
  }

  Future<void> _codigo() async {
    final ok = await _confirmar(
      '¿Generar un código de recuperación?',
      'Sirve para que el dueño de $_nombre elija una contraseña nueva desde la app, aunque no '
          'pueda abrir su correo. Vence en 30 minutos y se usa una sola vez. Tú no verás su contraseña. '
          'Si había otro código vigente, deja de servir.',
      'Generar código',
    );
    if (!ok || !mounted) return;
    final c = await _ejecutar('codigo', () => _servicio.generarCodigo(n.uid));
    if (c == null || !mounted) return;
    final hora = '${c.venceEn.hour.toString().padLeft(2, '0')}:${c.venceEn.minute.toString().padLeft(2, '0')}';
    final mensaje = SoporteRemotoTextos.codigo(n.nombre, c.codigo, hora);
    await showDialog<void>(
      context: context,
      builder: (d) => AlertDialog(
        icon: const Icon(Icons.key_outlined, color: ColoresAdmin.azulNoche),
        title: const Text('Código de recuperación'),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
              decoration: BoxDecoration(color: ColoresAdmin.menta, borderRadius: BorderRadius.circular(12)),
              child: SelectableText(
                c.codigo,
                key: const Key('codigo-recuperacion'),
                style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w700, letterSpacing: 4, color: ColoresAdmin.azulNoche),
              ),
            ),
            const SizedBox(height: 14),
            Text('Vence a las $hora y sirve una sola vez. Solo se muestra ahora: '
                'si cierras esta ventana sin enviarlo, genera otro.'),
          ]),
        ),
        actions: [
          TextButton.icon(
            key: const Key('copiar-codigo'),
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: mensaje));
              if (d.mounted) mostrarAviso(d, 'Mensaje con el código copiado.');
            },
            icon: const Icon(Icons.copy),
            label: const Text('Copiar'),
          ),
          FilledButton.icon(
            key: const Key('codigo-whatsapp'),
            onPressed: () => _whatsapp(mensaje),
            icon: const Icon(Icons.chat_outlined),
            label: const Text('Enviar por WhatsApp'),
          ),
          TextButton(onPressed: () => Navigator.pop(d), child: const Text('Cerrar')),
        ],
      ),
    );
  }

  Future<void> _correo() async {
    final nuevo = await showDialog<String>(context: context, builder: (_) => _DialogoCorreo(actual: n.correo));
    if (nuevo == null || !mounted) return;
    final ok = await _ejecutar('correo', () async {
      await _servicio.cambiarCorreo(n.uid, nuevo);
      return true;
    });
    if (ok == true && mounted) mostrarAviso(context, 'Correo actualizado. El dueño ya puede entrar con $nuevo.');
  }

  Future<void> _desbloquear() async {
    final ok = await _confirmar(
      '¿Desbloquear el acceso?',
      'Anula el bloqueo de 15 minutos por intentos fallidos de $_nombre. En la app, el dueño toca '
          '"Ya me desbloquearon" y puede volver a intentarlo de inmediato.',
      'Desbloquear',
    );
    if (!ok || !mounted) return;
    final hecho = await _ejecutar('desbloquear', () async {
      await _servicio.desbloquearNegocio(n.uid);
      return true;
    });
    if (hecho == true && mounted) {
      mostrarAviso(context, 'Acceso desbloqueado.');
      if (SoporteRemotoTextos.numeroWhatsapp(n.telefono) != null) {
        await _whatsapp(SoporteRemotoTextos.desbloqueo(n.nombre));
      }
    }
  }

  Future<void> _resincronizar() async {
    final ok = await _confirmar(
      '¿Pedir re-sincronización?',
      'La app de $_nombre volverá a conectarse con el servidor y, la próxima vez que se abra, '
          'limpiará su caché local y descargará los datos de nuevo. Primero se suben los cambios '
          'pendientes: no se pierde nada de lo guardado.',
      'Enviar orden',
    );
    if (!ok || !mounted) return;
    final hecho = await _ejecutar('resincronizar', () async {
      await _servicio.resincronizar(n.uid);
      return true;
    });
    if (hecho == true && mounted) mostrarAviso(context, 'Orden enviada. Se aplicará cuando la app tenga conexión.');
  }

  @override
  Widget build(BuildContext context) {
    final libre = _ocupado == null;
    final activo = n.activo;
    final conTelefono = SoporteRemotoTextos.numeroWhatsapp(n.telefono) != null;
    Widget boton(String id, IconData icono, String texto, VoidCallback? accion) => OutlinedButton.icon(
          key: Key('soporte-$id'),
          onPressed: libre ? accion : null,
          icon: _ocupado == id
              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
              : Icon(icono),
          label: Text(texto),
        );
    return Container(
      key: const Key('soporte-remoto'),
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: ColoresAdmin.fondo, borderRadius: BorderRadius.circular(12)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Row(children: [
          Icon(Icons.support_agent, color: ColoresAdmin.azulNoche),
          SizedBox(width: 8),
          Text('Soporte técnico remoto', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
        ]),
        const SizedBox(height: 4),
        const Text(
          'Para dueños que no pueden entrar, incluso sin acceso a su correo. Cada acción queda registrada.',
          style: TextStyle(fontSize: 13),
        ),
        if (!activo) ...[
          const SizedBox(height: 8),
          const Text(
            'El negocio está suspendido: actívalo antes de recuperar o desbloquear su acceso.',
            key: Key('soporte-suspendido'),
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
          ),
        ],
        const SizedBox(height: 12),
        Wrap(spacing: 8, runSpacing: 8, children: [
          boton('codigo', Icons.key_outlined, 'Código de recuperación', activo ? _codigo : null),
          boton('correo', Icons.alternate_email, 'Actualizar correo de acceso', _correo),
          boton('desbloquear', Icons.lock_open_outlined, 'Desbloquear acceso', activo ? _desbloquear : null),
          boton('resincronizar', Icons.sync, 'Limpiar caché y re-sincronizar', activo ? _resincronizar : null),
          boton('whatsapp', Icons.chat_outlined, 'Contactar por WhatsApp',
              conTelefono ? () => _whatsapp(SoporteRemotoTextos.contacto(n.nombre)) : null),
        ]),
      ]),
    );
  }
}

/// Diálogo del correo nuevo; dueño de su controlador (se libera al cerrarse).
class _DialogoCorreo extends StatefulWidget {
  const _DialogoCorreo({required this.actual});

  final String actual;

  @override
  State<_DialogoCorreo> createState() => _DialogoCorreoState();
}

class _DialogoCorreoState extends State<_DialogoCorreo> {
  final _control = TextEditingController();
  final _formulario = GlobalKey<FormState>();

  @override
  void dispose() {
    _control.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: const Text('Actualizar correo de acceso'),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Form(
            key: _formulario,
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Correo actual: ${widget.actual.isEmpty ? '—' : widget.actual}'),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('correo-nuevo'),
                controller: _control,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(labelText: 'Correo nuevo'),
                validator: SoporteRemotoTextos.validarCorreo,
              ),
              const SizedBox(height: 12),
              const Text(
                'Úsalo solo si confirmaste la identidad del dueño (por ejemplo, por WhatsApp al teléfono '
                'registrado). Su contraseña no cambia: entrará con el correo nuevo.',
                style: TextStyle(fontSize: 13),
              ),
            ]),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
          FilledButton(
            key: const Key('confirmar-correo'),
            onPressed: () {
              if (_formulario.currentState!.validate()) Navigator.pop(context, _control.text.trim());
            },
            child: const Text('Actualizar correo'),
          ),
        ],
      );
}
