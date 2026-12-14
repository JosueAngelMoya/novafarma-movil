import 'package:sqflite/sqflite.dart';

import '../logica/fefo.dart';
import '../modelos/modelos.dart';
import '../util/dinero.dart';
import '../util/fecha.dart';
import 'base_datos.dart';

class RepositorioVAMIQ {
  static final RepositorioVAMIQ instanciaVAMIQ = RepositorioVAMIQ._();
  RepositorioVAMIQ._();

  Future<Database> get _db => BaseDatosVAMIQ.instanciaVAMIQ.obtenerVAMIQ();

  static const String _selectProductos = '''
    SELECT p.*,
      COALESCE((SELECT SUM(l.cantidad) FROM lotes l
                WHERE l.producto_id = p.id AND l.vencimiento >= ?), 0) AS stock
    FROM productos p''';

  // ---------------------------------------------------------------- productos

  Future<List<ProductoVAMIQ>> listarProductosVAMIQ({String texto = ''}) async {
    final db = await _db;
    final hoy = FechaVAMIQ.aIsoVAMIQ(DateTime.now());
    final like = '%${texto.trim()}%';
    final filas = await db.rawQuery(
      '$_selectProductos WHERE p.activo = 1 AND '
      '(p.nombre LIKE ? OR p.codigo LIKE ? OR p.laboratorio LIKE ?) '
      'ORDER BY p.nombre COLLATE NOCASE',
      [hoy, like, like, like],
    );
    return filas.map(ProductoVAMIQ.desdeMapaVAMIQ).toList();
  }

  Future<ProductoVAMIQ?> obtenerProductoVAMIQ(int id) async {
    final db = await _db;
    final hoy = FechaVAMIQ.aIsoVAMIQ(DateTime.now());
    final filas =
        await db.rawQuery('$_selectProductos WHERE p.id = ?', [hoy, id]);
    return filas.isEmpty ? null : ProductoVAMIQ.desdeMapaVAMIQ(filas.first);
  }

  Future<int> guardarProductoVAMIQ(ProductoVAMIQ p) async {
    final db = await _db;
    final datos = <String, Object?>{
      'codigo': p.codigo.trim(),
      'nombre': p.nombre.trim(),
      'laboratorio': p.laboratorio.trim(),
      'precio_centimos': p.precioCentimos,
      'stock_minimo': p.stockMinimo,
    };
    try {
      if (p.id == null) {
        return await db.insert('productos', datos);
      }
      await db.update('productos', datos, where: 'id = ?', whereArgs: [p.id]);
      return p.id!;
    } on DatabaseException catch (e) {
      if (e.isUniqueConstraintError()) {
        throw const ErrorNegocioVAMIQ('Ya existe un producto con ese código.');
      }
      rethrow;
    }
  }

  /// No se borra: se desactiva para conservar el historial de ventas.
  Future<void> desactivarProductoVAMIQ(int id) async {
    final db = await _db;
    await db.update('productos', {'activo': 0},
        where: 'id = ?', whereArgs: [id]);
  }

  // -------------------------------------------------------------------- lotes

  Future<List<LoteVAMIQ>> listarLotesVAMIQ(int productoId) async {
    final db = await _db;
    final filas = await db.query('lotes',
        where: 'producto_id = ?',
        whereArgs: [productoId],
        orderBy: 'vencimiento ASC, id ASC');
    return filas.map(LoteVAMIQ.desdeMapaVAMIQ).toList();
  }

  Future<void> agregarLoteVAMIQ({
    required int productoId,
    required String numero,
    required String vencimientoIso,
    required int cantidad,
  }) async {
    if (numero.trim().isEmpty) {
      throw const ErrorNegocioVAMIQ('Escriba el número de lote.');
    }
    if (cantidad <= 0) {
      throw const ErrorNegocioVAMIQ('La cantidad debe ser mayor que cero.');
    }
    final db = await _db;
    await db.transaction((txn) async {
      final existe = await txn.query('lotes',
          where: 'producto_id = ? AND numero_lote = ?',
          whereArgs: [productoId, numero.trim()]);
      if (existe.isNotEmpty) {
        throw const ErrorNegocioVAMIQ(
            'Ese número de lote ya existe para este producto.');
      }
      final loteId = await txn.insert('lotes', {
        'producto_id': productoId,
        'numero_lote': numero.trim(),
        'vencimiento': vencimientoIso,
        'cantidad': cantidad,
      });
      await txn.insert('kardex', {
        'producto_id': productoId,
        'lote_id': loteId,
        'tipo': 'ENTRADA',
        'cantidad': cantidad,
        'fecha': FechaVAMIQ.aIsoHoraVAMIQ(DateTime.now()),
        'detalle': 'Ingreso de lote ${numero.trim()}',
      });
    });
  }

  /// Corrige la cantidad de un lote (conteo físico). Queda en el kardex.
  Future<void> ajustarLoteVAMIQ(int loteId, int nuevaCantidad) async {
    if (nuevaCantidad < 0) {
      throw const ErrorNegocioVAMIQ('La cantidad no puede ser negativa.');
    }
    final db = await _db;
    await db.transaction((txn) async {
      final filas =
          await txn.query('lotes', where: 'id = ?', whereArgs: [loteId]);
      if (filas.isEmpty) return;
      final actual = filas.first['cantidad'] as int;
      final productoId = filas.first['producto_id'] as int;
      if (actual == nuevaCantidad) return;
      await txn.update('lotes', {'cantidad': nuevaCantidad},
          where: 'id = ?', whereArgs: [loteId]);
      await txn.insert('kardex', {
        'producto_id': productoId,
        'lote_id': loteId,
        'tipo': 'AJUSTE',
        'cantidad': nuevaCantidad - actual,
        'fecha': FechaVAMIQ.aIsoHoraVAMIQ(DateTime.now()),
        'detalle': 'Ajuste de $actual a $nuevaCantidad',
      });
    });
  }

  // ------------------------------------------------------------------- ventas

  /// Registra la venta descontando stock por FEFO, todo en una transacción:
  /// si algo falla no se guarda nada.
  Future<int> registrarVentaVAMIQ(List<ItemVentaVAMIQ> items) async {
    if (items.isEmpty) {
      throw const ErrorNegocioVAMIQ('Agregue al menos un producto.');
    }
    final db = await _db;
    final ahora = DateTime.now();
    final hoy = FechaVAMIQ.aIsoVAMIQ(ahora);
    final fecha = FechaVAMIQ.aIsoHoraVAMIQ(ahora);

    return db.transaction<int>((txn) async {
      var total = 0;
      for (final it in items) {
        total += it.subtotalCentimos;
      }
      final ventaId = await txn.insert('ventas', {
        'fecha': fecha,
        'base_centimos': DineroVAMIQ.baseSinIgvVAMIQ(total),
        'igv_centimos': DineroVAMIQ.igvDeVAMIQ(total),
        'total_centimos': total,
      });

      for (final it in items) {
        final filas = await txn.query('lotes',
            where: 'producto_id = ? AND vencimiento >= ? AND cantidad > 0',
            whereArgs: [it.productoId, hoy]);
        final lotes = filas
            .map((m) => LoteStockVAMIQ(
                m['id'] as int, m['vencimiento'] as String, m['cantidad'] as int))
            .toList();
        final reparto = FefoVAMIQ.repartirVAMIQ(lotes, it.cantidad);
        if (reparto == null) {
          throw ErrorNegocioVAMIQ('Stock insuficiente de ${it.nombre}.');
        }
        for (final a in reparto) {
          await txn.rawUpdate(
              'UPDATE lotes SET cantidad = cantidad - ? WHERE id = ?',
              [a.cantidad, a.loteId]);
          await txn.insert('kardex', {
            'producto_id': it.productoId,
            'lote_id': a.loteId,
            'tipo': 'VENTA',
            'cantidad': -a.cantidad,
            'fecha': fecha,
            'detalle': 'Venta #$ventaId',
          });
        }
        await txn.insert('venta_items', {
          'venta_id': ventaId,
          'producto_id': it.productoId,
          'nombre': it.nombre,
          'cantidad': it.cantidad,
          'precio_unitario_centimos': it.precioUnitarioCentimos,
        });
      }
      return ventaId;
    });
  }

  Future<List<VentaVAMIQ>> listarVentasVAMIQ({int limite = 100}) async {
    final db = await _db;
    final ventas =
        await db.query('ventas', orderBy: 'id DESC', limit: limite);
    if (ventas.isEmpty) return <VentaVAMIQ>[];
    final ids = ventas.map((v) => v['id'] as int).toList();
    final marcas = List.filled(ids.length, '?').join(',');
    final filas = await db.rawQuery(
        'SELECT * FROM venta_items WHERE venta_id IN ($marcas) ORDER BY id', ids);
    final porVenta = <int, List<ItemVentaVAMIQ>>{};
    for (final f in filas) {
      porVenta.putIfAbsent(f['venta_id'] as int, () => <ItemVentaVAMIQ>[]).add(
            ItemVentaVAMIQ(
              productoId: f['producto_id'] as int,
              nombre: f['nombre'] as String,
              cantidad: f['cantidad'] as int,
              precioUnitarioCentimos: f['precio_unitario_centimos'] as int,
            ),
          );
    }
    return ventas
        .map((v) => VentaVAMIQ(
              id: v['id'] as int,
              fecha: v['fecha'] as String,
              baseCentimos: v['base_centimos'] as int,
              igvCentimos: v['igv_centimos'] as int,
              totalCentimos: v['total_centimos'] as int,
              items: porVenta[v['id'] as int] ?? <ItemVentaVAMIQ>[],
            ))
        .toList();
  }

  // ------------------------------------------------------------------- inicio

  Future<ResumenInicioVAMIQ> resumenVAMIQ({int diasPorVencer = 30}) async {
    final db = await _db;
    final ahora = DateTime.now();
    final hoy = FechaVAMIQ.aIsoVAMIQ(ahora);
    final limite =
        FechaVAMIQ.aIsoVAMIQ(ahora.add(Duration(days: diasPorVencer)));

    final v = await db.rawQuery(
        "SELECT COALESCE(SUM(total_centimos), 0) AS total, COUNT(*) AS n "
        "FROM ventas WHERE fecha LIKE ?",
        ['$hoy%']);
    final cuenta = await db
        .rawQuery('SELECT COUNT(*) AS n FROM productos WHERE activo = 1');

    final productos = await listarProductosVAMIQ();
    final bajos = productos.where((p) => p.stockBajoVAMIQ).toList()
      ..sort((a, b) => a.stock.compareTo(b.stock));

    const base = '''
      SELECT l.*, p.nombre AS producto_nombre
      FROM lotes l JOIN productos p ON p.id = l.producto_id
      WHERE p.activo = 1 AND l.cantidad > 0''';
    final porVencer = await db.rawQuery(
        '$base AND l.vencimiento >= ? AND l.vencimiento <= ? '
        'ORDER BY l.vencimiento',
        [hoy, limite]);
    final vencidos = await db.rawQuery(
        '$base AND l.vencimiento < ? ORDER BY l.vencimiento', [hoy]);

    return ResumenInicioVAMIQ(
      ventasHoyCentimos: v.first['total'] as int,
      ventasHoyCantidad: v.first['n'] as int,
      productosActivos: cuenta.first['n'] as int,
      stockBajo: bajos,
      porVencer: porVencer.map(LoteVAMIQ.desdeMapaVAMIQ).toList(),
      vencidos: vencidos.map(LoteVAMIQ.desdeMapaVAMIQ).toList(),
    );
  }

  // ---------------------------------------------------------- datos de ejemplo

  /// Carga productos y lotes de ejemplo para probar la app.
  Future<void> cargarDatosEjemploVAMIQ() async {
    final ahora = DateTime.now();
    String en(int dias) =>
        FechaVAMIQ.aIsoVAMIQ(ahora.add(Duration(days: dias)));

    // (codigo, nombre, laboratorio, precio en céntimos, mínimo, lotes)
    // cada lote: (número, días hasta vencer, cantidad)
    final ejemplos = <_EjemploVAMIQ>[
      _EjemploVAMIQ('PAR500', 'Paracetamol 500 mg x 100', 'Lab. Andina', 1500, 20,
          [_LoteEjVAMIQ('L-101', 400, 120), _LoteEjVAMIQ('L-102', 20, 30)]),
      _EjemploVAMIQ('IBU400', 'Ibuprofeno 400 mg x 100', 'Lab. Pacífico', 3200, 15,
          [_LoteEjVAMIQ('L-201', 300, 40)]),
      _EjemploVAMIQ('AMX500', 'Amoxicilina 500 mg x 20', 'Lab. Andina', 2800, 10,
          [_LoteEjVAMIQ('L-301', 180, 8)]),
      _EjemploVAMIQ('LOR010', 'Loratadina 10 mg x 10', 'Lab. Sierra', 900, 12,
          [_LoteEjVAMIQ('L-401', 25, 60)]),
      _EjemploVAMIQ('OME020', 'Omeprazol 20 mg x 14', 'Lab. Pacífico', 1800, 10,
          [_LoteEjVAMIQ('L-501', 500, 3)]),
      _EjemploVAMIQ('SUE001', 'Suero oral sobre', 'Lab. Sierra', 350, 30,
          [_LoteEjVAMIQ('L-601', 90, 150), _LoteEjVAMIQ('L-602', -10, 12)]),
      _EjemploVAMIQ('ALC070', 'Alcohol 70° 250 ml', 'Lab. Costa', 650, 10,
          [_LoteEjVAMIQ('L-701', 700, 45)]),
      _EjemploVAMIQ('VTC100', 'Vitamina C 1 g x 10', 'Lab. Costa', 1200, 10,
          [_LoteEjVAMIQ('L-801', 15, 25)]),
    ];

    for (final e in ejemplos) {
      final id = await guardarProductoVAMIQ(ProductoVAMIQ(
        codigo: e.codigo,
        nombre: e.nombre,
        laboratorio: e.laboratorio,
        precioCentimos: e.precio,
        stockMinimo: e.minimo,
      ));
      for (final l in e.lotes) {
        await _loteEjemploVAMIQ(id, l.numero, en(l.dias), l.cantidad);
      }
    }
  }

  Future<void> _loteEjemploVAMIQ(
      int productoId, String numero, String venc, int cant) async {
    await agregarLoteVAMIQ(
        productoId: productoId,
        numero: numero,
        vencimientoIso: venc,
        cantidad: cant);
  }
}

class _LoteEjVAMIQ {
  final String numero;
  final int dias;
  final int cantidad;
  const _LoteEjVAMIQ(this.numero, this.dias, this.cantidad);
}

class _EjemploVAMIQ {
  final String codigo;
  final String nombre;
  final String laboratorio;
  final int precio;
  final int minimo;
  final List<_LoteEjVAMIQ> lotes;
  const _EjemploVAMIQ(this.codigo, this.nombre, this.laboratorio, this.precio,
      this.minimo, this.lotes);
}
