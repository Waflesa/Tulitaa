import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:pulperia_tulita/core/constants/app_constants.dart';
import 'package:pulperia_tulita/data/database/database_helper.dart';
import 'package:pulperia_tulita/data/database/movimientos_dao.dart';
import 'package:pulperia_tulita/data/repositories/producto_repository_impl.dart';
import 'package:pulperia_tulita/domain/entities/movimiento_inventario.dart';
import 'package:pulperia_tulita/domain/entities/producto.dart';
import 'package:pulperia_tulita/domain/errors/inventario_exceptions.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();
  final factory = databaseFactoryFfi;

  late Directory carpeta;
  late DatabaseHelper helper;
  late ProductoRepositoryImpl repo;

  setUp(() async {
    carpeta = await Directory.systemTemp.createTemp('tulita_test');
    helper = DatabaseHelper.paraPruebas(
        factory, p.join(carpeta.path, AppConstants.dbName));
    repo = ProductoRepositoryImpl(helper);
  });

  tearDown(() async {
    await helper.cerrar();
    await carpeta.delete(recursive: true);
  });

  Future<int> crearProducto({double stock = 10, String nombre = 'Arroz'}) {
    return repo.insertar(Producto(
      nombre: nombre,
      categoriaId: 1,
      costo: 20,
      stock: stock,
      creadoEn: DateTime(2026, 12, 3),
    ));
  }

  Future<double> stockDe(int id) async {
    final db = await helper.database;
    final filas = await db.query(AppConstants.tablaProductos,
        columns: ['stock'], where: 'id = ?', whereArgs: [id]);
    return (filas.first['stock'] as num).toDouble();
  }

  test('base nueva: siembra categorías y activa llaves foráneas', () async {
    final db = await helper.database;
    final categorias = await repo.obtenerCategorias();
    expect(categorias.map((c) => c.nombre), AppConstants.categorias);

    final fk = await db.rawQuery('PRAGMA foreign_keys');
    expect(fk.first.values.first, 1);
  });

  test('migra la base v1 sin perder productos', () async {
    // Base tal como la dejaba la versión 1 de la app.
    final ruta = await helper.ruta;
    final v1 = await factory.openDatabase(ruta,
        options: OpenDatabaseOptions(
          version: 1,
          onCreate: (db, _) => db.execute('''
            CREATE TABLE productos (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              nombre TEXT NOT NULL,
              costo REAL NOT NULL CHECK (costo > 0),
              categoria TEXT NOT NULL,
              stock INTEGER NOT NULL CHECK (stock >= 0),
              creado_en TEXT NOT NULL)'''),
        ));
    await v1.insert('productos', {
      'id': 7,
      'nombre': 'Frijoles',
      'costo': 30.0,
      'categoria': 'Granos básicos',
      'stock': 12,
      'creado_en': '2026-10-01T08:00:00.000',
    });
    await v1.insert('productos', {
      'id': 9,
      'nombre': 'Hielo',
      'costo': 5.0,
      'categoria': 'Categoría vieja',
      'stock': 0,
      'creado_en': '2026-10-02T08:00:00.000',
    });
    await v1.close();

    final productos = await repo.obtenerTodos();
    expect(productos.map((x) => x.nombre), ['Frijoles', 'Hielo']);

    final frijoles = productos.first;
    expect(frijoles.id, 7);
    expect(frijoles.categoria, 'Granos básicos');
    expect(frijoles.stock, 12);
    expect(frijoles.margen, 0.20);
    expect(frijoles.stockMinimo, AppConstants.stockBajo);
    expect(productos.last.categoria, 'Categoría vieja');

    final db = await helper.database;
    expect(await db.getVersion(), AppConstants.dbVersion);
  });

  test('migra la base v2 del módulo de ventas rápido sin perder ventas',
      () async {
    // Base tal como la dejaba la rama de Inventario + Ventas (v2).
    final ruta = await helper.ruta;
    final v2 = await factory.openDatabase(ruta,
        options: OpenDatabaseOptions(
          version: 2,
          onCreate: (db, _) async {
            await db.execute('''
              CREATE TABLE productos (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                nombre TEXT NOT NULL,
                costo REAL NOT NULL CHECK (costo > 0),
                categoria TEXT NOT NULL,
                stock INTEGER NOT NULL CHECK (stock >= 0),
                creado_en TEXT NOT NULL)''');
            await db.execute('''
              CREATE TABLE ventas (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                fecha TEXT NOT NULL,
                total REAL NOT NULL CHECK (total >= 0))''');
            await db.execute('''
              CREATE TABLE detalle_ventas (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                venta_id INTEGER NOT NULL,
                producto_id INTEGER NOT NULL,
                nombre_producto TEXT NOT NULL,
                cantidad INTEGER NOT NULL CHECK (cantidad > 0),
                precio_unitario REAL NOT NULL CHECK (precio_unitario >= 0),
                subtotal REAL NOT NULL CHECK (subtotal >= 0))''');
          },
        ));
    await v2.insert('productos', {
      'id': 3,
      'nombre': 'Arroz',
      'costo': 20.0,
      'categoria': 'Granos básicos',
      'stock': 8,
      'creado_en': '2026-12-06T08:00:00.000',
    });
    await v2.insert(
        'ventas', {'id': 1, 'fecha': '2026-12-06T10:00:00.000', 'total': 48.0});
    await v2.insert('detalle_ventas', {
      'venta_id': 1,
      'producto_id': 3,
      'nombre_producto': 'Arroz',
      'cantidad': 2,
      'precio_unitario': 24.0,
      'subtotal': 48.0,
    });
    await v2.close();

    final productos = await repo.obtenerTodos();
    expect(productos.single.nombre, 'Arroz');
    expect(productos.single.stock, 8);

    final db = await helper.database;
    expect(await db.getVersion(), AppConstants.dbVersion);
    final ventas = await db.query(AppConstants.tablaVentas);
    expect(ventas.single['total'], 48.0);
    final detalles = await db.query(AppConstants.tablaDetallesVenta);
    expect(detalles.single['precio_unitario'], 24.0);
    expect(detalles.single['costo_unitario'], 20.0);
    final movimientos = await db.query(AppConstants.tablaMovimientos);
    expect(movimientos.single['tipo'], 'salida');
    final viejas = await db
        .query('sqlite_master', where: 'name LIKE ?', whereArgs: ['previo_%']);
    expect(viejas, isEmpty);
  });

  test('una salida mayor al stock se rechaza y no escribe nada (RF-04)',
      () async {
    final id = await crearProducto(stock: 4);

    await expectLater(
      helper.transaccion((txn) => const MovimientosDao().registrar(
            txn,
            MovimientoInventario(
              productoId: id,
              tipo: TipoMovimiento.salida,
              origen: OrigenMovimiento.venta,
              cantidad: 10,
              fecha: DateTime.now(),
            ),
          )),
      throwsA(isA<StockInsuficienteException>()
          .having((e) => e.disponible, 'disponible', 4)),
    );

    expect(await stockDe(id), 4);
    final db = await helper.database;
    expect(await db.query(AppConstants.tablaMovimientos), isEmpty);
  });

  test('el inventario conserva y descuenta cantidades fraccionarias', () async {
    final id = await crearProducto(stock: 2.75);
    final db = await helper.database;

    await helper.transaccion((txn) => const MovimientosDao().registrar(
          txn,
          MovimientoInventario(
            productoId: id,
            tipo: TipoMovimiento.salida,
            origen: OrigenMovimiento.venta,
            cantidad: 1.25,
            fecha: DateTime.now(),
          ),
        ));

    expect(await stockDe(id), 1.5);
    final movimiento = await db.query(AppConstants.tablaMovimientos);
    expect((movimiento.single['cantidad'] as num).toDouble(), 1.25);
  });

  test('si falla una línea, se revierte toda la transacción', () async {
    final arroz = await crearProducto(stock: 10);
    final azucar = await crearProducto(stock: 1, nombre: 'Azúcar');
    MovimientoInventario salida(int id, double cantidad) =>
        MovimientoInventario(
          productoId: id,
          tipo: TipoMovimiento.salida,
          origen: OrigenMovimiento.venta,
          cantidad: cantidad,
          fecha: DateTime.now(),
        );

    await expectLater(
      helper.transaccion((txn) async {
        await const MovimientosDao().registrar(txn, salida(arroz, 3));
        await const MovimientosDao().registrar(txn, salida(azucar, 2));
      }),
      throwsA(isA<StockInsuficienteException>()),
    );
    expect(await stockDe(arroz), 10);
  });

  test('ajuste de stock deja un movimiento de origen "ajuste"', () async {
    final id = await crearProducto(stock: 10);
    final producto = (await repo.obtenerTodos()).firstWhere((x) => x.id == id);

    await repo.ajustarStock(producto, 7);

    expect(await stockDe(id), 7);
    final db = await helper.database;
    final movs = await db.query(AppConstants.tablaMovimientos);
    expect(movs, hasLength(1));
    expect(movs.first['tipo'], 'salida');
    expect(movs.first['origen'], 'ajuste');
    expect(movs.first['cantidad'], 3);
  });

  test('actualizar no cambia el stock', () async {
    final id = await crearProducto(stock: 10);
    final producto = (await repo.obtenerTodos()).firstWhere((x) => x.id == id);

    await repo.actualizar(producto.copyWith(nombre: 'Arroz 1 lb', stock: 99));

    expect(await stockDe(id), 10);
  });

  test('no se elimina un producto con movimientos', () async {
    final id = await crearProducto(stock: 10);
    final producto = (await repo.obtenerTodos()).firstWhere((x) => x.id == id);
    await repo.ajustarStock(producto, 8);

    await expectLater(repo.eliminar(producto),
        throwsA(isA<ProductoConMovimientosException>()));

    final nuevo = await crearProducto(nombre: 'Sal');
    final sal = (await repo.obtenerTodos()).firstWhere((x) => x.id == nuevo);
    expect(await repo.eliminar(sal), 1);
  });

  test('stock bajo: agotados primero', () async {
    await crearProducto(stock: 10, nombre: 'Arroz');
    await crearProducto(stock: 3, nombre: 'Aceite');
    await crearProducto(stock: 0, nombre: 'Café');
    await crearProducto(stock: 5, nombre: 'Leche');

    final alertas = await repo.obtenerConStockBajo();
    expect(alertas.map((x) => x.nombre), ['Café', 'Aceite', 'Leche']);
  });

  test('el motor rechaza valores inválidos (RNF-11)', () async {
    final db = await helper.database;
    final id = await crearProducto();

    // Recargo distinto de 20 % o 30 %.
    await expectLater(
      () => db.update(AppConstants.tablaProductos, {'margen': 0.25},
          where: 'id = ?', whereArgs: [id]),
      throwsA(isA<DatabaseException>()),
    );
    // Proveedor sin nombre.
    await expectLater(
      () => db.insert(AppConstants.tablaProveedores, {'nombre': '  '}),
      throwsA(isA<DatabaseException>()),
    );
    // Pago de monto 0.
    final proveedor = await db
        .insert(AppConstants.tablaProveedores, {'nombre': 'Distribuidora'});
    await expectLater(
      () => db.insert(AppConstants.tablaPagos, {
        'proveedor_id': proveedor,
        'fecha': DateTime.now().toIso8601String(),
        'monto': 0,
        'metodo': 'efectivo',
      }),
      throwsA(isA<DatabaseException>()),
    );
    // Llave foránea hacia un proveedor que no existe.
    await expectLater(
      () => db.insert(AppConstants.tablaCompras, {
        'proveedor_id': 999,
        'fecha': DateTime.now().toIso8601String(),
        'total': 10,
      }),
      throwsA(isA<DatabaseException>()),
    );
  });
}
