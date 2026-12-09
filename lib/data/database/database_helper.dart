import 'dart:io';

import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../../core/constants/app_constants.dart';

/// Configuración de SQLite (singleton). Todo se guarda en el teléfono,
/// por lo que la app funciona 100 % sin conexión a Internet.
class DatabaseHelper {
  DatabaseHelper._({DatabaseFactory? factory, String? ruta})
      : _factory = factory ?? databaseFactory,
        _rutaFija = ruta;

  static final DatabaseHelper instance = DatabaseHelper._();

  DatabaseHelper({String nombre = AppConstants.dbName}) : this._(ruta: nombre);

  /// Solo para pruebas: base en memoria o en otra ruta (sqflite_common_ffi).
  DatabaseHelper.paraPruebas(DatabaseFactory factory, String ruta)
      : this._(factory: factory, ruta: ruta);

  final DatabaseFactory _factory;
  final String? _rutaFija;
  Database? _db;

  Future<Database> get database async => _db ??= await _abrir();

  Future<String> get ruta async {
    final rutaFija = _rutaFija;
    if (rutaFija != null &&
        (isAbsolute(rutaFija) || rutaFija == inMemoryDatabasePath)) {
      return rutaFija;
    }
    return join(
        await _factory.getDatabasesPath(), rutaFija ?? AppConstants.dbName);
  }

  Future<Database> _abrir() async {
    return _factory.openDatabase(
      await ruta,
      options: OpenDatabaseOptions(
        version: AppConstants.dbVersion,
        onConfigure: _configurar,
        onCreate: _crear,
        onUpgrade: _actualizar,
      ),
    );
  }

  /// SQLite trae las llaves foráneas apagadas; se activan en cada conexión.
  Future<void> _configurar(Database db) async {
    await db.execute('PRAGMA foreign_keys = ON');
  }

  Future<void> _crear(Database db, int version) async {
    await _crearTablas(db);
    await _sembrarCategorias(db);
  }

  /// Migraciones. sqflite ejecuta este método dentro de una transacción:
  /// si algo falla, la base queda en la versión anterior.
  Future<void> _actualizar(Database db, int anterior, int nueva) async {
    if (anterior < 2) {
      await _migrarAV2(db);
      return;
    }
    final columnas =
        await db.rawQuery('PRAGMA table_info(${AppConstants.tablaProductos})');
    if (columnas.any((fila) => fila['name'] == 'categoria_id')) {
      final compra =
          await db.rawQuery('PRAGMA table_info(${AppConstants.tablaCompras})');
      if (!compra.any((fila) => fila['name'] == 'fecha_recepcion')) {
        await db.execute(
            'ALTER TABLE ${AppConstants.tablaCompras} ADD COLUMN fecha_recepcion TEXT');
        // En el contrato base todas las compras existentes son recepciones.
        await db.execute(
            'UPDATE ${AppConstants.tablaCompras} SET fecha_recepcion = fecha');
      }
      return;
    }
    await _migrarInventarioLocal(db);
  }

  Future<void> _migrarInventarioLocal(Database db) async {
    // Estos nombres identifican únicamente las tablas del esquema anterior.
    const ordenDeBorrado = [
      'movimientos_inventario',
      'pagos_proveedor',
      'detalle_compra',
      'detalle_venta',
      'detalle_ventas', // v2 del módulo de ventas rápido (rama de Inventario)
      'compras',
      'ventas',
      'productos',
      'proveedores',
    ];
    final filas = await db.query('sqlite_master',
        columns: ['name'], where: 'type = ?', whereArgs: ['table']);
    final existentes = filas.map((fila) => fila['name']).toSet();
    final tablas = ordenDeBorrado.where(existentes.contains).toList();
    for (final tabla in tablas) {
      await db.execute('ALTER TABLE $tabla RENAME TO previo_$tabla');
    }
    await _crearTablas(db);
    await _sembrarCategorias(db);
    await db.execute('''
      INSERT OR IGNORE INTO ${AppConstants.tablaCategorias} (nombre)
      SELECT DISTINCT categoria FROM previo_productos
    ''');
    await db.execute('''
      INSERT INTO ${AppConstants.tablaProductos}
        (id, nombre, categoria_id, costo, stock, creado_en)
      SELECT p.id, p.nombre, c.id, p.costo, p.stock, p.creado_en
      FROM previo_productos p
      JOIN ${AppConstants.tablaCategorias} c ON c.nombre = p.categoria
    ''');
    if (existentes.contains('proveedores')) {
      await db.execute('''
        INSERT INTO ${AppConstants.tablaProveedores} (id, nombre, telefono, contacto)
        SELECT id, nombre, telefono, contacto FROM previo_proveedores
      ''');
    }
    if (existentes.contains('compras')) {
      await db.execute('''
        INSERT INTO ${AppConstants.tablaCompras}
          (id, proveedor_id, fecha, fecha_entrega, fecha_recepcion, total)
        SELECT c.id, c.proveedor_id, c.fecha, c.fecha_entrega, c.fecha_recepcion,
          (SELECT COALESCE(SUM(d.cantidad * d.costo_centavos), 0) / 100.0
           FROM previo_detalle_compra d WHERE d.compra_id = c.id)
        FROM previo_compras c
      ''');
      await db.execute('''
        INSERT INTO ${AppConstants.tablaDetallesCompra}
          (compra_id, producto_id, cantidad, costo_unitario, subtotal)
        SELECT compra_id, producto_id, cantidad, costo_centavos / 100.0,
          cantidad * costo_centavos / 100.0 FROM previo_detalle_compra
      ''');
      await db.execute('''
        INSERT INTO ${AppConstants.tablaPagos}
          (id, proveedor_id, compra_id, fecha, monto, metodo)
        SELECT id, proveedor_id, compra_id, fecha, monto_centavos / 100.0,
          metodo FROM previo_pagos_proveedor
      ''');
    }
    final tieneVentas = existentes.contains('ventas');
    if (tieneVentas && existentes.contains('detalle_ventas')) {
      // Esquema v2 del módulo de ventas rápido: precios en córdobas y sin
      // costo guardado; se usa el costo actual del producto como referencia.
      await db.execute('''
        INSERT INTO ${AppConstants.tablaVentas} (id, fecha, total)
        SELECT id, fecha, total FROM previo_ventas
      ''');
      await db.execute('''
        INSERT INTO ${AppConstants.tablaDetallesVenta}
          (venta_id, producto_id, cantidad, precio_unitario, costo_unitario)
        SELECT d.venta_id, d.producto_id, d.cantidad, d.precio_unitario,
          p.costo
        FROM previo_detalle_ventas d
        JOIN ${AppConstants.tablaProductos} p ON p.id = d.producto_id
      ''');
      // Ese esquema no tenía llaves foráneas activas: se omiten líneas de
      // productos que ya fueron borrados, para no romper las nuevas.
      await db.execute('''
        INSERT INTO ${AppConstants.tablaMovimientos}
          (producto_id, venta_id, tipo, origen, cantidad, fecha)
        SELECT d.producto_id, d.venta_id, 'salida', 'venta', d.cantidad, v.fecha
        FROM previo_detalle_ventas d
        JOIN previo_ventas v ON v.id = d.venta_id
        JOIN ${AppConstants.tablaProductos} p ON p.id = d.producto_id
      ''');
    } else if (tieneVentas) {
      await db.execute('''
        INSERT INTO ${AppConstants.tablaVentas} (id, fecha, total)
        SELECT v.id, v.fecha,
          (SELECT COALESCE(SUM(d.cantidad * d.precio_centavos), 0) / 100.0
           FROM previo_detalle_venta d WHERE d.venta_id = v.id)
        FROM previo_ventas v
      ''');
      await db.execute('''
        INSERT INTO ${AppConstants.tablaDetallesVenta}
          (venta_id, producto_id, cantidad, precio_unitario, costo_unitario)
        SELECT venta_id, producto_id, cantidad, precio_centavos / 100.0,
          costo_centavos / 100.0 FROM previo_detalle_venta
      ''');
    }
    if (existentes.contains('movimientos_inventario')) {
      await db.execute('''
        INSERT INTO ${AppConstants.tablaMovimientos}
          (id, producto_id, compra_id, venta_id, tipo, origen, cantidad, fecha)
        SELECT id, producto_id, compra_id, ${tieneVentas ? 'venta_id' : 'NULL'},
          CASE WHEN compra_id IS NULL THEN 'salida' ELSE 'entrada' END,
          CASE WHEN compra_id IS NULL THEN 'venta' ELSE 'compra' END,
          cantidad, fecha FROM previo_movimientos_inventario
      ''');
    }
    for (final tabla in tablas) {
      await db.execute('DROP TABLE previo_$tabla');
    }
  }

  /// v1 tenía solo `productos` con la categoría como texto. Se reconstruye la
  /// tabla con llaves foráneas conservando ids, stock y costos.
  Future<void> _migrarAV2(Database db) async {
    // Primero se renombra la tabla vieja, antes de crear las tablas que
    // apuntan a productos; así sus llaves foráneas no siguen al renombre.
    await db.execute('ALTER TABLE ${AppConstants.tablaProductos} '
        'RENAME TO productos_v1');
    await _crearTablas(db);
    await _sembrarCategorias(db);

    // Categorías escritas a mano que no estén en la lista predefinida.
    await db.execute('''
      INSERT OR IGNORE INTO ${AppConstants.tablaCategorias} (nombre)
      SELECT DISTINCT categoria FROM productos_v1
    ''');
    await db.execute('''
      INSERT INTO ${AppConstants.tablaProductos}
        (id, nombre, categoria_id, costo, stock, creado_en)
      SELECT p.id, p.nombre, c.id, p.costo, p.stock, p.creado_en
      FROM productos_v1 p
      JOIN ${AppConstants.tablaCategorias} c ON c.nombre = p.categoria
    ''');
    await db.execute('DROP TABLE productos_v1');
  }

  Future<void> _sembrarCategorias(Database db) async {
    final lote = db.batch();
    for (final nombre in AppConstants.categorias) {
      lote.insert(
        AppConstants.tablaCategorias,
        {'nombre': nombre},
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );
    }
    await lote.commit(noResult: true);
  }

  /// Esquema de las tablas operativas de la aplicación.
  /// Las fechas se guardan como texto ISO-8601 en hora local.
  Future<void> _crearTablas(Database db) async {
    await db.execute('''
      CREATE TABLE ${AppConstants.tablaCategorias} (
        id      INTEGER PRIMARY KEY AUTOINCREMENT,
        nombre  TEXT    NOT NULL UNIQUE
      )
    ''');
    await db.execute('''
      CREATE TABLE ${AppConstants.tablaProveedores} (
        id        INTEGER PRIMARY KEY AUTOINCREMENT,
        nombre    TEXT    NOT NULL CHECK (length(trim(nombre)) > 0),
        telefono  TEXT,
        contacto  TEXT
      )
    ''');
    await db.execute('''
      CREATE TABLE ${AppConstants.tablaProductos} (
        id            INTEGER PRIMARY KEY AUTOINCREMENT,
        nombre        TEXT    NOT NULL,
        categoria_id  INTEGER NOT NULL
                      REFERENCES ${AppConstants.tablaCategorias}(id),
        proveedor_id  INTEGER
                      REFERENCES ${AppConstants.tablaProveedores}(id)
                      ON DELETE SET NULL,
        costo         REAL    NOT NULL CHECK (costo > 0),
        margen        REAL    NOT NULL DEFAULT 0.20
                      CHECK (margen IN (0.20, 0.30)),
        stock         REAL    NOT NULL DEFAULT 0 CHECK (stock >= 0),
        stock_minimo  INTEGER NOT NULL DEFAULT ${AppConstants.stockBajo}
                      CHECK (stock_minimo >= 0),
        creado_en     TEXT    NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE ${AppConstants.tablaVentas} (
        id     INTEGER PRIMARY KEY AUTOINCREMENT,
        fecha  TEXT    NOT NULL,
        total  REAL    NOT NULL CHECK (total >= 0)
      )
    ''');
    await db.execute('''
      CREATE TABLE ${AppConstants.tablaDetallesVenta} (
        id               INTEGER PRIMARY KEY AUTOINCREMENT,
        venta_id         INTEGER NOT NULL
                         REFERENCES ${AppConstants.tablaVentas}(id),
        producto_id      INTEGER NOT NULL
                         REFERENCES ${AppConstants.tablaProductos}(id),
        cantidad         REAL    NOT NULL CHECK (cantidad > 0),
        precio_unitario  REAL    NOT NULL CHECK (precio_unitario >= 0),
        costo_unitario   REAL    NOT NULL CHECK (costo_unitario >= 0)
      )
    ''');
    await db.execute('''
      CREATE TABLE ${AppConstants.tablaCompras} (
        id             INTEGER PRIMARY KEY AUTOINCREMENT,
        proveedor_id   INTEGER NOT NULL
                       REFERENCES ${AppConstants.tablaProveedores}(id),
        fecha          TEXT    NOT NULL,
        fecha_entrega  TEXT,
        fecha_recepcion TEXT,
        total          REAL    NOT NULL CHECK (total >= 0)
      )
    ''');
    await db.execute('''
      CREATE TABLE ${AppConstants.tablaDetallesCompra} (
        id              INTEGER PRIMARY KEY AUTOINCREMENT,
        compra_id       INTEGER NOT NULL
                        REFERENCES ${AppConstants.tablaCompras}(id),
        producto_id     INTEGER NOT NULL
                        REFERENCES ${AppConstants.tablaProductos}(id),
        cantidad        REAL    NOT NULL CHECK (cantidad > 0),
        costo_unitario  REAL    NOT NULL CHECK (costo_unitario > 0),
        subtotal        REAL    NOT NULL CHECK (subtotal >= 0)
      )
    ''');
    await db.execute('''
      CREATE TABLE ${AppConstants.tablaPagos} (
        id            INTEGER PRIMARY KEY AUTOINCREMENT,
        proveedor_id  INTEGER NOT NULL
                      REFERENCES ${AppConstants.tablaProveedores}(id),
        compra_id     INTEGER
                      REFERENCES ${AppConstants.tablaCompras}(id),
        fecha         TEXT    NOT NULL,
        monto         REAL    NOT NULL CHECK (monto > 0),
        metodo        TEXT    NOT NULL
                      CHECK (metodo IN ('efectivo', 'transferencia', 'otro'))
      )
    ''');
    await db.execute('''
      CREATE TABLE ${AppConstants.tablaMovimientos} (
        id           INTEGER PRIMARY KEY AUTOINCREMENT,
        producto_id  INTEGER NOT NULL
                     REFERENCES ${AppConstants.tablaProductos}(id),
        venta_id     INTEGER REFERENCES ${AppConstants.tablaVentas}(id),
        compra_id    INTEGER REFERENCES ${AppConstants.tablaCompras}(id),
        tipo         TEXT    NOT NULL CHECK (tipo IN ('entrada', 'salida')),
        origen       TEXT    NOT NULL
                     CHECK (origen IN ('venta', 'compra', 'ajuste')),
        cantidad     REAL    NOT NULL CHECK (cantidad > 0),
        fecha        TEXT    NOT NULL
      )
    ''');

    // Índices para las consultas por fecha de los reportes y del historial.
    await db.execute('CREATE INDEX idx_movimientos_producto '
        'ON ${AppConstants.tablaMovimientos}(producto_id)');
    await db.execute('CREATE INDEX idx_detalles_venta_venta '
        'ON ${AppConstants.tablaDetallesVenta}(venta_id)');
    await db.execute('CREATE INDEX idx_detalles_compra_compra '
        'ON ${AppConstants.tablaDetallesCompra}(compra_id)');
    await db.execute(
        'CREATE INDEX idx_ventas_fecha ON ${AppConstants.tablaVentas}(fecha)');
    await db.execute('CREATE INDEX idx_compras_fecha '
        'ON ${AppConstants.tablaCompras}(fecha)');
    await db.execute(
        'CREATE INDEX idx_pagos_fecha ON ${AppConstants.tablaPagos}(fecha)');
  }

  /// Ejecuta [accion] en una sola transacción: si algo lanza una excepción,
  /// SQLite revierte todas las escrituras ("todo o nada").
  Future<T> transaccion<T>(Future<T> Function(Transaction txn) accion) async {
    final db = await database;
    return db.transaction(accion);
  }

  /// Copia de seguridad manual (CU-13): copia el archivo de la base a
  /// [rutaDestino]. Cierra la conexión antes de copiar para que el archivo
  /// quede completo; la próxima consulta la vuelve a abrir.
  Future<File> exportarRespaldo(String rutaDestino) async {
    final origen = await ruta;
    await cerrar();
    return File(origen).copy(rutaDestino);
  }

  Future<void> cerrar() async {
    await _db?.close();
    _db = null;
  }
}
