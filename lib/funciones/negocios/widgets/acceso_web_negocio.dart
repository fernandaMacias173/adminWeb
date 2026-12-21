// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/tema/colores.dart';
import '../../../core/utilidades/errores.dart';
import '../../../core/utilidades/formato.dart';
import '../../../core/widgets/estado_vista.dart';
import '../../../datos/modelos/negocio_resumen.dart';
import '../../../datos/repositorios/negocios_repositorio.dart';

/// Bloque "Acceso web" de la ficha del negocio (DERCAS 5.1 y 7.2, v2.30).
/// Lee el negocio en vivo, así el estado cambia en cuanto se guarda.
class BloqueAccesoWeb extends ConsumerStatefulWidget {
  const BloqueAccesoWeb({super.key, required this.uid});

  final String uid;

  @override
  ConsumerState<BloqueAccesoWeb> createState() => _BloqueAccesoWebState();
}

class _BloqueAccesoWebState extends ConsumerState<BloqueAccesoWeb> {
  bool _ocupado = false;

  Future<void> _cambiar(NegocioResumen n) async {
    final activar = !n.accesoWeb;
    if (!await confirmarCambioAccesoWeb(context, n) || !mounted) return;
    setState(() => _ocupado = true);
    final nombre = n.nombre.isEmpty ? 'El negocio' : n.nombre;
    try {
      await ref.read(proveedorNegocios).cambiarAccesoWeb(n.uid, activar);
      if (mounted) mostrarAviso(context, activar ? '$nombre ya tiene acceso web.' : '$nombre ya no tiene acceso web.');
    } catch (e) {
      if (mounted) mostrarAviso(context, 'No se pudo cambiar el acceso web. ${ErroresAdmin.mensaje(e)}');
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final lista = ref.watch(proveedorListaNegocios).value;
    final n = lista?.where((x) => x.uid == widget.uid).firstOrNull;
    if (n == null) return const SizedBox.shrink();
    final textos = Theme.of(context).textTheme;
    final yo = ref.watch(proveedorUidAdmin)();
    final quien = n.accesoWebActualizadoPor.isEmpty
        ? ''
        : n.accesoWebActualizadoPor == yo
            ? ' por ti'
            : ' por otro superadministrador (${n.accesoWebActualizadoPor})';
    return Container(
      key: const Key('bloque-acceso-web'),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        border: Border.all(color: ColoresAdmin.lila),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 10,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text('Acceso web', style: textos.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
              n.accesoWeb
                  ? const Insignia(key: Key('acceso-web-activo'), texto: 'Activo', icono: Icons.computer, color: ColoresAdmin.menta)
                  : const Insignia(key: Key('acceso-web-inactivo'), texto: 'Sin acceso', icono: Icons.desktop_access_disabled, color: ColoresAdmin.fondo),
            ],
          ),
          const SizedBox(height: 6),
          const Text(
            'Función de pago: permite usar EventaFlex desde la computadora con la misma cuenta del teléfono.',
            style: TextStyle(fontSize: 13),
          ),
          const SizedBox(height: 6),
          Text(
            n.accesoWebActualizadoEn == null
                ? 'Nunca se ha cambiado.'
                : 'Último cambio: ${Formato.fechaHora(n.accesoWebActualizadoEn)}$quien.',
            key: const Key('acceso-web-auditoria'),
            style: const TextStyle(fontSize: 13),
          ),
          if (!n.activo && n.accesoWeb) ...[
            const SizedBox(height: 6),
            const Text(
              'El negocio está suspendido: no puede entrar a la web hasta que lo actives.',
              key: Key('acceso-web-suspendido'),
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            ),
          ],
          const SizedBox(height: 12),
          _ocupado
              ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2.5))
              : n.accesoWeb
                  ? OutlinedButton.icon(
                      key: const Key('cambiar-acceso-web'),
                      onPressed: () => _cambiar(n),
                      icon: const Icon(Icons.desktop_access_disabled),
                      label: const Text('Quitar acceso web'),
                    )
                  : FilledButton.icon(
                      key: const Key('cambiar-acceso-web'),
                      onPressed: () => _cambiar(n),
                      icon: const Icon(Icons.computer),
                      label: const Text('Activar acceso web'),
                    ),
        ],
      ),
    );
  }
}

/// Confirmación antes de activar o quitar el acceso web. Devuelve true si acepta.
Future<bool> confirmarCambioAccesoWeb(BuildContext context, NegocioResumen n) async {
  final activar = !n.accesoWeb;
  final nombre = n.nombre.isEmpty ? 'este negocio' : n.nombre;
  final ok = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      icon: Icon(activar ? Icons.computer : Icons.desktop_access_disabled, color: ColoresAdmin.azulNoche),
      title: Text(activar ? '¿Activar el acceso web de $nombre?' : '¿Quitar el acceso web de $nombre?'),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Text(
          activar
              ? 'Podrá entrar a EventaFlex desde la computadora con su misma cuenta. '
                  'Es una función de pago: actívala solo si ya está acordado el pago. '
                  'Quedará registrado que lo hiciste tú y cuándo.'
              : 'Si tiene la web abierta, dejará de ver sus datos en ese momento. '
                  'La app del teléfono sigue igual y no se borra ningún dato. '
                  'Quedará registrado que lo hiciste tú y cuándo.',
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancelar')),
        FilledButton(
          key: const Key('confirmar-acceso-web'),
          onPressed: () => Navigator.pop(c, true),
          child: Text(activar ? 'Activar acceso web' : 'Quitar acceso web'),
        ),
      ],
    ),
  );
  return ok == true;
}
