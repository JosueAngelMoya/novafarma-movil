import 'package:flutter/material.dart';

import '../datos/repositorio.dart';
import '../modelos/modelos.dart';
import '../util/dinero.dart';
import '../util/estado_app.dart';
import '../util/fecha.dart';

class HistorialPantallaVAMIQ extends StatefulWidget {
  const HistorialPantallaVAMIQ({super.key});

  @override
  State<HistorialPantallaVAMIQ> createState() => _HistorialPantallaVAMIQState();
}

class _HistorialPantallaVAMIQState extends State<HistorialPantallaVAMIQ> {
  List<VentaVAMIQ>? _ventas;

  @override
  void initState() {
    super.initState();
    EstadoAppVAMIQ.cambiosVAMIQ.addListener(_cargarVAMIQ);
    _cargarVAMIQ();
  }

  @override
  void dispose() {
    EstadoAppVAMIQ.cambiosVAMIQ.removeListener(_cargarVAMIQ);
    super.dispose();
  }

  Future<void> _cargarVAMIQ() async {
    final v = await RepositorioVAMIQ.instanciaVAMIQ.listarVentasVAMIQ();
    if (!mounted) return;
    setState(() => _ventas = v);
  }

  @override
  Widget build(BuildContext context) {
    final ventas = _ventas;
    return Scaffold(
      appBar: AppBar(title: const Text('Historial de ventas')),
      body: ventas == null
          ? const Center(child: CircularProgressIndicator())
          : ventas.isEmpty
              ? const Center(child: Text('Todavía no hay ventas.'))
              : ListView.builder(
                  itemCount: ventas.length,
                  itemBuilder: (context, i) {
                    final v = ventas[i];
                    return ExpansionTile(
                      title: Text(
                          'Venta #${v.id} · ${DineroVAMIQ.formatearVAMIQ(v.totalCentimos)}'),
                      subtitle: Text(FechaVAMIQ.mostrarConHoraVAMIQ(v.fecha)),
                      children: [
                        ...v.items.map((it) => ListTile(
                              dense: true,
                              title: Text(it.nombre),
                              subtitle: Text(
                                  '${it.cantidad} × ${DineroVAMIQ.formatearVAMIQ(it.precioUnitarioCentimos)}'),
                              trailing: Text(
                                  DineroVAMIQ.formatearVAMIQ(it.subtotalCentimos)),
                            )),
                        ListTile(
                          dense: true,
                          title: const Text('Subtotal / IGV'),
                          trailing: Text(
                              '${DineroVAMIQ.formatearVAMIQ(v.baseCentimos)} / ${DineroVAMIQ.formatearVAMIQ(v.igvCentimos)}'),
                        ),
                      ],
                    );
                  },
                ),
    );
  }
}
