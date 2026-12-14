import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

/// Base de datos local (SQLite) del celular. Funciona sin internet.
class BaseDatosVAMIQ {
  static final BaseDatosVAMIQ instanciaVAMIQ = BaseDatosVAMIQ._();
  BaseDatosVAMIQ._();

  Database? _db;

  Future<Database> obtenerVAMIQ() async {
    final abierta = _db;
    if (abierta != null) return abierta;
    final ruta = join(await getDatabasesPath(), 'novafarma_movil.db');
    final db = await openDatabase(
      ruta,
      version: 1,
      onConfigure: (d) async {
        await d.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: _crearVAMIQ,
    );
    _db = db;
    return db;
  }

  Future<void> _crearVAMIQ(Database db, int version) async {
    await db.execute('''
      CREATE TABLE productos (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        codigo TEXT NOT NULL UNIQUE,
        nombre TEXT NOT NULL,
        laboratorio TEXT NOT NULL DEFAULT '',
        precio_centimos INTEGER NOT NULL CHECK (precio_centimos >= 0),
        stock_minimo INTEGER NOT NULL DEFAULT 0 CHECK (stock_minimo >= 0),
        activo INTEGER NOT NULL DEFAULT 1
      )''');
    await db.execute('''
      CREATE TABLE lotes (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        producto_id INTEGER NOT NULL REFERENCES productos(id),
        numero_lote TEXT NOT NULL,
        vencimiento TEXT NOT NULL,
        cantidad INTEGER NOT NULL CHECK (cantidad >= 0),
        UNIQUE (producto_id, numero_lote)
      )''');
    await db.execute('''
      CREATE TABLE ventas (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        fecha TEXT NOT NULL,
        base_centimos INTEGER NOT NULL,
        igv_centimos INTEGER NOT NULL,
        total_centimos INTEGER NOT NULL
      )''');
    await db.execute('''
      CREATE TABLE venta_items (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        venta_id INTEGER NOT NULL REFERENCES ventas(id),
        producto_id INTEGER NOT NULL REFERENCES productos(id),
        nombre TEXT NOT NULL,
        cantidad INTEGER NOT NULL CHECK (cantidad > 0),
        precio_unitario_centimos INTEGER NOT NULL
      )''');
    // Kardex: toda entrada, salida o ajuste queda registrado.
    await db.execute('''
      CREATE TABLE kardex (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        producto_id INTEGER NOT NULL REFERENCES productos(id),
        lote_id INTEGER REFERENCES lotes(id),
        tipo TEXT NOT NULL,
        cantidad INTEGER NOT NULL,
        fecha TEXT NOT NULL,
        detalle TEXT NOT NULL DEFAULT ''
      )''');
    await db.execute('CREATE INDEX idx_lotes_producto ON lotes(producto_id)');
    await db.execute('CREATE INDEX idx_items_venta ON venta_items(venta_id)');
  }
}
