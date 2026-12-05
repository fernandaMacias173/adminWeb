// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../datos/repositorios/autenticacion_repositorio.dart';
import '../../datos/repositorios/soporte_repositorio.dart';
import '../../funciones/metricas/pantallas/pantalla_metricas.dart';
import '../../funciones/negocios/pantallas/pantalla_negocios.dart';
import '../../funciones/soporte/pantallas/pantalla_soporte.dart';
import '../tema/colores.dart';

class _Seccion {
  const _Seccion(this.titulo, this.icono, this.iconoActivo);
  final String titulo;
  final IconData icono;
  final IconData iconoActivo;
}

const _secciones = [
  _Seccion('Resumen', Icons.insights_outlined, Icons.insights),
  _Seccion('Negocios', Icons.storefront_outlined, Icons.storefront),
  _Seccion('Soporte', Icons.support_agent_outlined, Icons.support_agent),
];

/// Estructura del panel, desktop-first (AGENTS 6.3): barra lateral en
/// pantallas anchas y barra inferior en pantallas pequeñas.
class MarcoPanel extends ConsumerStatefulWidget {
  const MarcoPanel({super.key});

  @override
  ConsumerState<MarcoPanel> createState() => _MarcoPanelState();
}

class _MarcoPanelState extends ConsumerState<MarcoPanel> {
  int _actual = 0;

  Future<void> _salir() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('¿Cerrar sesión?'),
        content: const Text('Tendrás que volver a iniciar sesión para usar el panel.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancelar')),
          FilledButton(
            key: const Key('confirmar-salir'),
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Cerrar sesión'),
          ),
        ],
      ),
    );
    if (ok == true) await ref.read(proveedorAutenticacion).cerrarSesion();
  }

  @override
  Widget build(BuildContext context) {
    final abiertas = ref.watch(proveedorListaSoporte).value
            ?.where((s) => s.estado == 'abierto')
            .length ??
        0;
    final contenido = switch (_actual) {
      0 => PantallaMetricas(irANegocios: () => setState(() => _actual = 1)),
      1 => const PantallaNegocios(),
      _ => const PantallaSoporte(),
    };
    if (MediaQuery.sizeOf(context).width >= 900) {
      return Scaffold(
        body: Row(children: [
          _BarraLateral(
            actual: _actual,
            abiertas: abiertas,
            alElegir: (i) => setState(() => _actual = i),
            alSalir: _salir,
          ),
          Expanded(child: contenido),
        ]),
      );
    }
    return Scaffold(
      appBar: AppBar(
        backgroundColor: ColoresAdmin.azulNoche,
        foregroundColor: ColoresAdmin.blanco,
        title: Text(_secciones[_actual].titulo),
        actions: [
          IconButton(
            key: const Key('salir'),
            tooltip: 'Cerrar sesión',
            color: ColoresAdmin.blanco,
            onPressed: _salir,
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: contenido,
      bottomNavigationBar: NavigationBar(
        backgroundColor: ColoresAdmin.blanco,
        indicatorColor: ColoresAdmin.lila,
        selectedIndex: _actual,
        onDestinationSelected: (i) => setState(() => _actual = i),
        destinations: [
          for (final (i, s) in _secciones.indexed)
            NavigationDestination(
              icon: Badge(
                isLabelVisible: i == 2 && abiertas > 0,
                backgroundColor: ColoresAdmin.ambar,
                textColor: ColoresAdmin.azulNoche,
                label: Text('$abiertas'),
                child: Icon(s.icono),
              ),
              selectedIcon: Icon(s.iconoActivo),
              label: s.titulo,
            ),
        ],
      ),
    );
  }
}

class _BarraLateral extends StatelessWidget {
  const _BarraLateral({
    required this.actual,
    required this.abiertas,
    required this.alElegir,
    required this.alSalir,
  });

  final int actual;
  final int abiertas;
  final ValueChanged<int> alElegir;
  final VoidCallback alSalir;

  @override
  Widget build(BuildContext context) => Container(
        width: 248,
        color: ColoresAdmin.azulNoche,
        padding: const EdgeInsets.fromLTRB(16, 24, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
              decoration: BoxDecoration(
                color: ColoresAdmin.blanco,
                borderRadius: BorderRadius.circular(16),
              ),
              child: SvgPicture.asset('assets/logo/logo_eventaflex.svg', height: 40),
            ),
            const SizedBox(height: 12),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 8),
              child: Text(
                'Administración',
                style: TextStyle(color: ColoresAdmin.blanco, fontSize: 13),
              ),
            ),
            const SizedBox(height: 28),
            for (final (i, s) in _secciones.indexed)
              _ItemMenu(
                key: Key('menu-$i'),
                seccion: s,
                activo: i == actual,
                contador: i == 2 ? abiertas : 0,
                alTocar: () => alElegir(i),
              ),
            const Spacer(),
            TextButton.icon(
              key: const Key('salir'),
              style: TextButton.styleFrom(
                foregroundColor: ColoresAdmin.blanco,
                alignment: Alignment.centerLeft,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              ),
              onPressed: alSalir,
              icon: const Icon(Icons.logout),
              label: const Text('Cerrar sesión'),
            ),
          ],
        ),
      );
}

class _ItemMenu extends StatelessWidget {
  const _ItemMenu({
    super.key,
    required this.seccion,
    required this.activo,
    required this.contador,
    required this.alTocar,
  });

  final _Seccion seccion;
  final bool activo;
  final int contador;
  final VoidCallback alTocar;

  @override
  Widget build(BuildContext context) {
    // Ítem activo: Lila con texto Azul noche; inactivo: texto blanco.
    final color = activo ? ColoresAdmin.azulNoche : ColoresAdmin.blanco;
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Material(
        color: activo ? ColoresAdmin.lila : ColoresAdmin.azulNoche,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: alTocar,
          child: Semantics(
            selected: activo,
            button: true,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
              child: Row(children: [
                Icon(activo ? seccion.iconoActivo : seccion.icono, color: color, size: 22),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    seccion.titulo,
                    style: TextStyle(color: color, fontWeight: FontWeight.w600),
                  ),
                ),
                if (contador > 0)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: ColoresAdmin.ambar,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '$contador',
                      semanticsLabel: '$contador abiertas',
                      style: const TextStyle(
                        color: ColoresAdmin.azulNoche,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}
