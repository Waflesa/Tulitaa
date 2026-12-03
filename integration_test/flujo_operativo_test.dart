import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path/path.dart' as path;
import 'package:pulperia_tulita/data/database/database_helper.dart';
import 'package:pulperia_tulita/data/repositories/operaciones_repository_impl.dart';
import 'package:pulperia_tulita/data/repositories/producto_repository_impl.dart';
import 'package:pulperia_tulita/data/repositories/ventas_reportes_repository_impl.dart';
import 'package:pulperia_tulita/domain/entities/operacion.dart';
import 'package:pulperia_tulita/domain/entities/proveedor.dart';
import 'package:pulperia_tulita/domain/entities/venta.dart';
import 'package:pulperia_tulita/domain/errors/inventario_exceptions.dart';
import 'package:pulperia_tulita/domain/services/pricing_service.dart';
import 'package:pulperia_tulita/presentation/viewmodels/reporte_viewmodel.dart';
import 'package:sqflite/sqflite.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  _probarMigracionesDeBasesExistentes();

  testWidgets('migra el inventario y concilia compras, ventas y pagos',
      (tester) async {
    final nombre = 'tulita_prueba_${DateTime.now().microsecondsSinceEpoch}.db';
    final ruta = path.join(await getDatabasesPath(), nombre);
    final helper = DatabaseHelper(nombre: nombre);
    addTearDown(() async {
      await helper.cerrar();
      await deleteDatabase(ruta);
    });
    final anterior =
        await openDatabase(ruta, version: 1, onCreate: (db, _) => db.execute('''
        CREATE TABLE productos (
          id INTEGER PRIMARY KEY AUTOINCREMENT, nombre TEXT NOT NULL,
          costo REAL NOT NULL, categoria TEXT NOT NULL,
          stock INTEGER NOT NULL, creado_en TEXT NOT NULL
        )
      '''));
    for (final (producto, stock) in [('Arroz', 12), ('Aceite', 1)]) {
      await anterior.insert('productos', {
        'nombre': producto,
        'stock': stock,
        'costo': 10.50,
        'categoria': 'Abarrotes',
        'creado_en': '2026-12-02T08:00:00',
      });
    }
    await anterior.close();
    final db = await helper.database;
    expect(await db.getVersion(), 5);
    expect(await _stock(db), 12);
    final operaciones = OperacionesRepositoryImpl(helper);
    final productos = ProductoRepositoryImpl(helper);
    final ventas = VentasReportesRepositoryImpl(helper, const PricingService());
    final proveedor =
        await operaciones.insertarProveedor(const Proveedor(nombre: 'Luna'));
    final otro =
        await operaciones.insertarProveedor(const Proveedor(nombre: 'Sol'));
    final jueves = DateTime(2026, 12, 3);
    final viernes = DateTime(2026, 12, 4);
    final lunesSiguiente = DateTime(2026, 12, 7);

    Future<int> comprar(
      List<DetalleCompra> detalles, {
      bool recibida = true,
      DateTime? fecha,
      DateTime? entrega,
    }) =>
        operaciones.registrarCompra(
            Compra(
              proveedorId: proveedor,
              fecha: fecha ?? jueves,
              fechaEntrega: entrega,
              total: detalles.fold(0.0, (suma, linea) => suma + linea.subtotal),
              detalles: detalles,
            ),
            recibida: recibida);

    const arrozCompra =
        DetalleCompra(productoId: 1, cantidad: 20, costoUnitario: 50);
    final id = await comprar([arrozCompra], recibida: false, entrega: viernes);
    final pedido = (await operaciones.obtenerCompras()).single;
    expect(pedido.id, id);
    expect(pedido.fechaEntrega, viernes);
    expect(pedido.fechaRecepcion, isNull);
    expect(await _stock(db), 12);
    expect((await ventas.resumen(jueves, viernes)).compras, 0);

    final arroz =
        (await productos.obtenerTodos()).singleWhere((p) => p.id == 1);
    await expectLater(productos.eliminar(arroz),
        throwsA(isA<ProductoConMovimientosException>()));
    await operaciones.recibirCompra(id, jueves);
    await expectLater(operaciones.recibirCompra(id, jueves),
        throwsA(isA<OperacionInvalida>()));
    expect(await _stock(db), 32);
    expect(await db.query('movimientos_inventario'), hasLength(1));
    await expectLater(
      comprar([
        arrozCompra,
        const DetalleCompra(productoId: 99, cantidad: 1, costoUnitario: 1)
      ]),
      throwsA(isA<DatabaseException>()),
    );
    expect(await operaciones.obtenerCompras(), hasLength(1));
    expect(await _stock(db), 32);

    Future<int> pagar(int proveedorId, double monto,
            {int? compraId, DateTime? fecha}) =>
        operaciones.registrarPago(PagoProveedor(
          proveedorId: proveedorId,
          compraId: compraId,
          fecha: fecha ?? jueves,
          monto: monto,
          metodo: MetodoPago.transferencia,
        ));

    await expectLater(
        pagar(proveedor, 0, compraId: id), throwsA(isA<DatabaseException>()));
    await expectLater(
        pagar(otro, 400, compraId: id), throwsA(isA<OperacionInvalida>()));
    await pagar(proveedor, 400, compraId: id);
    await pagar(proveedor, 1, fecha: lunesSiguiente);
    expect((await operaciones.obtenerPagos()).first.compraId, isNull);

    const arrozVendido = DetalleVenta(
        productoId: 1, cantidad: 3, precioUnitario: 60, costoUnitario: 0);
    await expectLater(
      ventas.registrarVenta([
        arrozVendido,
        const DetalleVenta(
            productoId: 2,
            cantidad: 2,
            precioUnitario: 12.60,
            costoUnitario: 0),
      ], fecha: jueves),
      throwsA(isA<StockInsuficienteException>()),
    );
    expect(await _stock(db), 32);
    expect(await ventas.obtenerVentas(jueves, viernes), isEmpty);
    await ventas.registrarVenta([arrozVendido], fecha: jueves);
    expect(await _stock(db), 29);
    expect(await db.query('movimientos_inventario'), hasLength(2));
    expect(
        (await ventas.obtenerVentas(jueves, viernes))
            .single
            .detalles
            .single
            .costoUnitario,
        50);

    await comprar(
        [const DetalleCompra(productoId: 1, cantidad: 1, costoUnitario: 70)],
        fecha: viernes);
    final resumen = await ventas.resumen(jueves, viernes);
    expect(resumen.compras, 1000);
    expect(resumen.pagos, 400);
    expect(resumen.ingresos, 180);
    expect(resumen.costoVendido, 150);
    expect(resumen.ganancia, 30);
    expect(resumen.flujoCaja, -220);
    final totales = await ventas.totalesPorProveedor(jueves, viernes);
    expect(totales.single.compras, 1000);
    expect(totales.single.pagos, 400);

    final reporte = ReporteViewModel(ventas);
    await reporte.resumen;
    reporte.elegirFecha(jueves);
    await reporte.resumen;
    reporte.elegirPeriodo(PeriodoReporte.semanal);
    final semanal = await reporte.resumen;
    expect(reporte.desde, DateTime(2026, 11, 30));
    expect(reporte.hasta, DateTime(2026, 12, 6));
    expect(semanal.compras, 1070);
    expect(semanal.pagos, 400);
    reporte.dispose();

    await helper.cerrar();
    expect(await _stock(await helper.database), 30);
    expect((await ventas.resumen(jueves, viernes)).ganancia, 30);
  });
}

Future<int> _stock(Database db) async {
  final filas =
      await db.query('productos', columns: ['stock'], where: 'id = 1');
  return filas.single['stock'] as int;
}

void _probarMigracionesDeBasesExistentes() {
  for (final base in [_v2Base, _v4Local]) {
    testWidgets('conserva las operaciones de SQLite v${base.version}',
        (tester) async {
      final nombre =
          'tulita_migracion_${base.version}_${DateTime.now().microsecondsSinceEpoch}.db';
      final ruta = path.join(await getDatabasesPath(), nombre);
      final helper = DatabaseHelper(nombre: nombre);
      addTearDown(() async {
        await helper.cerrar();
        await deleteDatabase(ruta);
      });
      final anterior = await openDatabase(
        ruta,
        version: base.version,
        onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
        onCreate: (db, _) async {
          for (final sql in [...base.esquema, ...base.datos]) {
            await db.execute(sql);
          }
        },
      );
      await anterior.close();
      final db = await helper.database;
      expect(await db.getVersion(), 5);
      expect(await db.rawQuery('PRAGMA integrity_check'), [
        {'integrity_check': 'ok'}
      ]);
      expect(await db.rawQuery('PRAGMA foreign_key_check'), isEmpty);
      final producto =
          (await ProductoRepositoryImpl(helper).obtenerTodos()).single;
      expect(producto.id, 11);
      expect(producto.categoria, 'Abarrotes');
      expect(producto.stock, 29);
      expect(producto.margen, base.version == 2 ? 0.30 : 0.20);
      expect(producto.stockMinimo, base.version == 2 ? 8 : 5);
      final operaciones = OperacionesRepositoryImpl(helper);
      final compras = await operaciones.obtenerCompras();
      expect(compras.singleWhere((c) => c.id == 11).fechaRecepcion,
          DateTime(2026, 12, 3));
      expect((await operaciones.obtenerPagos()).single.compraId, 11);
      if (base.version == 4) {
        expect(compras.singleWhere((c) => c.id == 12).fechaRecepcion, isNull);
      }
      final ventas =
          VentasReportesRepositoryImpl(helper, const PricingService());
      final resumen =
          await ventas.resumen(DateTime(2026, 12, 3), DateTime(2026, 12, 4));
      expect(resumen.compras, 1000);
      expect(resumen.pagos, 400);
      expect(resumen.ingresos, 180);
      expect(resumen.ganancia, 30);
      final movimientos =
          await db.query('movimientos_inventario', orderBy: 'id');
      expect(movimientos.first['tipo'], 'entrada');
      expect(movimientos[1]['tipo'], 'salida');
      expect(movimientos.length, base.version == 2 ? 3 : 2);
    });
  }
}

typedef _BaseAnterior = ({
  int version,
  List<String> esquema,
  List<String> datos
});

const _BaseAnterior _v2Base = (
  version: 2,
  esquema: [
    '''CREATE TABLE categorias (
        id      INTEGER PRIMARY KEY AUTOINCREMENT,
        nombre  TEXT    NOT NULL UNIQUE
      )''',
    '''CREATE TABLE proveedores (
        id        INTEGER PRIMARY KEY AUTOINCREMENT,
        nombre    TEXT    NOT NULL CHECK (length(trim(nombre)) > 0),
        telefono  TEXT,
        contacto  TEXT
      )''',
    '''CREATE TABLE productos (
        id            INTEGER PRIMARY KEY AUTOINCREMENT,
        nombre        TEXT    NOT NULL,
        categoria_id  INTEGER NOT NULL
                      REFERENCES categorias(id),
        proveedor_id  INTEGER
                      REFERENCES proveedores(id)
                      ON DELETE SET NULL,
        costo         REAL    NOT NULL CHECK (costo > 0),
        margen        REAL    NOT NULL DEFAULT 0.20
                      CHECK (margen IN (0.20, 0.30)),
        stock         INTEGER NOT NULL DEFAULT 0 CHECK (stock >= 0),
        stock_minimo  INTEGER NOT NULL DEFAULT 5
                      CHECK (stock_minimo >= 0),
        creado_en     TEXT    NOT NULL
      )''',
    '''CREATE TABLE ventas (
        id     INTEGER PRIMARY KEY AUTOINCREMENT,
        fecha  TEXT    NOT NULL,
        total  REAL    NOT NULL CHECK (total >= 0)
      )''',
    '''CREATE TABLE detalles_venta (
        id               INTEGER PRIMARY KEY AUTOINCREMENT,
        venta_id         INTEGER NOT NULL
                         REFERENCES ventas(id),
        producto_id      INTEGER NOT NULL
                         REFERENCES productos(id),
        cantidad         INTEGER NOT NULL CHECK (cantidad > 0),
        precio_unitario  REAL    NOT NULL CHECK (precio_unitario >= 0),
        costo_unitario   REAL    NOT NULL CHECK (costo_unitario >= 0)
      )''',
    '''CREATE TABLE compras (
        id             INTEGER PRIMARY KEY AUTOINCREMENT,
        proveedor_id   INTEGER NOT NULL
                       REFERENCES proveedores(id),
        fecha          TEXT    NOT NULL,
        fecha_entrega  TEXT,
        total          REAL    NOT NULL CHECK (total >= 0)
      )''',
    '''CREATE TABLE detalles_compra (
        id              INTEGER PRIMARY KEY AUTOINCREMENT,
        compra_id       INTEGER NOT NULL
                        REFERENCES compras(id),
        producto_id     INTEGER NOT NULL
                        REFERENCES productos(id),
        cantidad        INTEGER NOT NULL CHECK (cantidad > 0),
        costo_unitario  REAL    NOT NULL CHECK (costo_unitario > 0),
        subtotal        REAL    NOT NULL CHECK (subtotal >= 0)
      )''',
    '''CREATE TABLE pagos_proveedor (
        id            INTEGER PRIMARY KEY AUTOINCREMENT,
        proveedor_id  INTEGER NOT NULL
                      REFERENCES proveedores(id),
        compra_id     INTEGER
                      REFERENCES compras(id),
        fecha         TEXT    NOT NULL,
        monto         REAL    NOT NULL CHECK (monto > 0),
        metodo        TEXT    NOT NULL
                      CHECK (metodo IN ('efectivo', 'transferencia', 'otro'))
      )''',
    '''CREATE TABLE movimientos_inventario (
        id           INTEGER PRIMARY KEY AUTOINCREMENT,
        producto_id  INTEGER NOT NULL
                     REFERENCES productos(id),
        venta_id     INTEGER REFERENCES ventas(id),
        compra_id    INTEGER REFERENCES compras(id),
        tipo         TEXT    NOT NULL CHECK (tipo IN ('entrada', 'salida')),
        origen       TEXT    NOT NULL
                     CHECK (origen IN ('venta', 'compra', 'ajuste')),
        cantidad     INTEGER NOT NULL CHECK (cantidad > 0),
        fecha        TEXT    NOT NULL
      )''',
  ],
  datos: [
    "INSERT INTO categorias (id, nombre) VALUES (1, 'Abarrotes')",
    "INSERT INTO proveedores (id, nombre) VALUES (7, 'Luna')",
    "INSERT INTO productos (id,nombre,categoria_id,proveedor_id,costo,margen,stock,stock_minimo,creado_en) VALUES (11,'Arroz',1,7,50,0.30,29,8,'2026-12-02')",
    "INSERT INTO compras (id,proveedor_id,fecha,total) VALUES (11,7,'2026-12-03',1000)",
    "INSERT INTO detalles_compra (compra_id,producto_id,cantidad,costo_unitario,subtotal) VALUES (11,11,20,50,1000)",
    "INSERT INTO pagos_proveedor (proveedor_id,compra_id,fecha,monto,metodo) VALUES (7,11,'2026-12-03',400,'efectivo')",
    "INSERT INTO ventas (id,fecha,total) VALUES (16,'2026-12-03',180)",
    "INSERT INTO detalles_venta (venta_id,producto_id,cantidad,precio_unitario,costo_unitario) VALUES (16,11,3,60,50)",
    "INSERT INTO movimientos_inventario (producto_id,compra_id,tipo,origen,cantidad,fecha) VALUES (11,11,'entrada','compra',20,'2026-12-03')",
    "INSERT INTO movimientos_inventario (producto_id,venta_id,tipo,origen,cantidad,fecha) VALUES (11,16,'salida','venta',3,'2026-12-03')",
    "INSERT INTO movimientos_inventario (producto_id,tipo,origen,cantidad,fecha) VALUES (11,'salida','ajuste',1,'2026-12-02')",
  ],
);

const _BaseAnterior _v4Local = (
  version: 4,
  esquema: [
    '''CREATE TABLE productos (
        id          INTEGER PRIMARY KEY AUTOINCREMENT,
        nombre      TEXT    NOT NULL,
        costo       REAL    NOT NULL CHECK (costo > 0),
        categoria   TEXT    NOT NULL,
        stock       INTEGER NOT NULL CHECK (stock >= 0),
        creado_en   TEXT    NOT NULL
      )''',
    '''CREATE TABLE proveedores (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        nombre TEXT NOT NULL
          CHECK (length(trim(nombre)) BETWEEN 1 AND 100),
        telefono TEXT CHECK (length(telefono) <= 20),
        contacto TEXT CHECK (length(contacto) <= 100)
      )''',
    '''CREATE TABLE compras (
        id INTEGER PRIMARY KEY,
        proveedor_id INTEGER NOT NULL REFERENCES proveedores(id),
        fecha TEXT NOT NULL,
        fecha_entrega TEXT CHECK (fecha_entrega >= fecha),
        fecha_recepcion TEXT CHECK (fecha_recepcion >= fecha),
        UNIQUE (id, proveedor_id)
      )''',
    '''CREATE TABLE detalle_compra (
        compra_id INTEGER NOT NULL REFERENCES compras(id),
        producto_id INTEGER NOT NULL REFERENCES productos(id),
        cantidad INTEGER NOT NULL CHECK (cantidad BETWEEN 1 AND 1000000),
        costo_centavos INTEGER NOT NULL
          CHECK (costo_centavos BETWEEN 1 AND 10000000000),
        PRIMARY KEY (compra_id, producto_id)
      )''',
    '''CREATE TABLE pagos_proveedor (
        id INTEGER PRIMARY KEY,
        proveedor_id INTEGER NOT NULL REFERENCES proveedores(id),
        compra_id INTEGER,
        fecha TEXT NOT NULL,
        monto_centavos INTEGER NOT NULL
          CHECK (monto_centavos BETWEEN 1 AND 10000000000),
        metodo TEXT NOT NULL CHECK (metodo IN ('efectivo','transferencia','otro')),
        FOREIGN KEY (compra_id, proveedor_id) REFERENCES compras(id, proveedor_id)
      )''',
    '''CREATE TABLE ventas (
        id INTEGER PRIMARY KEY,
        fecha TEXT NOT NULL
      )''',
    '''CREATE TABLE detalle_venta (
        venta_id INTEGER NOT NULL REFERENCES ventas(id),
        producto_id INTEGER NOT NULL REFERENCES productos(id),
        cantidad INTEGER NOT NULL CHECK (cantidad BETWEEN 1 AND 1000000),
        precio_centavos INTEGER NOT NULL CHECK (precio_centavos >= 0),
        costo_centavos INTEGER NOT NULL CHECK (costo_centavos >= 0),
        PRIMARY KEY (venta_id, producto_id)
      )''',
    '''CREATE TABLE movimientos_inventario (
        id INTEGER PRIMARY KEY,
        producto_id INTEGER NOT NULL REFERENCES productos(id),
        compra_id INTEGER REFERENCES compras(id),
        venta_id INTEGER REFERENCES ventas(id),
        fecha TEXT NOT NULL,
        cantidad INTEGER NOT NULL CHECK (cantidad > 0),
        CHECK ((compra_id IS NOT NULL) <> (venta_id IS NOT NULL)),
        UNIQUE (compra_id, producto_id),
        UNIQUE (venta_id, producto_id)
      )''',
  ],
  datos: [
    "INSERT INTO proveedores (id, nombre) VALUES (7, 'Luna')",
    "INSERT INTO productos (id,nombre,categoria,costo,stock,creado_en) VALUES (11,'Arroz','Abarrotes',50,29,'2026-12-02')",
    "INSERT INTO compras (id,proveedor_id,fecha,fecha_recepcion) VALUES (11,7,'2026-12-03','2026-12-03')",
    "INSERT INTO compras (id,proveedor_id,fecha) VALUES (12,7,'2026-12-03')",
    "INSERT INTO detalle_compra (compra_id,producto_id,cantidad,costo_centavos) VALUES (11,11,20,5000),(12,11,5,5000)",
    "INSERT INTO pagos_proveedor (proveedor_id,compra_id,fecha,monto_centavos,metodo) VALUES (7,11,'2026-12-03',40000,'efectivo')",
    "INSERT INTO ventas (id,fecha) VALUES (16,'2026-12-03')",
    "INSERT INTO detalle_venta (venta_id,producto_id,cantidad,precio_centavos,costo_centavos) VALUES (16,11,3,6000,5000)",
    "INSERT INTO movimientos_inventario (producto_id,compra_id,cantidad,fecha) VALUES (11,11,20,'2026-12-03')",
    "INSERT INTO movimientos_inventario (producto_id,venta_id,cantidad,fecha) VALUES (11,16,3,'2026-12-03')",
  ],
);
