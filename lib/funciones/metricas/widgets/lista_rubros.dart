// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../../core/tema/colores.dart';
import '../../../core/widgets/estado_vista.dart';
import '../../../logica/metricas.dart';

/// Rubros más frecuentes con barras horizontales relativas al mayor.
class ListaRubros extends StatelessWidget {
  const ListaRubros({super.key, required this.metricas, this.maximo = 6});

  final MetricasAdopcion metricas;
  final int maximo;

  @override
  Widget build(BuildContext context) {
    final rubros = metricas.rubros;
    final visibles = rubros.take(maximo).toList();
    final resto = rubros.skip(maximo).fold<int>(0, (s, e) => s + e.value);
    final mayor = visibles.isEmpty ? 1 : visibles.first.value;
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Rubros más frecuentes', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 20),
          for (final (i, r) in visibles.indexed)
            _Fila(
              key: Key('rubro-$i'),
              nombre: r.key,
              valor: r.value,
              proporcion: r.value / mayor,
            ),
          if (resto > 0)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text('Otros rubros: $resto ${resto == 1 ? 'negocio' : 'negocios'}'),
            ),
        ],
      ),
    );
  }
}

class _Fila extends StatelessWidget {
  const _Fila({super.key, required this.nombre, required this.valor, required this.proporcion});

  final String nombre;
  final int valor;
  final double proporcion;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Expanded(child: Text(nombre, overflow: TextOverflow.ellipsis)),
              Text('$valor', style: const TextStyle(fontWeight: FontWeight.w700)),
            ]),
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: proporcion,
                minHeight: 8,
                color: ColoresAdmin.lila,
                backgroundColor: ColoresAdmin.fondo,
              ),
            ),
          ],
        ),
      );
}
