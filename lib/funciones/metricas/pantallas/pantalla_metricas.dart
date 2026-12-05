// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utilidades/errores.dart';
import '../../../core/widgets/estado_vista.dart';
import '../../../datos/repositorios/negocios_repositorio.dart';
import '../../../logica/filtros.dart';
import '../../../logica/metricas.dart';
import '../widgets/barra_adopcion.dart';
import '../widgets/lista_rubros.dart';
import '../widgets/accesos_recientes.dart';

/// Métricas de adopción (F9.3, DERCAS 7.3 v2.10): registrados, activos,
/// suspendidos, rubros y último acceso. Sin datos operativos (RN-04).
class PantallaMetricas extends ConsumerWidget {
  const PantallaMetricas({super.key, this.irANegocios});

  final VoidCallback? irANegocios;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lista = ref.watch(proveedorListaNegocios);
    return lista.when(
      loading: () => const VistaCargando(texto: 'Cargando métricas…'),
      error: (e, _) => VistaMensaje(
        icono: Icons.cloud_off,
        titulo: 'No pudimos cargar las métricas',
        texto: ErroresAdmin.mensaje(e),
        esError: true,
        accion: () => ref.invalidate(proveedorListaNegocios),
      ),
      data: (negocios) {
        final m = MetricasAdopcion.calcular(negocios);
        final ancho = MediaQuery.sizeOf(context).width;
        final rubros = ListaRubros(metricas: m);
        final recientes = AccesosRecientes(
          negocios: Filtros.negocios(negocios).take(6).toList(),
          verTodos: irANegocios,
        );
        return Contenido(children: [
          const Encabezado(
            titulo: 'Resumen de la plataforma',
            texto: 'Cuántos negocios usan EventaFlex y en qué rubros.',
          ),
          if (negocios.isEmpty)
            const Panel(
              child: VistaMensaje(
                icono: Icons.storefront_outlined,
                titulo: 'Aún no hay negocios registrados',
                texto: 'Cuando alguien cree su cuenta en la app móvil, aparecerá aquí.',
              ),
            )
          else ...[
            BarraAdopcion(metricas: m),
            const SizedBox(height: 20),
            if (ancho >= 1100)
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(child: rubros),
                    const SizedBox(width: 20),
                    Expanded(child: recientes),
                  ],
                ),
              )
            else ...[
              rubros,
              const SizedBox(height: 20),
              recientes,
            ],
          ],
        ]);
      },
    );
  }
}
