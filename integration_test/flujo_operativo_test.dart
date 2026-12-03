import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path/path.dart' as path;
import 'package:pulperia_tulita/data/database/database_helper.dart';
import 'package:pulperia_tulita/data/repositories/operaciones_repository_impl.dart';
import 'package:pulperia_tulita/data/repositories/producto_repository_impl.dart';
import 'package:pulperia_tulita/data/repositories/proveedor_repository_impl.dart';
import 'package:pulperia_tulita/data/repositories/ventas_reportes_repository_impl.dart';
import 'package:pulperia_tulita/domain/entities/operacion.dart';
import 'package:pulperia_tulita/domain/entities/proveedor.dart';
import 'package:pulperia_tulita/domain/services/pricing_service.dart';
import 'package:pulperia_tulita/presentation/viewmodels/reporte_viewmodel.dart';
import 'package:sqflite/sqflite.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('migra el inventario y concilia compras, ventas y pagos',
      (tester) async {
    final nombre = 'tulita_prueba_${DateTime.now().microsecondsSinceEpoch}.db';
    final ruta = path.join(await getDatabasesPath(), nombre);
    final helper = DatabaseHelper(nombre: nombre);
    addTearDown(() async {
      await helper.cerrar();
      await deleteDatabase(ruta);
    });
    final anterior = await openDatabase(
      ruta,
      version: 1,
      onCreate: (db, version) => db.execute('''
        CREATE TABLE productos (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          nombre TEXT NOT NULL,
          costo REAL NOT NULL CHECK (costo > 0),
          categoria TEXT NOT NULL,
          stock INTEGER NOT NULL CHECK (stock >= 0),
          creado_en TEXT NOT NULL
        )
      '''),
    );
    for (final (nombre, stock) in [('Arroz', 12), ('Aceite', 1)]) {
      await anterior.insert('productos', {
        'nombre': nombre,
        'stock': stock,
        'costo': 10.50,
        'categoria': 'Abarrotes',
        'creado_en': '2026-12-02T08:00:00',
      });
    }
    await anterior.close();
    final db = await helper.database;
    expect(await db.getVersion(), 4);
    expect(await _stock(db), 12);
    final proveedores = ProveedorRepositoryImpl(helper);
    final compra = OperacionesRepositoryImpl(helper);
    final ventas = VentasReportesRepositoryImpl(helper, const PricingService());
    final proveedor =
        await proveedores.insertar(const Proveedor(nombre: 'Luna'));
    final otro = await proveedores.insertar(const Proveedor(nombre: 'Sol'));
    final jueves = DateTime(2026, 12, 3);
    final viernes = DateTime(2026, 12, 4);
    final lunesSiguiente = DateTime(2026, 12, 7);

    const arrozCompra = LineaOperacion(
      productoId: 1,
      nombre: 'Arroz',
      cantidad: 20,
      unitario: 5000,
    );
    await compra.registrarCompra(
      proveedorId: proveedor.id!,
      fecha: jueves,
      fechaEntrega: viernes,
      recibida: false,
      lineas: [arrozCompra],
    );
    final pedido = (await compra.obtenerCompras()).single;
    expect(pedido.fechaEntrega, viernes);
    expect(pedido.fechaRecepcion, isNull);
    expect(await _stock(db), 12);
    expect((await ventas.resumen(jueves, viernes)).compras, 0);

    await compra.recibirCompra(pedido.id, jueves);
    await expectLater(compra.recibirCompra(pedido.id, jueves),
        throwsA(isA<OperacionInvalida>()));
    expect(await _stock(db), 32);
    expect(await db.query('movimientos_inventario'), hasLength(1));
    await expectLater(
      compra.registrarCompra(
        proveedorId: proveedor.id!,
        fecha: jueves,
        fechaEntrega: null,
        recibida: true,
        lineas: [
          arrozCompra,
          const LineaOperacion(
              productoId: 99,
              nombre: 'Inexistente',
              cantidad: 1,
              unitario: 100),
        ],
      ),
      throwsA(isA<DatabaseException>()),
    );
    expect(await compra.obtenerCompras(), hasLength(1));
    expect(await _stock(db), 32);

    Future<void> pagar(int proveedorId, int monto,
            {int? compraId, DateTime? fecha}) =>
        compra.registrarPago(
          proveedorId: proveedorId,
          compraId: compraId,
          fecha: fecha ?? jueves,
          monto: monto,
          metodo: MetodoPago.transferencia,
        );

    await expectLater(pagar(proveedor.id!, 0, compraId: pedido.id),
        throwsA(isA<DatabaseException>()));
    await expectLater(pagar(otro.id!, 40000, compraId: pedido.id),
        throwsA(isA<DatabaseException>()));
    await pagar(proveedor.id!, 40000, compraId: pedido.id);
    await pagar(proveedor.id!, 100, fecha: lunesSiguiente);
    expect((await compra.obtenerPagos()).first.compraId, isNull);

    const arrozVendido = LineaOperacion(
      productoId: 1,
      nombre: 'Arroz',
      cantidad: 3,
      unitario: 6000,
    );
    await expectLater(
      ventas.registrarVenta([
        arrozVendido,
        const LineaOperacion(
            productoId: 2, nombre: 'Aceite', cantidad: 2, unitario: 1260),
      ], jueves),
      throwsA(isA<OperacionInvalida>()),
    );
    expect(await _stock(db), 32);
    expect(await db.query('ventas'), isEmpty);
    await ventas.registrarVenta([arrozVendido], jueves);
    expect(await _stock(db), 29);
    expect(await db.query('movimientos_inventario'), hasLength(2));
    await expectLater(ProductoRepositoryImpl(helper).eliminar(1),
        throwsA(isA<OperacionInvalida>()));

    await compra.registrarCompra(
      proveedorId: proveedor.id!,
      fecha: viernes,
      fechaEntrega: null,
      recibida: true,
      lineas: [
        const LineaOperacion(
            productoId: 1, nombre: 'Arroz', cantidad: 1, unitario: 7000),
      ],
    );
    final resumen = await ventas.resumen(jueves, viernes);
    expect(resumen.compras, 100000);
    expect(resumen.pagos, 40000);
    expect(resumen.ingresos, 18000);
    expect(resumen.costoVendido, 15000);
    expect(resumen.ganancia, 3000);
    expect(resumen.flujoNeto, -22000);
    final reporte = ReporteViewModel(ventas);
    // Consume la consulta inicial para que la prueba pueda cerrar SQLite.
    await reporte.resumen;
    reporte.elegirFecha(jueves);
    await reporte.resumen;
    reporte.elegirPeriodo(PeriodoReporte.semanal);
    final semanal = await reporte.resumen;
    expect(reporte.desde, DateTime(2026, 11, 30));
    expect(reporte.hasta, DateTime(2026, 12, 6));
    expect(semanal.compras, 107000);
    expect(semanal.pagos, 40000);
    reporte.dispose();

    await helper.cerrar();
    expect(await _stock(await helper.database), 30);
    expect((await ventas.resumen(jueves, viernes)).ganancia, 3000);
  });
}

Future<int> _stock(Database db) async {
  final filas =
      await db.query('productos', columns: ['stock'], where: 'id = 1');
  return filas.single['stock'] as int;
}
