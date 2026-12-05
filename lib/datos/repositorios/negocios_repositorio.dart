import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../modelos/negocio_resumen.dart';

/// Lee solo documentos principales `Negocios/{uid}` y cambia solo `estado`
/// (DERCAS 7.2 y 23). Nunca toca subcolecciones (RN-04).
abstract class NegociosRepositorio {
  Stream<List<NegocioResumen>> observar();

  /// `activo` o `suspendido`. La app móvil deja de leer y escribir al instante
  /// porque las reglas exigen `estado == 'activo'`.
  Future<void> cambiarEstado(String uid, String estado);
}

class NegociosFirestore implements NegociosRepositorio {
  NegociosFirestore(this._db);

  final FirebaseFirestore _db;

  static DateTime? _fecha(Object? v) => v is Timestamp ? v.toDate() : null;

  @override
  Stream<List<NegocioResumen>> observar() =>
      _db.collection('Negocios').snapshots().map(
            (s) => s.docs.map((d) {
              final m = d.data();
              return NegocioResumen.desdeMapa(d.id, {
                ...m,
                'ultimoAcceso': _fecha(m['ultimoAcceso']),
                'creadoEn': _fecha(m['creadoEn']),
              });
            }).toList(),
          );

  @override
  Future<void> cambiarEstado(String uid, String estado) {
    if (estado != 'activo' && estado != 'suspendido') {
      throw ArgumentError.value(estado, 'estado');
    }
    return _db.doc('Negocios/$uid').update({'estado': estado});
  }
}

final proveedorNegocios = Provider<NegociosRepositorio>(
  (ref) => NegociosFirestore(FirebaseFirestore.instance),
);

final proveedorListaNegocios = StreamProvider<List<NegocioResumen>>(
  (ref) => ref.watch(proveedorNegocios).observar(),
);
