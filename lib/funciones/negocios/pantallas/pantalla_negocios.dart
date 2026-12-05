// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utilidades/errores.dart';
import '../../../core/widgets/estado_vista.dart';
import '../../../datos/modelos/negocio_resumen.dart';
import '../../../datos/repositorios/negocios_repositorio.dart';
import '../../../logica/filtros.dart';
import '../widgets/dialogos_negocio.dart';
import '../widgets/fila_negocio.dart';

/// Gestión de negocios (F9.2): búsqueda, orden por último acceso, ficha de
/// solo lectura y activar/suspender con confirmación (solo cambia `estado`).
class PantallaNegocios extends ConsumerStatefulWidget {
  const PantallaNegocios({super.key});

  @override
  ConsumerState<PantallaNegocios> createState() => _PantallaNegociosState();
}

class _PantallaNegociosState extends ConsumerState<PantallaNegocios> {
  final _busqueda = TextEditingController();
  String? _estado;
  final _ocupados = <String>{};

  @override
  void dispose() {
    _busqueda.dispose();
    super.dispose();
  }

  Future<void> _cambiarEstado(NegocioResumen n) async {
    if (!await confirmarCambioEstado(context, n)) return;
    final nuevo = n.activo ? 'suspendido' : 'activo';
    setState(() => _ocupados.add(n.uid));
    try {
      await ref.read(proveedorNegocios).cambiarEstado(n.uid, nuevo);
      if (mounted) {
        final nombre = n.nombre.isEmpty ? 'El negocio' : n.nombre;
        mostrarAviso(context, nuevo == 'suspendido' ? '$nombre quedó suspendido.' : '$nombre quedó activo.');
      }
    } catch (e) {
      if (mounted) mostrarAviso(context, 'No se pudo cambiar el estado. ${ErroresAdmin.mensaje(e)}');
    } finally {
      if (mounted) setState(() => _ocupados.remove(n.uid));
    }
  }

  @override
  Widget build(BuildContext context) {
    final lista = ref.watch(proveedorListaNegocios);
    final compacta = MediaQuery.sizeOf(context).width < 1000;
    return lista.when(
      loading: () => const VistaCargando(texto: 'Cargando negocios…'),
      error: (e, _) => VistaMensaje(
        icono: Icons.cloud_off,
        titulo: 'No pudimos cargar los negocios',
        texto: ErroresAdmin.mensaje(e),
        esError: true,
        accion: () => ref.invalidate(proveedorListaNegocios),
      ),
      data: (todos) {
        final visibles = Filtros.negocios(todos, texto: _busqueda.text, estado: _estado);
        return Contenido(children: [
          Encabezado(
            titulo: 'Negocios',
            texto: '${todos.length} registrados. Ordenados por último acceso.',
          ),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SizedBox(
                width: (MediaQuery.sizeOf(context).width - 32).clamp(200.0, 360.0),
                child: TextField(
                  key: const Key('buscar-negocio'),
                  controller: _busqueda,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    hintText: 'Buscar por nombre, correo o rubro',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _busqueda.text.isEmpty
                        ? null
                        : IconButton(
                            tooltip: 'Limpiar búsqueda',
                            icon: const Icon(Icons.close),
                            onPressed: () => setState(_busqueda.clear),
                          ),
                  ),
                ),
              ),
              for (final (valor, texto) in const [(null, 'Todos'), ('activo', 'Activos'), ('suspendido', 'Suspendidos')])
                ChoiceChip(
                  key: Key('filtro-${valor ?? 'todos'}'),
                  label: Text(texto),
                  selected: _estado == valor,
                  onSelected: (_) => setState(() => _estado = valor),
                ),
            ],
          ),
          const SizedBox(height: 20),
          Panel(
            padding: 8,
            child: visibles.isEmpty
                ? VistaMensaje(
                    icono: Icons.search_off,
                    titulo: todos.isEmpty ? 'Aún no hay negocios' : 'Sin resultados',
                    texto: todos.isEmpty
                        ? 'Los negocios aparecen aquí cuando se registran en la app móvil.'
                        : 'Prueba con otro nombre, correo o rubro, o cambia el filtro.',
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (!compacta) ...[const SizedBox(height: 12), const CabeceraNegocios(), const Divider(height: 1)],
                      for (final (i, n) in visibles.indexed) ...[
                        if (i > 0) const Divider(height: 1),
                        FilaNegocio(
                          negocio: n,
                          compacta: compacta,
                          ocupado: _ocupados.contains(n.uid),
                          alVer: () => mostrarFichaNegocio(context, n),
                          alCambiarEstado: () => _cambiarEstado(n),
                        ),
                      ],
                    ],
                  ),
          ),
        ]);
      },
    );
  }
}
