import 'package:flutter/material.dart';

import 'historial_pantalla.dart';
import 'inicio_pantalla.dart';
import 'productos_pantalla.dart';
import 'venta_pantalla.dart';

/// Barra de navegación inferior con las 4 secciones.
class CascaronVAMIQ extends StatefulWidget {
  const CascaronVAMIQ({super.key});

  @override
  State<CascaronVAMIQ> createState() => _CascaronVAMIQState();
}

class _CascaronVAMIQState extends State<CascaronVAMIQ> {
  int _indice = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _indice,
        children: const [
          InicioPantallaVAMIQ(),
          ProductosPantallaVAMIQ(),
          VentaPantallaVAMIQ(),
          HistorialPantallaVAMIQ(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _indice,
        onDestinationSelected: (i) => setState(() => _indice = i),
        destinations: const [
          NavigationDestination(
              icon: Icon(Icons.dashboard_outlined),
              selectedIcon: Icon(Icons.dashboard),
              label: 'Inicio'),
          NavigationDestination(
              icon: Icon(Icons.medication_outlined),
              selectedIcon: Icon(Icons.medication),
              label: 'Productos'),
          NavigationDestination(
              icon: Icon(Icons.point_of_sale_outlined),
              selectedIcon: Icon(Icons.point_of_sale),
              label: 'Vender'),
          NavigationDestination(
              icon: Icon(Icons.receipt_long_outlined),
              selectedIcon: Icon(Icons.receipt_long),
              label: 'Historial'),
        ],
      ),
    );
  }
}
