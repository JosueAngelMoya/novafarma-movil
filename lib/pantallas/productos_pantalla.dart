import 'package:flutter/material.dart';

import '../datos/repositorio.dart';
import '../modelos/modelos.dart';
import '../util/dinero.dart';
import '../util/estado_app.dart';
import 'producto_detalle_pantalla.dart';
import 'producto_form_pantalla.dart';

class ProductosPantallaVAMIQ extends StatefulWidget {
  const ProductosPantallaVAMIQ({super.key});

  @override
  State<ProductosPantallaVAMIQ> createState() => _ProductosPantallaVAMIQState();
}

class _ProductosPantallaVAMIQState extends State<ProductosPantallaVAMIQ> {
  final TextEditingController _buscar = TextEditingController();
  List<ProductoVAMIQ>? _productos;

  @override
  void initState() {
    super.initState();
    EstadoAppVAMIQ.cambiosVAMIQ.addListener(_cargarVAMIQ);
    _cargarVAMIQ();
  }

  @override
  void dispose() {
    EstadoAppVAMIQ.cambiosVAMIQ.removeListener(_cargarVAMIQ);
    _buscar.dispose();
    super.dispose();
  }

  Future<void> _cargarVAMIQ() async {
    final lista = await RepositorioVAMIQ.instanciaVAMIQ
        .listarProductosVAMIQ(texto: _buscar.text);
    if (!mounted) return;
    setState(() => _productos = lista);
  }

  Future<void> _nuevoVAMIQ() async {
    final guardado = await Navigator.of(context).push<bool>(MaterialPageRoute(
        builder: (_) => const ProductoFormPantallaVAMIQ()));
    if (guardado == true) EstadoAppVAMIQ.notificarCambioVAMIQ();
  }

  @override
  Widget build(BuildContext context) {
    final lista = _productos;
    return Scaffold(
      appBar: AppBar(title: const Text('Productos')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _nuevoVAMIQ,
        icon: const Icon(Icons.add),
        label: const Text('Nuevo'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              controller: _buscar,
              onChanged: (_) => _cargarVAMIQ(),
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search),
                hintText: 'Buscar por nombre, código o laboratorio',
              ),
            ),
          ),
          Expanded(
            child: lista == null
                ? const Center(child: CircularProgressIndicator())
                : lista.isEmpty
                    ? const Center(child: Text('No hay productos.'))
                    : ListView.separated(
                        padding: const EdgeInsets.only(bottom: 88),
                        itemCount: lista.length,
                        separatorBuilder: (_, __) => const Divider(height: 1),
                        itemBuilder: (context, i) {
                          final p = lista[i];
                          return ListTile(
                            title: Text(p.nombre),
                            subtitle: Text(
                                '${p.codigo} · ${DineroVAMIQ.formatearVAMIQ(p.precioCentimos)}'),
                            trailing: _FichaStockVAMIQ(producto: p),
                            onTap: () async {
                              await Navigator.of(context).push(
                                  MaterialPageRoute(
                                      builder: (_) =>
                                          ProductoDetallePantallaVAMIQ(
                                              productoId: p.id!)));
                              EstadoAppVAMIQ.notificarCambioVAMIQ();
                            },
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}

class _FichaStockVAMIQ extends StatelessWidget {
  final ProductoVAMIQ producto;
  const _FichaStockVAMIQ({required this.producto});

  @override
  Widget build(BuildContext context) {
    final bajo = producto.stockBajoVAMIQ;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bajo ? Colors.red.shade100 : Colors.green.shade100,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text('${producto.stock} und',
          style: TextStyle(
              fontWeight: FontWeight.bold,
              color: bajo ? Colors.red.shade900 : Colors.green.shade900)),
    );
  }
}
