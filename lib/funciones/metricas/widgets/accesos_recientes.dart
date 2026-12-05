// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../../core/utilidades/formato.dart';
import '../../../core/widgets/estado_vista.dart';
import '../../../datos/modelos/negocio_resumen.dart';
import '../../negocios/widgets/insignia_estado.dart';

/// Último acceso por negocio (DERCAS 7.3), los más recientes primero.
class AccesosRecientes extends StatelessWidget {
  const AccesosRecientes({super.key, required this.negocios, this.verTodos});

  final List<NegocioResumen> negocios;
  final VoidCallback? verTodos;

  @override
  Widget build(BuildContext context) => Panel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Expanded(
                child: Text('Últimos accesos', style: Theme.of(context).textTheme.titleMedium),
              ),
              if (verTodos != null)
                TextButton(onPressed: verTodos, child: const Text('Ver negocios')),
            ]),
            const SizedBox(height: 8),
            for (final n in negocios)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          n.nombre.isEmpty ? 'Sin nombre' : n.nombre,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        Text(Formato.fechaHora(n.ultimoAcceso)),
                      ],
                    ),
                  ),
                  InsigniaEstado(estado: n.estado),
                ]),
              ),
          ],
        ),
      );
}
