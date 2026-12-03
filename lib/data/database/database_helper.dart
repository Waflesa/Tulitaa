import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../../core/constants/app_constants.dart';
import '../../domain/entities/proveedor.dart';

/// Configuración de SQLite (singleton). Todo se guarda en el teléfono,
/// por lo que la app funciona 100 % sin conexión a Internet.
class DatabaseHelper {
  DatabaseHelper({String nombre = AppConstants.dbName}) : _nombre = nombre;
  static final DatabaseHelper instance = DatabaseHelper();

  final String _nombre;
  Database? _db;

  Future<Database> get database async => _db ??= await _abrir();

  Future<Database> _abrir() async {
    final ruta = join(await getDatabasesPath(), _nombre);
    return openDatabase(
      ruta,
      version: AppConstants.dbVersion,
      onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
      onCreate: _crearTablas,
      onUpgrade: _migrar,
    );
  }

  Future<void> _crearTablas(Database db, int version) async {
    await db.execute('''
      CREATE TABLE ${AppConstants.tablaProductos} (
        id          INTEGER PRIMARY KEY AUTOINCREMENT,
        nombre      TEXT    NOT NULL,
        costo       REAL    NOT NULL CHECK (costo > 0),
        categoria   TEXT    NOT NULL,
        stock       INTEGER NOT NULL CHECK (stock >= 0),
        creado_en   TEXT    NOT NULL
      )
    ''');
    await _crearTablaProveedores(db);
    await _crearTablasCompras(db);
    await _crearTablasVentas(db);
  }

  Future<void> _migrar(Database db, int anterior, int nueva) async {
    if (anterior < 2) {
      await _crearTablaProveedores(db);
    }
    if (anterior < 3) {
      await _crearTablasCompras(db);
    }
    if (anterior < 4) {
      await _crearTablasVentas(db);
    }
  }

  Future<void> _crearTablasVentas(Database db) async {
    await db.execute('''
      CREATE TABLE ventas (
        id INTEGER PRIMARY KEY,
        fecha TEXT NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE detalle_venta (
        venta_id INTEGER NOT NULL REFERENCES ventas(id),
        producto_id INTEGER NOT NULL REFERENCES productos(id),
        cantidad INTEGER NOT NULL CHECK (cantidad BETWEEN 1 AND 1000000),
        precio_centavos INTEGER NOT NULL CHECK (precio_centavos >= 0),
        costo_centavos INTEGER NOT NULL CHECK (costo_centavos >= 0),
        PRIMARY KEY (venta_id, producto_id)
      )
    ''');
    await db.execute('CREATE INDEX ventas_fecha ON ventas(fecha)');
    await db.execute(
        'CREATE INDEX detalle_compra_producto ON detalle_compra(producto_id)');
    await db.execute(
        'CREATE INDEX detalle_venta_producto ON detalle_venta(producto_id)');

    // SQLite exige reconstruir la tabla para ampliar la restricción de origen.
    await db
        .execute('ALTER TABLE movimientos_inventario RENAME TO movimientos_v3');
    await db.execute('''
      CREATE TABLE movimientos_inventario (
        id INTEGER PRIMARY KEY,
        producto_id INTEGER NOT NULL REFERENCES productos(id),
        compra_id INTEGER REFERENCES compras(id),
        venta_id INTEGER REFERENCES ventas(id),
        fecha TEXT NOT NULL,
        cantidad INTEGER NOT NULL CHECK (cantidad > 0),
        CHECK ((compra_id IS NOT NULL) <> (venta_id IS NOT NULL)),
        UNIQUE (compra_id, producto_id),
        UNIQUE (venta_id, producto_id)
      )
    ''');
    await db.execute('''
      INSERT INTO movimientos_inventario (id, producto_id, compra_id, fecha, cantidad)
      SELECT id, producto_id, compra_id, fecha, cantidad FROM movimientos_v3
    ''');
    await db.execute('DROP TABLE movimientos_v3');
  }

  Future<void> _crearTablasCompras(Database db) async {
    await db.execute('''
      CREATE TABLE compras (
        id INTEGER PRIMARY KEY,
        proveedor_id INTEGER NOT NULL REFERENCES proveedores(id),
        fecha TEXT NOT NULL,
        fecha_entrega TEXT CHECK (fecha_entrega >= fecha),
        fecha_recepcion TEXT CHECK (fecha_recepcion >= fecha),
        UNIQUE (id, proveedor_id)
      )
    ''');
    await db.execute('''
      CREATE TABLE detalle_compra (
        compra_id INTEGER NOT NULL REFERENCES compras(id),
        producto_id INTEGER NOT NULL REFERENCES productos(id),
        cantidad INTEGER NOT NULL CHECK (cantidad BETWEEN 1 AND 1000000),
        costo_centavos INTEGER NOT NULL
          CHECK (costo_centavos BETWEEN 1 AND 10000000000),
        PRIMARY KEY (compra_id, producto_id)
      )
    ''');
    await db.execute('''
      CREATE TABLE pagos_proveedor (
        id INTEGER PRIMARY KEY,
        proveedor_id INTEGER NOT NULL REFERENCES proveedores(id),
        compra_id INTEGER,
        fecha TEXT NOT NULL,
        monto_centavos INTEGER NOT NULL
          CHECK (monto_centavos BETWEEN 1 AND 10000000000),
        metodo TEXT NOT NULL CHECK (metodo IN ('efectivo','transferencia','otro')),
        FOREIGN KEY (compra_id, proveedor_id) REFERENCES compras(id, proveedor_id)
      )
    ''');
    await db.execute('''
      CREATE TABLE movimientos_inventario (
        id INTEGER PRIMARY KEY,
        producto_id INTEGER NOT NULL REFERENCES productos(id),
        compra_id INTEGER NOT NULL REFERENCES compras(id),
        fecha TEXT NOT NULL,
        cantidad INTEGER NOT NULL CHECK (cantidad > 0),
        UNIQUE (compra_id, producto_id)
      )
    ''');
    await db.execute(
        'CREATE INDEX compras_fecha_recepcion ON compras(fecha_recepcion)');
    await db.execute('CREATE INDEX pagos_fecha ON pagos_proveedor(fecha)');
  }

  Future<void> _crearTablaProveedores(Database db) async {
    await db.execute('''
      CREATE TABLE ${AppConstants.tablaProveedores} (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        nombre TEXT NOT NULL
          CHECK (length(trim(nombre)) BETWEEN 1 AND ${Proveedor.maxNombre}),
        telefono TEXT CHECK (length(telefono) <= ${Proveedor.maxTelefono}),
        contacto TEXT CHECK (length(contacto) <= ${Proveedor.maxContacto})
      )
    ''');
  }

  Future<void> cerrar() async {
    await _db?.close();
    _db = null;
  }
}
