import 'package:firebase_core/firebase_core.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/tema/tema_admin.dart';
import 'core/textos.dart';
import 'core/widgets/estado_vista.dart';
import 'firebase_options.dart';
import 'funciones/autenticacion/puerta_admin.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  } catch (_) {
    runApp(
      MaterialApp(
        title: Textos.titulo,
        theme: TemaAdmin.claro,
        home: const Scaffold(
          body: VistaMensaje(
            icono: Icons.cloud_off,
            titulo: 'No se pudo conectar con Firebase',
            texto: 'Revisa la configuración del panel y vuelve a cargar la página.',
            esError: true,
          ),
        ),
      ),
    );
    return;
  }
  runApp(const ProviderScope(child: PanelAdmin()));
}

class PanelAdmin extends StatelessWidget {
  const PanelAdmin({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: Textos.titulo,
        debugShowCheckedModeBanner: false,
        theme: TemaAdmin.claro,
        home: const PuertaAdmin(),
      );
}
