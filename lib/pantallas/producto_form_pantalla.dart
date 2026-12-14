import 'package:flutter/material.dart';

import '../datos/repositorio.dart';
import '../modelos/modelos.dart';
import '../util/dinero.dart';

/// Crear o editar un producto. Devuelve true al guardar.
class ProductoFormPantallaVAMIQ extends StatefulWidget {
  final ProductoVAMIQ? producto;
  const ProductoFormPantallaVAMIQ({super.key, this.producto});

  @override
  State<ProductoFormPantallaVAMIQ> createState() =>
      _ProductoFormPantallaVAMIQState();
}

class _ProductoFormPantallaVAMIQState extends State<ProductoFormPantallaVAMIQ> {
  final _clave = GlobalKey<FormState>();
  late final TextEditingController _codigo;
  late final TextEditingController _nombre;
  late final TextEditingController _lab;
  late final TextEditingController _precio;
  late final TextEditingController _minimo;
  bool _guardando = false;

  @override
  void initState() {
    super.initState();
    final p = widget.producto;
    _codigo = TextEditingController(text: p?.codigo ?? '');
    _nombre = TextEditingController(text: p?.nombre ?? '');
    _lab = TextEditingController(text: p?.laboratorio ?? '');
    _precio = TextEditingController(
        text: p == null
            ? ''
            : (p.precioCentimos / 100).toStringAsFixed(2));
    _minimo = TextEditingController(text: '${p?.stockMinimo ?? 0}');
  }

  @override
  void dispose() {
    _codigo.dispose();
    _nombre.dispose();
    _lab.dispose();
    _precio.dispose();
    _minimo.dispose();
    super.dispose();
  }

  Future<void> _guardarVAMIQ() async {
    if (!(_clave.currentState?.validate() ?? false)) return;
    setState(() => _guardando = true);
    try {
      await RepositorioVAMIQ.instanciaVAMIQ.guardarProductoVAMIQ(ProductoVAMIQ(
        id: widget.producto?.id,
        codigo: _codigo.text,
        nombre: _nombre.text,
        laboratorio: _lab.text,
        precioCentimos: DineroVAMIQ.parsearVAMIQ(_precio.text) ?? 0,
        stockMinimo: int.parse(_minimo.text.trim()),
      ));
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on ErrorNegocioVAMIQ catch (e) {
      if (!mounted) return;
      setState(() => _guardando = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.mensaje)));
    }
  }

  String? _requerido(String? v) =>
      (v == null || v.trim().isEmpty) ? 'Campo obligatorio' : null;

  @override
  Widget build(BuildContext context) {
    final editando = widget.producto != null;
    return Scaffold(
      appBar: AppBar(title: Text(editando ? 'Editar producto' : 'Nuevo producto')),
      body: Form(
        key: _clave,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _codigo,
              decoration: const InputDecoration(labelText: 'Código'),
              textCapitalization: TextCapitalization.characters,
              validator: _requerido,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _nombre,
              decoration: const InputDecoration(labelText: 'Nombre'),
              textCapitalization: TextCapitalization.sentences,
              validator: _requerido,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _lab,
              decoration: const InputDecoration(labelText: 'Laboratorio (opcional)'),
              textCapitalization: TextCapitalization.words,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _precio,
              decoration: const InputDecoration(
                  labelText: 'Precio de venta (S/, con IGV)', prefixText: 'S/ '),
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              validator: (v) => DineroVAMIQ.parsearVAMIQ(v ?? '') == null
                  ? 'Escriba un precio válido, por ejemplo 12.50'
                  : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _minimo,
              decoration: const InputDecoration(labelText: 'Stock mínimo (alerta)'),
              keyboardType: TextInputType.number,
              validator: (v) => int.tryParse((v ?? '').trim()) == null ||
                      int.parse(v!.trim()) < 0
                  ? 'Escriba un número entero'
                  : null,
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: _guardando ? null : _guardarVAMIQ,
              icon: const Icon(Icons.save),
              label: const Text('Guardar'),
            ),
          ],
        ),
      ),
    );
  }
}
