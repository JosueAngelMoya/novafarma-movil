import 'package:flutter/material.dart';

import '../datos/repositorio.dart';
import '../modelos/modelos.dart';
import '../util/dinero.dart';
import '../util/estado_app.dart';

/// Punto de venta simple: busca, agrega al carrito y cobra.
/// El stock se descuenta por FEFO (primero el lote que vence antes).
class VentaPantallaVAMIQ extends StatefulWidget {
  const VentaPantallaVAMIQ({super.key});

  @override
  State<VentaPantallaVAMIQ> createState() => _VentaPantallaVAMIQState();
}

class _VentaPantallaVAMIQState extends State<VentaPantallaVAMIQ> {
  final TextEditingController _buscar = TextEditingController();
  List<ProductoVAMIQ> _productos = <ProductoVAMIQ>[];
  final Map<int, int> _carrito = <int, int>{}; // productoId -> cantidad
  final Map<int, ProductoVAMIQ> _porId = <int, ProductoVAMIQ>{};
  bool _cobrando = false;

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
    final repo = RepositorioVAMIQ.instanciaVAMIQ;
    final todos = await repo.listarProductosVAMIQ();
    final filtrados = await repo.listarProductosVAMIQ(texto: _buscar.text);
    if (!mounted) return;
    setState(() {
      _porId
        ..clear()
        ..addEntries(todos.map((p) => MapEntry(p.id!, p)));
      _productos = filtrados.where((p) => p.stock > 0).toList();
      // Ajusta el carrito si cambió el stock o se quitó un producto.
      _carrito.removeWhere((id, _) => !_porId.containsKey(id));
      for (final id in _carrito.keys.toList()) {
        final max = _porId[id]!.stock;
        if (max <= 0) {
          _carrito.remove(id);
        } else if (_carrito[id]! > max) {
          _carrito[id] = max;
        }
      }
    });
  }

  int get _totalVAMIQ {
    var t = 0;
    _carrito.forEach((id, cant) {
      t += (_porId[id]?.precioCentimos ?? 0) * cant;
    });
    return t;
  }

  int get _unidadesVAMIQ => _carrito.values.fold(0, (a, b) => a + b);

  void _cambiarVAMIQ(ProductoVAMIQ p, int delta) {
    final actual = _carrito[p.id!] ?? 0;
    final nuevo = actual + delta;
    setState(() {
      if (nuevo <= 0) {
        _carrito.remove(p.id!);
      } else if (nuevo <= p.stock) {
        _carrito[p.id!] = nuevo;
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Solo hay ${p.stock} und de ${p.nombre}.')));
      }
    });
  }

  Future<void> _cobrarVAMIQ() async {
    final items = <ItemVentaVAMIQ>[];
    _carrito.forEach((id, cant) {
      final p = _porId[id];
      if (p != null) {
        items.add(ItemVentaVAMIQ(
            productoId: id,
            nombre: p.nombre,
            cantidad: cant,
            precioUnitarioCentimos: p.precioCentimos));
      }
    });
    if (items.isEmpty) return;
    final total = _totalVAMIQ;

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Confirmar venta'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _filaVAMIQ('Subtotal',
                DineroVAMIQ.formatearVAMIQ(DineroVAMIQ.baseSinIgvVAMIQ(total))),
            _filaVAMIQ('IGV (18 %)',
                DineroVAMIQ.formatearVAMIQ(DineroVAMIQ.igvDeVAMIQ(total))),
            const Divider(),
            _filaVAMIQ('Total', DineroVAMIQ.formatearVAMIQ(total), fuerte: true),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Volver')),
          FilledButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('Cobrar')),
        ],
      ),
    );
    if (ok != true) return;

    setState(() => _cobrando = true);
    try {
      final id = await RepositorioVAMIQ.instanciaVAMIQ.registrarVentaVAMIQ(items);
      if (!mounted) return;
      _carrito.clear();
      _buscar.clear();
      EstadoAppVAMIQ.notificarCambioVAMIQ();
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Venta #$id registrada: ${DineroVAMIQ.formatearVAMIQ(total)}')));
    } on ErrorNegocioVAMIQ catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.mensaje)));
    } finally {
      if (mounted) setState(() => _cobrando = false);
    }
  }

  Widget _filaVAMIQ(String a, String b, {bool fuerte = false}) {
    final estilo =
        fuerte ? const TextStyle(fontWeight: FontWeight.bold, fontSize: 18) : null;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [Text(a, style: estilo), Text(b, style: estilo)],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Vender'),
        actions: [
          if (_carrito.isNotEmpty)
            IconButton(
              tooltip: 'Vaciar carrito',
              icon: const Icon(Icons.remove_shopping_cart_outlined),
              onPressed: () => setState(() => _carrito.clear()),
            ),
        ],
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
                hintText: 'Buscar producto para vender',
              ),
            ),
          ),
          Expanded(
            child: _productos.isEmpty
                ? const Center(child: Text('No hay productos con stock vendible.'))
                : ListView.separated(
                    itemCount: _productos.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (context, i) {
                      final p = _productos[i];
                      final cant = _carrito[p.id!] ?? 0;
                      return ListTile(
                        title: Text(p.nombre),
                        subtitle: Text(
                            '${DineroVAMIQ.formatearVAMIQ(p.precioCentimos)} · stock ${p.stock}'),
                        trailing: cant == 0
                            ? IconButton.filledTonal(
                                tooltip: 'Agregar',
                                icon: const Icon(Icons.add_shopping_cart),
                                onPressed: () => _cambiarVAMIQ(p, 1))
                            : Row(mainAxisSize: MainAxisSize.min, children: [
                                IconButton(
                                    icon: const Icon(Icons.remove_circle_outline),
                                    onPressed: () => _cambiarVAMIQ(p, -1)),
                                Text('$cant',
                                    style: const TextStyle(
                                        fontWeight: FontWeight.bold, fontSize: 16)),
                                IconButton(
                                    icon: const Icon(Icons.add_circle_outline),
                                    onPressed: () => _cambiarVAMIQ(p, 1)),
                              ]),
                      );
                    },
                  ),
          ),
          if (_carrito.isNotEmpty)
            Material(
              elevation: 8,
              color: Theme.of(context).colorScheme.surfaceContainer,
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('$_unidadesVAMIQ unidad(es)'),
                            Text(DineroVAMIQ.formatearVAMIQ(_totalVAMIQ),
                                style: const TextStyle(
                                    fontSize: 22, fontWeight: FontWeight.bold)),
                          ],
                        ),
                      ),
                      FilledButton.icon(
                        onPressed: _cobrando ? null : _cobrarVAMIQ,
                        icon: const Icon(Icons.check),
                        label: const Text('Cobrar'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
