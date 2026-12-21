import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../modelos/negocio_resumen.dart';

/// Lee solo documentos principales `Negocios/{uid}` y cambia solo `estado` y
/// `accesoWeb` (DERCAS 7.2 y 23). Nunca toca subcolecciones (RN-04).
abstract class NegociosRepositorio {
  Stream<List<NegocioResumen>> observar();

  /// `activo` o `suspendido`. La app móvil deja de leer y escribir al instante
  /// porque las reglas exigen `estado == 'activo'`.
  Future<void> cambiarEstado(String uid, String estado);

  /// v2.30: activa o quita el acceso pagado a la App Web. Con `false`, las
  /// reglas cortan al instante las sesiones web abiertas; la app móvil sigue igual.
  Future<void> cambiarAccesoWeb(String uid, bool acceso);
}

class NegociosFirestore implements NegociosRepositorio {
  NegociosFirestore(this._db, this._uidAdmin);

  final FirebaseFirestore _db;

  /// uid del superadministrador con sesión (auditoría, DERCAS v2.19).
  final String? Function() _uidAdmin;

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
                'accesoWebActualizadoEn': _fecha(m['accesoWebActualizadoEn']),
              });
            }).toList(),
          );

  @override
  Future<void> cambiarEstado(String uid, String estado) {
    if (estado != 'activo' && estado != 'suspendido') {
      throw ArgumentError.value(estado, 'estado');
    }
    final admin = _uidAdmin();
    if (admin == null) throw StateError('Sin sesión de superadministrador.');
    // Auditoría obligatoria (DERCAS v2.19): quién y cuándo, con la hora del
    // servidor. Las reglas rechazan el cambio si falta o no coincide.
    return _db.doc('Negocios/$uid').update({
      'estado': estado,
      'estadoActualizadoEn': FieldValue.serverTimestamp(),
      'estadoActualizadoPor': admin,
    });
  }

  @override
  Future<void> cambiarAccesoWeb(String uid, bool acceso) {
    final admin = _uidAdmin();
    if (admin == null) throw StateError('Sin sesión de superadministrador.');
    // Escritura separada del `estado`, con auditoría (DERCAS 23, v2.30): las
    // reglas exigen exactamente estos tres campos, la hora del servidor y el
    // uid de quien tiene la sesión.
    return _db.doc('Negocios/$uid').update({
      'accesoWeb': acceso,
      'accesoWebActualizadoEn': FieldValue.serverTimestamp(),
      'accesoWebActualizadoPor': admin,
    });
  }
}

/// uid del superadministrador con sesión, o null (también en pruebas sin Firebase).
final proveedorUidAdmin = Provider<String? Function()>((ref) => () {
      try {
        return FirebaseAuth.instance.currentUser?.uid;
      } catch (_) {
        return null;
      }
    });

final proveedorNegocios = Provider<NegociosRepositorio>(
  (ref) => NegociosFirestore(
    FirebaseFirestore.instance,
    ref.watch(proveedorUidAdmin),
  ),
);

final proveedorListaNegocios = StreamProvider<List<NegocioResumen>>(
  (ref) => ref.watch(proveedorNegocios).observar(),
);
