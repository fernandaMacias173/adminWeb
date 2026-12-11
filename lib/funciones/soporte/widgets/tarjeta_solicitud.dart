// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../../core/tema/colores.dart';
import '../../../core/utilidades/formato.dart';
import '../../../core/widgets/estado_vista.dart';
import '../../../datos/modelos/solicitud_soporte.dart';

/// Estado de la solicitud con ícono y texto.
class InsigniaSoporte extends StatelessWidget {
  const InsigniaSoporte({super.key, required this.estado});

  final String estado;

  @override
  Widget build(BuildContext context) => switch (estado) {
        'respondido' => const Insignia(texto: 'Respondida', icono: Icons.reply, color: ColoresAdmin.lila),
        'cerrado' => const Insignia(texto: 'Cerrada', icono: Icons.task_alt, color: ColoresAdmin.fondo),
        _ => const Insignia(texto: 'Abierta', icono: Icons.mark_email_unread_outlined, color: ColoresAdmin.ambar),
      };
}

/// Prioridad (v2.11): Crítica en Coral con alerta, Media en Ámbar, Baja
/// neutra. Siempre con ícono y texto, no solo color.
class InsigniaPrioridad extends StatelessWidget {
  const InsigniaPrioridad({super.key, required this.prioridad});

  final String prioridad;

  @override
  Widget build(BuildContext context) => switch (prioridad) {
        'critica' => const Insignia(texto: 'Crítica', icono: Icons.warning_amber_rounded, color: ColoresAdmin.coral),
        'baja' => const Insignia(texto: 'Baja', icono: Icons.low_priority, color: ColoresAdmin.fondo),
        _ => const Insignia(texto: 'Media', icono: Icons.flag_outlined, color: ColoresAdmin.ambar),
      };
}

/// Una solicitud de Soporte con su mensaje, la respuesta y las acciones.
class TarjetaSolicitud extends StatelessWidget {
  const TarjetaSolicitud({
    super.key,
    required this.solicitud,
    required this.ocupada,
    required this.alResponder,
    required this.alCerrar,
    this.alVerNegocio,
  });

  final SolicitudSoporte solicitud;
  final bool ocupada;
  final VoidCallback alResponder;
  final VoidCallback alCerrar;

  /// v2.27: abre la ficha del negocio (para generar su código); null si la
  /// solicitud no está enlazada a un negocio registrado.
  final VoidCallback? alVerNegocio;

  @override
  Widget build(BuildContext context) {
    final s = solicitud;
    final cerrada = s.estado == 'cerrado';
    return Panel(
      padding: 20,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    s.nombreNegocio.isEmpty ? 'Negocio sin nombre' : s.nombreNegocio,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  Text(
                    'Enviada el ${Formato.fechaHora(s.creadoEn)} · '
                    '${SolicitudSoporte.categorias[s.categoria] ?? s.categoria}',
                    style: const TextStyle(fontSize: 13),
                  ),
                ],
              ),
            ),
          ]),
          const SizedBox(height: 10),
          Wrap(spacing: 8, runSpacing: 8, children: [
            InsigniaPrioridad(key: Key('prioridad-${s.id}'), prioridad: s.prioridad),
            if (s.preLogin)
              Insignia(
                key: Key('prelogin-${s.id}'),
                texto: 'Sin acceso (pre-login)',
                icono: Icons.lock_outline,
                color: ColoresAdmin.lila,
              ),
            if (s.recuperacionWhatsapp)
              Insignia(
                key: Key('whatsapp-${s.id}'),
                texto: 'Recuperación por WhatsApp',
                icono: Icons.key_outlined,
                color: ColoresAdmin.lila,
              ),
            // v2.27: reporte técnico de la app con su tipo.
            if (s.esTecnico && s.subtipo.isNotEmpty)
              Insignia(
                key: Key('subtipo-${s.id}'),
                texto: SolicitudSoporte.subtipos[s.subtipo] ?? 'Problema técnico',
                icono: switch (s.subtipo) {
                  'sincronizacion' => Icons.sync_problem,
                  'almacenamiento' => Icons.sd_storage_outlined,
                  'red' => Icons.wifi_off,
                  _ => Icons.build_outlined,
                },
                color: ColoresAdmin.fondo,
              ),
            InsigniaSoporte(estado: s.estado),
          ]),
          if (s.correoContacto.isNotEmpty || s.telefonoContacto.isNotEmpty) ...[
            const SizedBox(height: 12),
            Wrap(spacing: 20, runSpacing: 6, children: [
              if (s.telefonoContacto.isNotEmpty)
                _Contacto(clave: 'telefono-${s.id}', icono: Icons.phone_outlined, texto: s.telefonoContacto),
              if (s.correoContacto.isNotEmpty)
                _Contacto(clave: 'correo-${s.id}', icono: Icons.alternate_email, texto: s.correoContacto),
            ]),
          ],
          const SizedBox(height: 14),
          SelectableText(s.mensaje, style: const TextStyle(fontSize: 15, height: 1.5)),
          if (s.respuesta.isNotEmpty) ...[
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: ColoresAdmin.fondo,
                borderRadius: BorderRadius.circular(12),
                border: const Border(left: BorderSide(color: ColoresAdmin.lila, width: 4)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Respondiste el ${Formato.fechaHora(s.respondidoEn)}',
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 4),
                  SelectableText(s.respuesta, key: Key('respuesta-${s.id}')),
                ],
              ),
            ),
          ],
          if (!cerrada) ...[
            const SizedBox(height: 16),
            if (ocupada)
              const Align(
                alignment: Alignment.centerRight,
                child: SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2.5)),
              )
            else
              Wrap(
                alignment: WrapAlignment.end,
                spacing: 12,
                runSpacing: 8,
                children: [
                  if (alVerNegocio != null)
                    OutlinedButton.icon(
                      key: Key('ficha-${s.id}'),
                      onPressed: alVerNegocio,
                      icon: const Icon(Icons.storefront_outlined),
                      label: Text(s.recuperacionWhatsapp ? 'Abrir ficha y generar código' : 'Ver ficha del negocio'),
                    ),
                  OutlinedButton.icon(
                    key: Key('cerrar-${s.id}'),
                    onPressed: alCerrar,
                    icon: const Icon(Icons.task_alt),
                    label: const Text('Cerrar solicitud'),
                  ),
                  FilledButton.icon(
                    key: Key('responder-${s.id}'),
                    onPressed: alResponder,
                    icon: const Icon(Icons.reply),
                    label: Text(s.respuesta.isEmpty ? 'Responder' : 'Responder de nuevo'),
                  ),
                ],
              ),
          ],
        ],
      ),
    );
  }
}

/// Dato de contacto seleccionable (para copiarlo a WhatsApp o al correo).
class _Contacto extends StatelessWidget {
  const _Contacto({required this.clave, required this.icono, required this.texto});

  final String clave;
  final IconData icono;
  final String texto;

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icono, size: 18, color: ColoresAdmin.azulNoche),
          const SizedBox(width: 6),
          Flexible(
            child: SelectableText(
              texto,
              key: Key(clave),
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      );
}

/// Pide el texto de la respuesta. Devuelve null si se cancela.
Future<String?> pedirRespuesta(BuildContext context, SolicitudSoporte s) =>
    showDialog<String>(context: context, builder: (_) => _DialogoRespuesta(solicitud: s));

/// El diálogo es dueño de su controlador: se libera al desmontarse, después
/// de la animación de cierre.
class _DialogoRespuesta extends StatefulWidget {
  const _DialogoRespuesta({required this.solicitud});

  final SolicitudSoporte solicitud;

  @override
  State<_DialogoRespuesta> createState() => _DialogoRespuestaState();
}

class _DialogoRespuestaState extends State<_DialogoRespuesta> {
  final _texto = TextEditingController();
  final _form = GlobalKey<FormState>();

  @override
  void dispose() {
    _texto.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final nombre = widget.solicitud.nombreNegocio;
    return AlertDialog(
      title: Text('Responder a ${nombre.isEmpty ? 'este negocio' : nombre}'),
      content: SizedBox(
        width: 480,
        child: Form(
          key: _form,
          child: TextFormField(
            key: const Key('texto-respuesta'),
            controller: _texto,
            autofocus: true,
            minLines: 4,
            maxLines: 8,
            maxLength: 1000,
            decoration: const InputDecoration(hintText: 'Escribe la respuesta para el negocio'),
            validator: (v) => (v ?? '').trim().isEmpty ? 'Escribe una respuesta.' : null,
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
        FilledButton(
          key: const Key('enviar-respuesta'),
          onPressed: () {
            if (_form.currentState!.validate()) Navigator.pop(context, _texto.text.trim());
          },
          child: const Text('Enviar respuesta'),
        ),
      ],
    );
  }
}
