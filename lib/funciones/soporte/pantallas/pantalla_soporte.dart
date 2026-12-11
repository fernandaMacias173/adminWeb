// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utilidades/errores.dart';
import '../../../core/widgets/estado_vista.dart';
import '../../../datos/modelos/solicitud_soporte.dart';
import '../../../datos/repositorios/negocios_repositorio.dart';
import '../../../datos/repositorios/soporte_repositorio.dart';
import '../../negocios/widgets/dialogos_negocio.dart';
import '../../../logica/filtros.dart';
import '../widgets/tarjeta_solicitud.dart';

/// Bandeja de Soporte (F9.4): filtrar por estado, responder (pasa a
/// `respondido` con `respuesta` y `respondidoEn`) y cerrar manualmente.
class PantallaSoporte extends ConsumerStatefulWidget {
  const PantallaSoporte({super.key});

  @override
  ConsumerState<PantallaSoporte> createState() => _PantallaSoporteState();
}

class _PantallaSoporteState extends ConsumerState<PantallaSoporte> {
  String? _estado = 'abierto';
  String? _prioridad;
  bool _soloTecnicos = false;
  final _ocupadas = <String>{};

  Future<void> _ejecutar(String id, Future<void> Function() accion, String exito) async {
    setState(() => _ocupadas.add(id));
    try {
      await accion();
      if (mounted) mostrarAviso(context, exito);
    } catch (e) {
      if (mounted) mostrarAviso(context, 'No se pudo guardar. ${ErroresAdmin.mensaje(e)}');
    } finally {
      if (mounted) setState(() => _ocupadas.remove(id));
    }
  }

  Future<void> _responder(SolicitudSoporte s) async {
    final texto = await pedirRespuesta(context, s);
    if (texto == null || !mounted) return;
    await _ejecutar(s.id, () => ref.read(proveedorSoporte).responder(s.id, texto), 'Respuesta enviada.');
  }

  Future<void> _cerrar(SolicitudSoporte s) =>
      _ejecutar(s.id, () => ref.read(proveedorSoporte).cerrar(s.id), 'Solicitud cerrada.');

  @override
  Widget build(BuildContext context) {
    final lista = ref.watch(proveedorListaSoporte);
    // v2.27: solo el documento principal (como la pestaña Negocios), para
    // abrir la ficha desde una solicitud enlazada.
    final negocios = {for (final n in ref.watch(proveedorListaNegocios).value ?? const []) n.uid: n};
    return lista.when(
      loading: () => const VistaCargando(texto: 'Cargando solicitudes…'),
      error: (e, _) => VistaMensaje(
        icono: Icons.cloud_off,
        titulo: 'No pudimos cargar las solicitudes',
        texto: ErroresAdmin.mensaje(e),
        esError: true,
        accion: () => ref.invalidate(proveedorListaSoporte),
      ),
      data: (todas) {
        final conteo = Filtros.conteoSoporte(todas);
        final visibles = Filtros.soporte(todas, estado: _estado, prioridad: _prioridad, soloTecnicos: _soloTecnicos);
        // Conteo por emergencia dentro del estado y el tipo elegidos.
        final delEstado = Filtros.soporte(todas, estado: _estado, soloTecnicos: _soloTecnicos);
        final tecnicos = Filtros.soporte(todas, estado: _estado, soloTecnicos: true).length;
        final porPrioridad = Filtros.conteoPrioridad(delEstado);
        final emergencias = <(String?, String)>[
          (null, 'Todas (${delEstado.length})'),
          for (final MapEntry(key: p, value: texto) in SolicitudSoporte.prioridades.entries)
            (p, '$texto (${porPrioridad[p]})'),
        ];
        final filtros = <(String?, String)>[
          ('abierto', 'Abiertas (${conteo['abierto']})'),
          ('respondido', 'Respondidas (${conteo['respondido']})'),
          ('cerrado', 'Cerradas (${conteo['cerrado']})'),
          (null, 'Todas (${todas.length})'),
        ];
        return Contenido(children: [
          const Encabezado(
            titulo: 'Soporte',
            texto: 'Consultas y reportes técnicos (sincronización, almacenamiento o red) que los negocios '
                'envían desde la app móvil, también sin iniciar sesión.',
          ),
          Wrap(spacing: 10, runSpacing: 10, children: [
            for (final (valor, texto) in filtros)
              ChoiceChip(
                key: Key('soporte-${valor ?? 'todas'}'),
                label: Text(texto),
                selected: _estado == valor,
                onSelected: (_) => setState(() => _estado = valor),
              ),
          ]),
          const SizedBox(height: 12),
          Wrap(spacing: 10, runSpacing: 10, crossAxisAlignment: WrapCrossAlignment.center, children: [
            const Text('Tipo:', style: TextStyle(fontWeight: FontWeight.w600)),
            ChoiceChip(
              key: const Key('tipo-todas'),
              label: const Text('Todas'),
              selected: !_soloTecnicos,
              onSelected: (_) => setState(() => _soloTecnicos = false),
            ),
            ChoiceChip(
              key: const Key('tipo-tecnicos'),
              avatar: const Icon(Icons.build_outlined, size: 18),
              label: Text('Reportes técnicos ($tecnicos)'),
              selected: _soloTecnicos,
              onSelected: (_) => setState(() => _soloTecnicos = true),
            ),
          ]),
          const SizedBox(height: 12),
          Wrap(spacing: 10, runSpacing: 10, crossAxisAlignment: WrapCrossAlignment.center, children: [
            const Text('Emergencia:', style: TextStyle(fontWeight: FontWeight.w600)),
            for (final (valor, texto) in emergencias)
              ChoiceChip(
                key: Key('emergencia-${valor ?? 'todas'}'),
                avatar: valor == 'critica' ? const Icon(Icons.warning_amber_rounded, size: 18) : null,
                label: Text(texto),
                selected: _prioridad == valor,
                onSelected: (_) => setState(() => _prioridad = valor),
              ),
          ]),
          const SizedBox(height: 20),
          if (visibles.isEmpty)
            Panel(
              child: VistaMensaje(
                icono: Icons.inbox_outlined,
                titulo: _estado == 'abierto' ? 'No hay solicitudes pendientes' : 'No hay solicitudes aquí',
                texto: _estado == 'abierto'
                    ? 'Todas las consultas están atendidas.'
                    : 'Cambia el filtro para ver otras solicitudes.',
              ),
            )
          else
            for (final s in visibles)
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: TarjetaSolicitud(
                  key: Key('solicitud-${s.id}'),
                  solicitud: s,
                  ocupada: _ocupadas.contains(s.id),
                  alResponder: () => _responder(s),
                  alCerrar: () => _cerrar(s),
                  alVerNegocio: negocios[s.negocioId] == null
                      ? null
                      : () => mostrarFichaNegocio(context, negocios[s.negocioId]!),
                ),
              ),
        ]);
      },
    );
  }
}
