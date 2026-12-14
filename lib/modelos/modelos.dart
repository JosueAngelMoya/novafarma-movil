class ProductoVAMIQ {
  final int? id;
  final String codigo;
  final String nombre;
  final String laboratorio;
  final int precioCentimos;
  final int stockMinimo;
  final int stock; // unidades vendibles (lotes no vencidos)

  const ProductoVAMIQ({
    this.id,
    required this.codigo,
    required this.nombre,
    this.laboratorio = '',
    required this.precioCentimos,
    this.stockMinimo = 0,
    this.stock = 0,
  });

  bool get stockBajoVAMIQ => stock <= stockMinimo;

  factory ProductoVAMIQ.desdeMapaVAMIQ(Map<String, Object?> m) => ProductoVAMIQ(
        id: m['id'] as int?,
        codigo: m['codigo'] as String,
        nombre: m['nombre'] as String,
        laboratorio: (m['laboratorio'] as String?) ?? '',
        precioCentimos: m['precio_centimos'] as int,
        stockMinimo: (m['stock_minimo'] as int?) ?? 0,
        stock: (m['stock'] as int?) ?? 0,
      );
}

class LoteVAMIQ {
  final int id;
  final int productoId;
  final String productoNombre;
  final String numero;
  final String vencimiento; // ISO
  final int cantidad;

  const LoteVAMIQ({
    required this.id,
    required this.productoId,
    this.productoNombre = '',
    required this.numero,
    required this.vencimiento,
    required this.cantidad,
  });

  factory LoteVAMIQ.desdeMapaVAMIQ(Map<String, Object?> m) => LoteVAMIQ(
        id: m['id'] as int,
        productoId: m['producto_id'] as int,
        productoNombre: (m['producto_nombre'] as String?) ?? '',
        numero: m['numero_lote'] as String,
        vencimiento: m['vencimiento'] as String,
        cantidad: m['cantidad'] as int,
      );
}

class ItemVentaVAMIQ {
  final int productoId;
  final String nombre;
  final int cantidad;
  final int precioUnitarioCentimos;

  const ItemVentaVAMIQ({
    required this.productoId,
    required this.nombre,
    required this.cantidad,
    required this.precioUnitarioCentimos,
  });

  int get subtotalCentimos => cantidad * precioUnitarioCentimos;
}

class VentaVAMIQ {
  final int id;
  final String fecha; // ISO con hora
  final int baseCentimos;
  final int igvCentimos;
  final int totalCentimos;
  final List<ItemVentaVAMIQ> items;

  const VentaVAMIQ({
    required this.id,
    required this.fecha,
    required this.baseCentimos,
    required this.igvCentimos,
    required this.totalCentimos,
    this.items = const <ItemVentaVAMIQ>[],
  });
}

class ResumenInicioVAMIQ {
  final int ventasHoyCentimos;
  final int ventasHoyCantidad;
  final int productosActivos;
  final List<ProductoVAMIQ> stockBajo;
  final List<LoteVAMIQ> porVencer;
  final List<LoteVAMIQ> vencidos;

  const ResumenInicioVAMIQ({
    required this.ventasHoyCentimos,
    required this.ventasHoyCantidad,
    required this.productosActivos,
    required this.stockBajo,
    required this.porVencer,
    required this.vencidos,
  });
}

/// Error de regla de negocio con mensaje listo para mostrar.
class ErrorNegocioVAMIQ implements Exception {
  final String mensaje;
  const ErrorNegocioVAMIQ(this.mensaje);
  @override
  String toString() => mensaje;
}
