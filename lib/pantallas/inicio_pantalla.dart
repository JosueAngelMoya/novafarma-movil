import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../datos/repositorio.dart';
import '../modelos/modelos.dart';
import '../util/dinero.dart';
import '../util/estado_app.dart';
import '../util/fecha.dart';

class InicioPantallaVAMIQ extends StatefulWidget {
  const InicioPantallaVAMIQ({super.key});

  @override
  State<InicioPantallaVAMIQ> createState() => _InicioPantallaVAMIQState();
}

class _InicioPantallaVAMIQState extends State<InicioPantallaVAMIQ> {
  ResumenInicioVAMIQ? _resumen;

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
    final r = await RepositorioVAMIQ.instanciaVAMIQ.resumenVAMIQ();
    if (!mounted) return;
    setState(() => _resumen = r);
  }

  Future<void> _cambiarTemaVAMIQ() async {
    final oscuro = EstadoAppVAMIQ.temaVAMIQ.value != ThemeMode.dark;
    EstadoAppVAMIQ.temaVAMIQ.value = oscuro ? ThemeMode.dark : ThemeMode.light;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('modo_oscuro', oscuro);
    } catch (_) {}
  }

  Future<void> _cargarEjemploVAMIQ() async {
    try {
      await RepositorioVAMIQ.instanciaVAMIQ.cargarDatosEjemploVAMIQ();
      EstadoAppVAMIQ.notificarCambioVAMIQ();
    } on ErrorNegocioVAMIQ catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.mensaje)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = _resumen;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Botica NovaFarma'),
        actions: [
          IconButton(
            tooltip: 'Modo noche',
            icon: Icon(Theme.of(context).brightness == Brightness.dark
                ? Icons.light_mode
                : Icons.dark_mode),
            onPressed: _cambiarTemaVAMIQ,
          ),
        ],
      ),
      body: r == null
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _cargarVAMIQ,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  if (r.productosActivos == 0) _vacioVAMIQ(),
                  Row(children: [
                    Expanded(
                      child: _CifraVAMIQ(
                        titulo: 'Ventas de hoy',
                        valor: DineroVAMIQ.formatearVAMIQ(r.ventasHoyCentimos),
                        detalle: '${r.ventasHoyCantidad} venta(s)',
                        icono: Icons.payments_outlined,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _CifraVAMIQ(
                        titulo: 'Productos',
                        valor: '${r.productosActivos}',
                        detalle: 'activos',
                        icono: Icons.medication_outlined,
                      ),
                    ),
                  ]),
                  const SizedBox(height: 12),
                  Row(children: [
                    Expanded(
                      child: _CifraVAMIQ(
                        titulo: 'Stock bajo',
                        valor: '${r.stockBajo.length}',
                        detalle: 'productos',
                        icono: Icons.trending_down,
                        color: Colors.orange.shade800,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _CifraVAMIQ(
                        titulo: 'Por vencer',
                        valor: '${r.porVencer.length}',
                        detalle: 'en 30 días',
                        icono: Icons.hourglass_bottom,
                        color: Colors.amber.shade900,
                      ),
                    ),
                  ]),
                  if (r.vencidos.isNotEmpty) ...[
                    _tituloVAMIQ('Vencidos (no se pueden vender)'),
                    ...r.vencidos.map((l) => _filaLoteVAMIQ(l, vencido: true)),
                  ],
                  if (r.porVencer.isNotEmpty) ...[
                    _tituloVAMIQ('Por vencer en 30 días'),
                    ...r.porVencer.take(10).map((l) => _filaLoteVAMIQ(l)),
                  ],
                  if (r.stockBajo.isNotEmpty) ...[
                    _tituloVAMIQ('Stock bajo'),
                    ...r.stockBajo.take(10).map((p) => ListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          leading: Icon(Icons.warning_amber_rounded,
                              color: Colors.orange.shade800),
                          title: Text(p.nombre),
                          subtitle: Text('Mínimo: ${p.stockMinimo}'),
                          trailing: Text('${p.stock} und',
                              style:
                                  const TextStyle(fontWeight: FontWeight.bold)),
                        )),
                  ],
                  if (r.productosActivos > 0 &&
                      r.vencidos.isEmpty &&
                      r.porVencer.isEmpty &&
                      r.stockBajo.isEmpty)
                    const Padding(
                      padding: EdgeInsets.only(top: 24),
                      child: Center(child: Text('Todo en orden: sin alertas.')),
                    ),
                ],
              ),
            ),
    );
  }

  Widget _vacioVAMIQ() => Card(
        margin: const EdgeInsets.only(bottom: 16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Aún no hay productos.',
                  style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              const Text(
                  'Cree el primero en la pestaña Productos o cargue datos de ejemplo para probar.'),
              const SizedBox(height: 8),
              FilledButton.icon(
                onPressed: _cargarEjemploVAMIQ,
                icon: const Icon(Icons.science_outlined),
                label: const Text('Cargar datos de ejemplo'),
              ),
            ],
          ),
        ),
      );

  Widget _tituloVAMIQ(String t) => Padding(
        padding: const EdgeInsets.only(top: 20, bottom: 4),
        child: Text(t, style: Theme.of(context).textTheme.titleMedium),
      );

  Widget _filaLoteVAMIQ(LoteVAMIQ l, {bool vencido = false}) {
    final dias = FechaVAMIQ.diasHastaVAMIQ(l.vencimiento, DateTime.now());
    return ListTile(
      dense: true,
      contentPadding: EdgeInsets.zero,
      leading: Icon(vencido ? Icons.error_outline : Icons.schedule,
          color: vencido ? Colors.red.shade700 : Colors.amber.shade900),
      title: Text(l.productoNombre),
      subtitle: Text(
          'Lote ${l.numero} · vence ${FechaVAMIQ.mostrarVAMIQ(l.vencimiento)} · ${l.cantidad} und'),
      trailing: Text(vencido ? 'Vencido' : '$dias d',
          style: const TextStyle(fontWeight: FontWeight.bold)),
    );
  }
}

class _CifraVAMIQ extends StatelessWidget {
  final String titulo;
  final String valor;
  final String detalle;
  final IconData icono;
  final Color? color;

  const _CifraVAMIQ({
    required this.titulo,
    required this.valor,
    required this.detalle,
    required this.icono,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final c = color ?? Theme.of(context).colorScheme.primary;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Icon(icono, size: 18, color: c),
              const SizedBox(width: 6),
              Expanded(child: Text(titulo, overflow: TextOverflow.ellipsis)),
            ]),
            const SizedBox(height: 8),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(valor,
                  style: TextStyle(
                      fontSize: 24, fontWeight: FontWeight.bold, color: c)),
            ),
            Text(detalle, style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}
