// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/tema/colores.dart';
import '../../../core/utilidades/errores.dart';
import '../../../core/utilidades/formato.dart';
import '../../../core/widgets/estado_vista.dart';
import '../../../datos/modelos/alerta_seguridad.dart';
import '../../../datos/repositorios/alertas_repositorio.dart';
import '../../../datos/servicios/soporte_remoto_servicio.dart';

/// Bandeja de alertas de seguridad (DERCAS v2.21): bloqueos por intentos
/// fallidos en la app o en este panel. Solo el superadmin la ve.
class PantallaAlertas extends ConsumerStatefulWidget {
  const PantallaAlertas({super.key});

  @override
  ConsumerState<PantallaAlertas> createState() => _PantallaAlertasState();
}

class _PantallaAlertasState extends ConsumerState<PantallaAlertas> {
  bool _soloPendientes = true;
  final _ocupadas = <String>{};

  Future<void> _atender(AlertaSeguridad a) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('¿Marcar como atendida?'),
        content: const Text(
          'Por privacidad se borrará el correo de la alerta y quedará registrado que la atendiste.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancelar')),
          FilledButton(
            key: const Key('confirmar-atender'),
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Marcar como atendida'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() => _ocupadas.add(a.id));
    try {
      await ref.read(proveedorAlertas).atender(a.id);
      if (mounted) mostrarAviso(context, 'Alerta marcada como atendida.');
    } catch (e) {
      if (mounted) mostrarAviso(context, 'No se pudo guardar. ${ErroresAdmin.mensaje(e)}');
    } finally {
      if (mounted) setState(() => _ocupadas.remove(a.id));
    }
  }

  /// v2.27: anula el bloqueo del dueño y deja la alerta atendida (sin correo).
  Future<void> _desbloquear(AlertaSeguridad a) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('¿Desbloquear esta cuenta?'),
        content: Text(
          'El dueño de ${a.correo} podrá volver a intentar entrar de inmediato tocando '
          '"Ya me desbloquearon" en la app. Hazlo solo si confirmaste que es él (por ejemplo, '
          'por WhatsApp). La alerta quedará atendida y se borrará su correo.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancelar')),
          FilledButton(
            key: const Key('confirmar-desbloquear'),
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Desbloquear'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() => _ocupadas.add(a.id));
    try {
      await ref.read(proveedorSoporteRemoto).desbloquearAlerta(a.id);
      if (mounted) mostrarAviso(context, 'Cuenta desbloqueada y alerta atendida.');
    } on ErrorSoporteRemoto catch (e) {
      if (mounted) mostrarAviso(context, e.mensaje);
    } catch (e) {
      if (mounted) mostrarAviso(context, 'No se pudo desbloquear. Inténtalo de nuevo.');
    } finally {
      if (mounted) setState(() => _ocupadas.remove(a.id));
    }
  }

  @override
  Widget build(BuildContext context) => ref.watch(proveedorListaAlertas).when(
        loading: () => const VistaCargando(texto: 'Cargando alertas…'),
        error: (e, _) => VistaMensaje(
          icono: Icons.cloud_off,
          titulo: 'No pudimos cargar las alertas',
          texto: ErroresAdmin.mensaje(e),
          esError: true,
          accion: () => ref.invalidate(proveedorListaAlertas),
        ),
        data: (todas) {
          final pendientes = todas.where((a) => a.pendiente).length;
          final visibles = _soloPendientes ? todas.where((a) => a.pendiente).toList() : todas;
          return Contenido(children: [
            const Encabezado(
              titulo: 'Seguridad',
              texto: 'Bloqueos por 5 intentos fallidos de inicio de sesión, en la app o en este panel. '
                  'Si no reconoces el correo, revisa la cuenta y considera suspenderla o cambiar tu contraseña.',
            ),
            Wrap(spacing: 10, runSpacing: 10, children: [
              ChoiceChip(
                key: const Key('alertas-pendientes'),
                label: Text('Pendientes ($pendientes)'),
                selected: _soloPendientes,
                onSelected: (_) => setState(() => _soloPendientes = true),
              ),
              ChoiceChip(
                key: const Key('alertas-todas'),
                label: Text('Todas (${todas.length})'),
                selected: !_soloPendientes,
                onSelected: (_) => setState(() => _soloPendientes = false),
              ),
            ]),
            const SizedBox(height: 20),
            if (visibles.isEmpty)
              Panel(
                child: VistaMensaje(
                  icono: Icons.verified_user_outlined,
                  titulo: _soloPendientes ? 'Sin alertas pendientes' : 'Aún no hay alertas',
                  texto: 'Cuando alguien quede bloqueado por intentos fallidos lo verás aquí.',
                ),
              )
            else
              for (final a in visibles)
                Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: _TarjetaAlerta(
                    key: Key('alerta-${a.id}'),
                    alerta: a,
                    ocupada: _ocupadas.contains(a.id),
                    alAtender: () => _atender(a),
                    alDesbloquear: () => _desbloquear(a),
                  ),
                ),
          ]);
        },
      );
}

class _TarjetaAlerta extends StatelessWidget {
  const _TarjetaAlerta({
    super.key,
    required this.alerta,
    required this.ocupada,
    required this.alAtender,
    required this.alDesbloquear,
  });

  final AlertaSeguridad alerta;
  final bool ocupada;
  final VoidCallback alAtender;
  final VoidCallback alDesbloquear;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context).textTheme;
    final a = alerta;
    return Panel(
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 16,
        runSpacing: 12,
        children: [
          Row(mainAxisSize: MainAxisSize.min, children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: a.pendiente ? ColoresAdmin.coral : ColoresAdmin.menta,
                shape: BoxShape.circle,
              ),
              child: Icon(a.pendiente ? Icons.gpp_maybe_outlined : Icons.gpp_good_outlined, color: ColoresAdmin.azulNoche),
            ),
            const SizedBox(width: 14),
            Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
              Text(a.pendiente ? a.correo : 'Correo borrado por privacidad', style: tema.titleMedium),
              const SizedBox(height: 4),
              Text('${a.tipoTexto} · ${Formato.fechaHora(a.creadaEn)}'),
              Text(a.reportes == 1 ? '1 bloqueo' : '${a.reportes} bloqueos en 15 minutos'),
              if (!a.pendiente) Text('Atendida: ${Formato.fechaHora(a.atendidaEn)}'),
            ]),
          ]),
          if (a.pendiente)
            Wrap(spacing: 8, runSpacing: 8, children: [
              // El bloqueo del panel es de este mismo navegador: solo se
              // desbloquea a distancia el de la app del dueño.
              if (a.tipoAcceso == 'app_dueno_negocio')
                FilledButton.icon(
                  key: Key('desbloquear-${a.id}'),
                  onPressed: ocupada ? null : alDesbloquear,
                  icon: const Icon(Icons.lock_open_outlined),
                  label: const Text('Desbloquear cuenta'),
                ),
              OutlinedButton.icon(
                key: Key('atender-${a.id}'),
                onPressed: ocupada ? null : alAtender,
                icon: const Icon(Icons.check),
                label: const Text('Marcar como atendida'),
              ),
            ])
          else
            const Insignia(texto: 'Atendida', icono: Icons.check_circle_outline, color: ColoresAdmin.menta),
        ],
      ),
    );
  }
}
