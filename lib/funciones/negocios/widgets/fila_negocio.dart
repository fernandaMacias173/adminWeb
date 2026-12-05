// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../../core/utilidades/formato.dart';
import '../../../datos/modelos/negocio_resumen.dart';
import 'insignia_estado.dart';

/// Columnas de la tabla en escritorio: proporción (flex) o ancho fijo.
const columnasNegocio = <(String, int, double?)>[
  ('Negocio', 5, null),
  ('Rubro', 3, null),
  ('Teléfono', 3, null),
  ('Registro', 2, null),
  ('Último acceso', 3, null),
  ('Estado', 0, 130),
  ('', 0, 140),
];

/// Celda con proporción o ancho fijo según [columnasNegocio].
Widget celdaNegocio(int i, Widget hijo) {
  final (_, flex, ancho) = columnasNegocio[i];
  final contenido = Padding(padding: const EdgeInsets.only(right: 12), child: hijo);
  return ancho != null
      ? SizedBox(width: ancho, child: contenido)
      : Expanded(flex: flex, child: contenido);
}

/// Cabecera de la tabla de negocios.
class CabeceraNegocios extends StatelessWidget {
  const CabeceraNegocios({super.key});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
        child: Row(children: [
          for (final (i, (titulo, _, _)) in columnasNegocio.indexed)
            celdaNegocio(
              i,
              Text(titulo, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
            ),
        ]),
      );
}

/// Fila (escritorio) o tarjeta (pantalla pequeña) de un negocio.
class FilaNegocio extends StatelessWidget {
  const FilaNegocio({
    super.key,
    required this.negocio,
    required this.compacta,
    required this.ocupado,
    required this.alVer,
    required this.alCambiarEstado,
  });

  final NegocioResumen negocio;
  final bool compacta;

  /// Mientras se guarda el cambio de estado, el botón queda deshabilitado.
  final bool ocupado;
  final VoidCallback alVer;
  final VoidCallback alCambiarEstado;

  @override
  Widget build(BuildContext context) {
    final n = negocio;
    final nombre = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          n.nombre.isEmpty ? 'Sin nombre' : n.nombre,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        Text(n.correo, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13)),
      ],
    );
    final boton = ocupado
        ? const Padding(
            padding: EdgeInsets.all(12),
            child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.5)),
          )
        : (n.activo
            ? OutlinedButton(
                key: Key('estado-${n.uid}'),
                onPressed: alCambiarEstado,
                child: const Text('Suspender'),
              )
            : FilledButton(
                key: Key('estado-${n.uid}'),
                onPressed: alCambiarEstado,
                child: const Text('Activar'),
              ));
    final rubro = n.rubro.isEmpty ? 'Sin rubro' : n.rubro;

    if (compacta) {
      return InkWell(
        key: Key('negocio-${n.uid}'),
        onTap: alVer,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [Expanded(child: nombre), InsigniaEstado(estado: n.estado)]),
              const SizedBox(height: 10),
              Text('$rubro\nRegistro: ${Formato.fecha(n.creadoEn)}'
                  '\nÚltimo acceso: ${Formato.fechaHora(n.ultimoAcceso)}'),
              const SizedBox(height: 12),
              Align(alignment: Alignment.centerRight, child: boton),
            ],
          ),
        ),
      );
    }

    final celdas = <Widget>[
      nombre,
      Text(rubro, overflow: TextOverflow.ellipsis),
      Text(n.telefono.isEmpty ? '—' : n.telefono, overflow: TextOverflow.ellipsis),
      Text(Formato.fecha(n.creadoEn)),
      Text(Formato.fechaHora(n.ultimoAcceso)),
      FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: InsigniaEstado(estado: n.estado),
      ),
      FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerRight, child: boton),
    ];
    return InkWell(
      key: Key('negocio-${n.uid}'),
      onTap: alVer,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        child: Row(children: [
          for (final (i, celda) in celdas.indexed) celdaNegocio(i, celda),
        ]),
      ),
    );
  }
}
