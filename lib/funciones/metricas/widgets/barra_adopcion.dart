// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../../core/tema/colores.dart';
import '../../../core/widgets/estado_vista.dart';
import '../../../logica/metricas.dart';

/// Registrados en grande y una sola barra proporcional: activos (Menta) frente
/// a suspendidos (Coral). Cada tramo lleva ícono, número y porcentaje.
class BarraAdopcion extends StatelessWidget {
  const BarraAdopcion({super.key, required this.metricas});

  final MetricasAdopcion metricas;

  @override
  Widget build(BuildContext context) {
    final m = metricas;
    final pctActivos = (m.proporcionActivos * 100).round();
    return Panel(
      padding: 28,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text.rich(
            key: const Key('metrica-registrados'),
            TextSpan(children: [
              TextSpan(
                text: '${m.registrados}',
                style: const TextStyle(fontSize: 56, fontWeight: FontWeight.w700, height: 1),
              ),
              TextSpan(
                text: m.registrados == 1 ? '  negocio registrado' : '  negocios registrados',
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w500),
              ),
            ]),
          ),
          const SizedBox(height: 24),
          Semantics(
            label: '${m.activos} activos y ${m.suspendidos} suspendidos',
            child: ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: SizedBox(
                height: 18,
                child: Row(children: [
                  if (m.activos > 0)
                    Expanded(flex: m.activos, child: const ColoredBox(color: ColoresAdmin.menta)),
                  if (m.activos > 0 && m.suspendidos > 0) const SizedBox(width: 3),
                  if (m.suspendidos > 0)
                    Expanded(flex: m.suspendidos, child: const ColoredBox(color: ColoresAdmin.coral)),
                ]),
              ),
            ),
          ),
          const SizedBox(height: 18),
          Wrap(
            spacing: 32,
            runSpacing: 12,
            children: [
              _Dato(
                clave: 'metrica-activos',
                icono: Icons.check_circle,
                color: ColoresAdmin.menta,
                numero: m.activos,
                texto: m.activos == 1 ? 'activo' : 'activos',
                detalle: '$pctActivos %',
              ),
              _Dato(
                clave: 'metrica-suspendidos',
                icono: Icons.block,
                color: ColoresAdmin.coral,
                numero: m.suspendidos,
                texto: m.suspendidos == 1 ? 'suspendido' : 'suspendidos',
                detalle: '${100 - pctActivos} %',
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Dato extends StatelessWidget {
  const _Dato({
    required this.clave,
    required this.icono,
    required this.color,
    required this.numero,
    required this.texto,
    required this.detalle,
  });

  final String clave;
  final IconData icono;
  final Color color;
  final int numero;
  final String texto;
  final String detalle;

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            child: Icon(icono, size: 16, color: ColoresAdmin.azulNoche),
          ),
          const SizedBox(width: 10),
          Flexible(
            child: Text(
              '$numero $texto',
              key: Key(clave),
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
          ),
          const SizedBox(width: 8),
          Text(detalle),
        ],
      );
}
