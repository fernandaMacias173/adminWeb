// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/widgets/estado_vista.dart';
import '../../core/widgets/marco_panel.dart';
import '../../datos/repositorios/autenticacion_repositorio.dart';
import 'pantallas/pantalla_acceso.dart';

/// Decide qué ver según la sesión (F9.1): sin sesión → acceso; con sesión,
/// verifica el claim `admin: true` antes de mostrar cualquier dato. Si falta,
/// cierra la sesión y muestra "Acceso restringido" (prueba de aceptación 13).
class PuertaAdmin extends ConsumerStatefulWidget {
  const PuertaAdmin({super.key});

  @override
  ConsumerState<PuertaAdmin> createState() => _PuertaAdminState();
}

class _PuertaAdminState extends ConsumerState<PuertaAdmin> {
  late final Stream<String?> _sesion = ref.read(proveedorAutenticacion).sesion;
  bool _restringido = false;
  String? _uidVerificado;
  Future<bool>? _verificacion;

  Future<bool> _verificar(String uid) {
    if (_uidVerificado != uid) {
      _uidVerificado = uid;
      final auth = ref.read(proveedorAutenticacion);
      _verificacion = auth.esAdmin().then((admin) async {
        if (!admin) {
          await auth.cerrarSesion();
          if (mounted) setState(() => _restringido = true);
        }
        return admin;
      });
    }
    return _verificacion!;
  }

  @override
  Widget build(BuildContext context) => StreamBuilder<String?>(
        stream: _sesion,
        builder: (context, s) {
          if (s.connectionState == ConnectionState.waiting) {
            return const Scaffold(body: VistaCargando(texto: 'Verificando sesión…'));
          }
          final uid = s.data;
          if (uid == null) {
            _uidVerificado = null;
            return PantallaAcceso(
              restringido: _restringido,
              alIntentar: () {
                if (_restringido) setState(() => _restringido = false);
              },
            );
          }
          return FutureBuilder<bool>(
            key: ValueKey(uid),
            future: _verificar(uid),
            builder: (context, v) {
              if (v.hasError) {
                return Scaffold(
                  body: VistaMensaje(
                    icono: Icons.wifi_off,
                    titulo: 'No pudimos verificar tus permisos',
                    texto: 'Revisa tu conexión e inicia sesión de nuevo.',
                    esError: true,
                    textoAccion: 'Volver al inicio de sesión',
                    accion: () => ref.read(proveedorAutenticacion).cerrarSesion(),
                  ),
                );
              }
              if (v.data != true) {
                return const Scaffold(body: VistaCargando(texto: 'Verificando permisos…'));
              }
              return const MarcoPanel();
            },
          );
        },
      );
}
