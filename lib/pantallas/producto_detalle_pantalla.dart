import 'package:flutter/material.dart';

import '../datos/repositorio.dart';
import '../modelos/modelos.dart';
import '../util/dinero.dart';
import '../util/fecha.dart';
import 'producto_form_pantalla.dart';

class ProductoDetallePantallaVAMIQ extends StatefulWidget {
  final int productoId;
  const ProductoDetallePantallaVAMIQ({super.key, required this.productoId});

  @override
  State<ProductoDetallePantallaVAMIQ> createState() =>
      _ProductoDetallePantallaVAMIQState();
}

class _ProductoDetallePantallaVAMIQState
    extends State<ProductoDetallePantallaVAMIQ> {
  ProductoVAMIQ? _producto;
  List<LoteVAMIQ> _lotes = <LoteVAMIQ>[];

  @override
  void initState() {
    super.initState();
    _cargarVAMIQ();
  }

  Future<void> _cargarVAMIQ() async {
    final repo = RepositorioVAMIQ.instanciaVAMIQ;
    final p = await repo.obtenerProductoVAMIQ(widget.productoId);
    final l = await repo.listarLotesVAMIQ(widget.productoId);
    if (!mounted) return;
    setState(() {
      _producto = p;
      _lotes = l;
    });
  }

  void _avisarVAMIQ(String texto) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(texto)));
  }

  Future<void> _editarVAMIQ() async {
    final p = _producto;
    if (p == null) return;
    final ok = await Navigator.of(context).push<bool>(MaterialPageRoute(
        builder: (_) => ProductoFormPantallaVAMIQ(producto: p)));
    if (ok == true) _cargarVAMIQ();
  }

  Future<void> _eliminarVAMIQ() async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Quitar producto'),
        content: const Text(
            'El producto dejará de aparecer en la lista y en las ventas. El historial se conserva.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Cancelar')),
          FilledButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('Quitar')),
        ],
      ),
    );
    if (confirmar != true) return;
    await RepositorioVAMIQ.instanciaVAMIQ.desactivarProductoVAMIQ(widget.productoId);
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  Future<void> _nuevoLoteVAMIQ() async {
    final numero = TextEditingController();
    final cantidad = TextEditingController();
    var fecha = DateTime.now().add(const Duration(days: 365));
    String? error;

    final guardar = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          title: const Text('Ingreso de lote'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                  controller: numero,
                  decoration: const InputDecoration(labelText: 'N.º de lote')),
              const SizedBox(height: 12),
              TextField(
                  controller: cantidad,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Cantidad')),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                icon: const Icon(Icons.event),
                label: Text(
                    'Vence: ${FechaVAMIQ.mostrarVAMIQ(FechaVAMIQ.aIsoVAMIQ(fecha))}'),
                onPressed: () async {
                  final hoy = DateTime.now();
                  final elegida = await showDatePicker(
                    context: ctx,
                    initialDate: fecha,
                    firstDate: DateTime(hoy.year - 1),
                    lastDate: DateTime(hoy.year + 15),
                  );
                  if (elegida != null) setD(() => fecha = elegida);
                },
              ),
              if (error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(error!, style: const TextStyle(color: Colors.red)),
                ),
            ],
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.of(ctx).pop(false),
                child: const Text('Cancelar')),
            FilledButton(
              onPressed: () {
                final c = int.tryParse(cantidad.text.trim());
                if (numero.text.trim().isEmpty || c == null || c <= 0) {
                  setD(() => error = 'Complete el lote y una cantidad válida.');
                  return;
                }
                Navigator.of(ctx).pop(true);
              },
              child: const Text('Guardar'),
            ),
          ],
        ),
      ),
    );

    if (guardar == true) {
      try {
        await RepositorioVAMIQ.instanciaVAMIQ.agregarLoteVAMIQ(
          productoId: widget.productoId,
          numero: numero.text,
          vencimientoIso: FechaVAMIQ.aIsoVAMIQ(fecha),
          cantidad: int.parse(cantidad.text.trim()),
        );
        await _cargarVAMIQ();
      } on ErrorNegocioVAMIQ catch (e) {
        if (mounted) _avisarVAMIQ(e.mensaje);
      }
    }
    numero.dispose();
    cantidad.dispose();
  }

  Future<void> _ajustarVAMIQ(LoteVAMIQ l) async {
    final ctrl = TextEditingController(text: '${l.cantidad}');
    final nuevo = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Ajustar lote ${l.numero}'),
        content: TextField(
          controller: ctrl,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(labelText: 'Cantidad real contada'),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancelar')),
          FilledButton(
              onPressed: () {
                final c = int.tryParse(ctrl.text.trim());
                if (c != null && c >= 0) Navigator.of(ctx).pop(c);
              },
              child: const Text('Guardar')),
        ],
      ),
    );
    ctrl.dispose();
    if (nuevo == null) return;
    await RepositorioVAMIQ.instanciaVAMIQ.ajustarLoteVAMIQ(l.id, nuevo);
    await _cargarVAMIQ();
  }

  @override
  Widget build(BuildContext context) {
    final p = _producto;
    if (p == null) {
      return Scaffold(
          appBar: AppBar(), body: const Center(child: CircularProgressIndicator()));
    }
    final hoy = DateTime.now();
    return Scaffold(
      appBar: AppBar(
        title: Text(p.nombre, overflow: TextOverflow.ellipsis),
        actions: [
          IconButton(
              tooltip: 'Editar', onPressed: _editarVAMIQ, icon: const Icon(Icons.edit)),
          IconButton(
              tooltip: 'Quitar',
              onPressed: _eliminarVAMIQ,
              icon: const Icon(Icons.delete_outline)),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _nuevoLoteVAMIQ,
        icon: const Icon(Icons.add_box_outlined),
        label: const Text('Ingresar lote'),
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 88),
        children: [
          ListTile(
              title: const Text('Código'), trailing: Text(p.codigo)),
          if (p.laboratorio.isNotEmpty)
            ListTile(
                title: const Text('Laboratorio'), trailing: Text(p.laboratorio)),
          ListTile(
              title: const Text('Precio (con IGV)'),
              trailing: Text(DineroVAMIQ.formatearVAMIQ(p.precioCentimos))),
          ListTile(
              title: const Text('Stock vendible'),
              subtitle: Text('Mínimo de alerta: ${p.stockMinimo}'),
              trailing: Text('${p.stock} und',
                  style: const TextStyle(
                      fontWeight: FontWeight.bold, fontSize: 16))),
          const Divider(),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Text('Lotes (vence primero → se vende primero)',
                style: Theme.of(context).textTheme.titleSmall),
          ),
          if (_lotes.isEmpty)
            const Padding(
                padding: EdgeInsets.all(16),
                child: Text('Sin lotes. Use "Ingresar lote" para cargar stock.')),
          ..._lotes.map((l) {
            final dias = FechaVAMIQ.diasHastaVAMIQ(l.vencimiento, hoy);
            final vencido = dias < 0;
            final pronto = !vencido && dias <= 30;
            return ListTile(
              leading: Icon(
                vencido ? Icons.error_outline : Icons.inventory_2_outlined,
                color: vencido
                    ? Colors.red.shade700
                    : (pronto ? Colors.amber.shade900 : null),
              ),
              title: Text('Lote ${l.numero} · ${l.cantidad} und'),
              subtitle: Text(
                  'Vence ${FechaVAMIQ.mostrarVAMIQ(l.vencimiento)}'
                  '${vencido ? ' · VENCIDO' : (pronto ? ' · en $dias días' : '')}'),
              trailing: IconButton(
                  tooltip: 'Ajustar cantidad',
                  icon: const Icon(Icons.tune),
                  onPressed: () => _ajustarVAMIQ(l)),
            );
          }),
        ],
      ),
    );
  }
}
