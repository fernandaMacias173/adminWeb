import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../modelos/solicitud_soporte.dart';

/// Bandeja `Soporte/{id}` (DERCAS 7.4, F9.4). El superadmin solo cambia
/// `estado`, `respuesta`, `respondidoEn` y `actualizadoEn`; nunca borra.
abstract class SoporteRepositorio {
  Stream<List<SolicitudSoporte>> observar();

  /// Guarda la respuesta y pasa la solicitud a `respondido`.
  Future<void> responder(String id, String respuesta);

  /// Marca manualmente la solicitud como `cerrado` (atendida).
  Future<void> cerrar(String id);
}

class SoporteFirestore implements SoporteRepositorio {
  SoporteFirestore(this._db);

  final FirebaseFirestore _db;

  static DateTime? _fecha(Object? v) => v is Timestamp ? v.toDate() : null;

  @override
  Stream<List<SolicitudSoporte>> observar() =>
      _db.collection('Soporte').snapshots().map(
            (s) => s.docs.map((d) {
              final m = d.data();
              return SolicitudSoporte.desdeMapa(d.id, {
                ...m,
                'respondidoEn': _fecha(m['respondidoEn']),
                'creadoEn': _fecha(m['creadoEn']),
              });
            }).toList(),
          );

  @override
  Future<void> responder(String id, String respuesta) {
    final texto = respuesta.trim();
    if (texto.isEmpty) throw ArgumentError.value(respuesta, 'respuesta');
    return _db.doc('Soporte/$id').update({
      'estado': 'respondido',
      'respuesta': texto,
      'respondidoEn': FieldValue.serverTimestamp(),
      'actualizadoEn': FieldValue.serverTimestamp(),
    });
  }

  @override
  Future<void> cerrar(String id) => _db.doc('Soporte/$id').update({
        'estado': 'cerrado',
        'actualizadoEn': FieldValue.serverTimestamp(),
      });
}

final proveedorSoporte = Provider<SoporteRepositorio>(
  (ref) => SoporteFirestore(FirebaseFirestore.instance),
);

final proveedorListaSoporte = StreamProvider<List<SolicitudSoporte>>(
  (ref) => ref.watch(proveedorSoporte).observar(),
);
