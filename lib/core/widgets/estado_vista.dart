// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../tema/colores.dart';

/// Estados de pantalla diseñados (AGENTS 6.3): cargando, vacío y error.
class VistaCargando extends StatelessWidget {
  const VistaCargando({super.key, this.texto = 'Cargando…'});

  final String texto;

  @override
  Widget build(BuildContext context) => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(color: ColoresAdmin.azulNoche),
            const SizedBox(height: 16),
            Text(texto),
          ],
        ),
      );
}

class VistaMensaje extends StatelessWidget {
  const VistaMensaje({
    super.key,
    required this.icono,
    required this.titulo,
    required this.texto,
    this.accion,
    this.textoAccion,
    this.esError = false,
  });

  final IconData icono;
  final String titulo;
  final String texto;
  final VoidCallback? accion;
  final String? textoAccion;
  final bool esError;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context).textTheme;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: esError ? ColoresAdmin.coral : ColoresAdmin.lila,
                  shape: BoxShape.circle,
                ),
                child: Icon(icono, size: 32, color: ColoresAdmin.azulNoche),
              ),
              const SizedBox(height: 16),
              Text(titulo, style: tema.titleMedium, textAlign: TextAlign.center),
              const SizedBox(height: 8),
              Text(texto, textAlign: TextAlign.center),
              if (accion != null) ...[
                const SizedBox(height: 20),
                OutlinedButton.icon(
                  onPressed: accion,
                  icon: const Icon(Icons.refresh),
                  label: Text(textoAccion ?? 'Reintentar'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Píldora de estado con ícono y texto (nunca solo color, DERCAS 19).
class Insignia extends StatelessWidget {
  const Insignia({
    super.key,
    required this.texto,
    required this.icono,
    required this.color,
  });

  final String texto;
  final IconData icono;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icono, size: 15, color: ColoresAdmin.azulNoche),
            const SizedBox(width: 5),
            Text(
              texto,
              style: const TextStyle(
                color: ColoresAdmin.azulNoche,
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      );
}

/// Superficie blanca con borde suave para agrupar contenido.
class Panel extends StatelessWidget {
  const Panel({super.key, required this.child, this.padding = 24});

  final Widget child;
  final double padding;

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: EdgeInsets.all(padding),
        decoration: BoxDecoration(
          color: ColoresAdmin.blanco,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: ColoresAdmin.azulNoche.withValues(alpha: 0.08)),
        ),
        child: child,
      );
}

void mostrarAviso(BuildContext context, String texto) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(texto)));
}

/// Título de sección con texto de apoyo y acción opcional a la derecha.
class Encabezado extends StatelessWidget {
  const Encabezado({super.key, required this.titulo, this.texto, this.accion});

  final String titulo;
  final String? texto;
  final Widget? accion;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.end,
        spacing: 16,
        runSpacing: 12,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(titulo, style: tema.headlineMedium),
              if (texto != null) ...[const SizedBox(height: 6), Text(texto!)],
            ],
          ),
          ?accion,
        ],
      ),
    );
  }
}

/// Contenido desplazable con ancho máximo legible en escritorio.
class Contenido extends StatelessWidget {
  const Contenido({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final ancho = MediaQuery.sizeOf(context).width;
    final margen = ancho >= 900 ? 40.0 : 16.0;
    return ListView(
      padding: EdgeInsets.symmetric(horizontal: margen, vertical: margen * 0.8),
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1180),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: children,
            ),
          ),
        ),
      ],
    );
  }
}
