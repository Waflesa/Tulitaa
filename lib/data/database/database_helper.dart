import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../../core/constants/app_constants.dart';

/// Configuración de SQLite (singleton). Todo se guarda en el teléfono,
/// por lo que la app funciona 100 % sin conexión a Internet.
class DatabaseHelper {
  DatabaseHelper._();
  static final DatabaseHelper instance = DatabaseHelper._();

  Database? _db;

  Future<Database> get database async => _db ??= await _abrir();

  Future<Database> _abrir() async {
    final ruta = join(await getDatabasesPath(), AppConstants.dbName);
    return openDatabase(
      ruta,
      version: AppConstants.dbVersion,
      onCreate: _crearTablas,
      onUpgrade: _actualizarTablas,
    );
  }

  Future<void> _crearTablas(Database db, int version) async {
    await _crearTablaProductos(db);
    await _crearTablasVentas(db);
  }

  Future<void> _actualizarTablas(Database db, int vieja, int nueva) async {
    if (vieja < 2) {
      await _crearTablasVentas(db);
    }
  }

  Future<void> _crearTablaProductos(Database db) async {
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
  }

  Future<void> _crearTablasVentas(Database db) async {
    await db.execute('''
      CREATE TABLE ${AppConstants.tablaVentas} (
        id     INTEGER PRIMARY KEY AUTOINCREMENT,
        fecha  TEXT    NOT NULL,
        total  REAL    NOT NULL CHECK (total >= 0)
      )
    ''');

    await db.execute('''
      CREATE TABLE ${AppConstants.tablaDetalleVentas} (
        id              INTEGER PRIMARY KEY AUTOINCREMENT,
        venta_id        INTEGER NOT NULL,
        producto_id     INTEGER NOT NULL,
        nombre_producto TEXT    NOT NULL,
        cantidad        INTEGER NOT NULL CHECK (cantidad > 0),
        precio_unitario REAL    NOT NULL CHECK (precio_unitario >= 0),
        subtotal        REAL    NOT NULL CHECK (subtotal >= 0),
        FOREIGN KEY (venta_id) REFERENCES ${AppConstants.tablaVentas}(id),
        FOREIGN KEY (producto_id) REFERENCES ${AppConstants.tablaProductos}(id)
      )
    ''');
  }

  Future<void> cerrar() async {
    await _db?.close();
    _db = null;
  }
}
