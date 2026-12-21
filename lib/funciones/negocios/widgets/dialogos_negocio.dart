// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../../core/tema/colores.dart';
import '../../../core/utilidades/formato.dart';
import '../../../datos/modelos/negocio_resumen.dart';
import 'acceso_web_negocio.dart';
import 'insignia_estado.dart';
import 'soporte_remoto_negocio.dart';

/// Confirmación antes de suspender o activar (F9.2). Devuelve true si acepta.
Future<bool> confirmarCambioEstado(BuildContext context, NegocioResumen n) async {
  final suspender = n.activo;
  final nombre = n.nombre.isEmpty ? 'este negocio' : n.nombre;
  final ok = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      icon: Icon(
        suspender ? Icons.block : Icons.check_circle_outline,
        color: ColoresAdmin.azulNoche,
      ),
      title: Text(suspender ? '¿Suspender $nombre?' : '¿Activar $nombre?'),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Text(
          suspender
              ? 'El negocio dejará de ver y guardar sus datos en la app móvil '
                  'en cuanto confirmes. Sus datos no se borran y puedes '
                  'activarlo de nuevo cuando quieras.'
              : 'El negocio volverá a usar la app móvil con todos sus datos.',
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancelar')),
        FilledButton(
          key: const Key('confirmar-estado'),
          onPressed: () => Navigator.pop(c, true),
          child: Text(suspender ? 'Suspender' : 'Activar'),
        ),
      ],
    ),
  );
  return ok == true;
}

/// Ficha de solo lectura del documento principal (F9.2), con el acceso web
/// (v2.30) y el bloque de soporte técnico remoto (v2.27).
Future<void> mostrarFichaNegocio(BuildContext context, NegocioResumen n) =>
    showDialog<void>(
      context: context,
      builder: (c) => AlertDialog(
        title: Row(children: [
          Expanded(child: Text(n.nombre.isEmpty ? 'Sin nombre' : n.nombre)),
          InsigniaEstado(estado: n.estado),
        ]),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: SingleChildScrollView(child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _Dato('Correo del propietario', n.correo),
              _Dato('Teléfono', n.telefono),
              _Dato('Rubro', n.rubro.isEmpty ? 'Sin rubro' : n.rubro),
              _Dato('Registrado el', Formato.fecha(n.creadoEn)),
              _Dato('Último acceso', Formato.fechaHora(n.ultimoAcceso)),
              const SizedBox(height: 8),
              const Text(
                'Por privacidad, el panel no muestra clientes, eventos, '
                'catálogo ni finanzas del negocio.',
                style: TextStyle(fontSize: 13),
              ),
              const SizedBox(height: 16),
              BloqueAccesoWeb(uid: n.uid),
              const SizedBox(height: 16),
              BloqueSoporteRemoto(negocio: n),
            ],
          )),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: const Text('Cerrar')),
        ],
      ),
    );

class _Dato extends StatelessWidget {
  const _Dato(this.etiqueta, this.valor);

  final String etiqueta;
  final String valor;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(etiqueta, style: const TextStyle(fontSize: 13)),
            const SizedBox(height: 2),
            SelectableText(
              valor.isEmpty ? '—' : valor,
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
            ),
          ],
        ),
      );
}
