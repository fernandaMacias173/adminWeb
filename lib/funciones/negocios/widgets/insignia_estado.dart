// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../../core/tema/colores.dart';
import '../../../core/widgets/estado_vista.dart';

/// Estado del negocio con ícono y texto (Menta activo, Coral suspendido).
class InsigniaEstado extends StatelessWidget {
  const InsigniaEstado({super.key, required this.estado});

  final String estado;

  @override
  Widget build(BuildContext context) => estado == 'activo'
      ? const Insignia(texto: 'Activo', icono: Icons.check_circle, color: ColoresAdmin.menta)
      : const Insignia(texto: 'Suspendido', icono: Icons.block, color: ColoresAdmin.coral);
}
