import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../modelos/alerta_seguridad.dart';

/// Bandeja `AlertasSeguridad` (DERCAS v2.21). Solo el superadmin la lee y la
/// atiende; las alertas las crea el Worker. Nunca se borran.
abstract class AlertasRepositorio {
  /// Las 100 más recientes.
  Stream<List<AlertaSeguridad>> observar();

  /// Marca la alerta como atendida y borra el correo (lo exigen las reglas).
  Future<void> atender(String id);
}

class AlertasFirestore implements AlertasRepositorio {
  AlertasFirestore(this._db, this._uidAdmin);

  final FirebaseFirestore _db;
  final String? Function() _uidAdmin;

  static DateTime? _fecha(Object? v) => v is Timestamp ? v.toDate() : null;

  @override
  Stream<List<AlertaSeguridad>> observar() => _db
      .collection('AlertasSeguridad')
      .orderBy('creadaEn', descending: true)
      .limit(100)
      .snapshots()
      .map((s) => s.docs.map((d) {
            final m = d.data();
            return AlertaSeguridad.desdeMapa(d.id, {
              ...m,
              'creadaEn': _fecha(m['creadaEn']),
              'atendidaEn': _fecha(m['atendidaEn']),
            });
          }).toList());

  @override
  Future<void> atender(String id) {
    final uid = _uidAdmin();
    if (uid == null) throw StateError('Sin sesión de administración.');
    return _db.doc('AlertasSeguridad/$id').update({
      'estado': 'atendida',
      'correo': '',
      'atendidaEn': FieldValue.serverTimestamp(),
      'atendidaPor': uid,
    });
  }
}

final proveedorAlertas = Provider<AlertasRepositorio>(
  (ref) => AlertasFirestore(FirebaseFirestore.instance, () => FirebaseAuth.instance.currentUser?.uid),
);

final proveedorListaAlertas = StreamProvider<List<AlertaSeguridad>>(
  (ref) => ref.watch(proveedorAlertas).observar(),
);
