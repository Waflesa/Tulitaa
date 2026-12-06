import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path/path.dart' as path;
import 'package:provider/provider.dart';
import 'package:pulperia_tulita/core/utils/formato.dart';
import 'package:pulperia_tulita/data/database/database_helper.dart';
import 'package:pulperia_tulita/data/repositories/operaciones_repository_impl.dart';
import 'package:pulperia_tulita/data/repositories/producto_repository_impl.dart';
import 'package:pulperia_tulita/data/repositories/proveedor_repository_impl.dart';
import 'package:pulperia_tulita/data/repositories/respaldo_repository_impl.dart';
import 'package:pulperia_tulita/data/repositories/ventas_reportes_repository_impl.dart';
import 'package:pulperia_tulita/domain/entities/pago_proveedor.dart';
import 'package:pulperia_tulita/domain/entities/producto.dart';
import 'package:pulperia_tulita/domain/entities/venta.dart';
import 'package:pulperia_tulita/domain/repositories/reporte_repository.dart';
import 'package:pulperia_tulita/domain/services/pricing_service.dart';
import 'package:pulperia_tulita/main.dart';
import 'package:pulperia_tulita/presentation/viewmodels/compra_proveedor_viewmodel.dart';
import 'package:pulperia_tulita/presentation/viewmodels/inicio_viewmodel.dart';
import 'package:pulperia_tulita/presentation/viewmodels/inventario_viewmodel.dart';
import 'package:pulperia_tulita/presentation/viewmodels/proveedor_viewmodel.dart';
import 'package:sqflite/sqflite.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('RF-07 a RF-09 y CU-09 a CU-12: de proveedores a reportes',
      (tester) async {
    final nombre = 'tulita_modulos_${DateTime.now().microsecondsSinceEpoch}.db';
    final ruta = path.join(await getDatabasesPath(), nombre);
    final base = DatabaseHelper(nombre: nombre);
    addTearDown(() async {
      await base.cerrar();
      await deleteDatabase(ruta);
    });
    const precios = PricingService();
    final productos = ProductoRepositoryImpl(base);
    final proveedores = ProveedorRepositoryImpl(base);
    final operaciones = OperacionesRepositoryImpl(base);
    final reportes = VentasReportesRepositoryImpl(base, precios);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          Provider<ReporteRepository>.value(value: reportes),
          ChangeNotifierProvider(
            create: (_) =>
                InicioViewModel(productos, RespaldoRepositoryImpl(base)),
          ),
          ChangeNotifierProvider(
            create: (_) => InventarioViewModel(productos, precios),
          ),
          ChangeNotifierProvider(
            create: (context) => CompraProveedorViewModel(
              operaciones,
              context.read<InventarioViewModel>(),
            ),
          ),
          ChangeNotifierProvider(
            create: (_) => ProveedorViewModel(proveedores)..cargarProveedores(),
          ),
        ],
        child: const PulperiaTulitaApp(),
      ),
    );
    await tester.pumpAndSettle();
    expect(
        find.text('Todavía no hay productos en el inventario'), findsOneWidget);

    await _tocar(tester, find.text('PROVEEDORES Y PAGOS'));
    await _tocar(tester, find.text('AGREGAR PROVEEDOR'));
    await _tocar(tester, find.text('GUARDAR'));
    expect(
        find.textContaining('Escriba el nombre del proveedor'), findsOneWidget);
    expect(await proveedores.obtenerTodos(), isEmpty);

    await _escribir(tester, 'Nombre', 'Distribuidora Luna');
    await _escribir(tester, 'Teléfono (opcional)', '5555-1234');
    await _escribir(tester, 'Persona de contacto (opcional)', 'Julia');
    await _tocar(tester, find.text('GUARDAR'));
    expect(find.text('Contacto: Julia'), findsOneWidget);
    final proveedor = (await proveedores.obtenerTodos()).single;
    expect(proveedor.telefono, '5555-1234');

    final categoria = (await productos.obtenerCategorias()).first;
    final productoId = await productos.insertar(Producto(
      nombre: 'Arroz',
      categoriaId: categoria.id!,
      costo: 45,
      stock: 0,
      creadoEn: DateTime.now(),
    ));
    await tester
        .element(find.byType(PulperiaTulitaApp))
        .read<InventarioViewModel>()
        .cargarProductos();
    await _volver(tester);
    await _tocar(tester, find.text('COMPRAS'));
    await _tocar(tester, find.text('NUEVA COMPRA'));
    await _elegir<int>(tester, 0, 'Distribuidora Luna');
    await _tocar(tester, find.byType(SwitchListTile));
    await _tocar(tester, find.text('Entrega prevista'));
    final calendario = tester.element(find.byType(DatePickerDialog));
    await _tocar(
        tester, find.text(MaterialLocalizations.of(calendario).okButtonLabel));
    await _tocar(tester, find.text('AGREGAR PRODUCTO'));
    await _elegir<Producto>(tester, 0, 'Arroz');
    await _escribir(tester, 'Cantidad', '20');
    await _escribir(tester, 'Costo unitario', '50');
    await _tocar(tester, find.text('AGREGAR'));
    expect(find.text('Total: ${Formato.moneda(1000)}'), findsOneWidget);
    await _tocar(tester, find.text('GUARDAR'));

    final pedido = (await operaciones.obtenerCompras()).single;
    expect(pedido.proveedorId, proveedor.id);
    expect(pedido.fechaEntrega, DateUtils.dateOnly(DateTime.now()));
    expect(pedido.fechaRecepcion, isNull);
    expect((await productos.obtenerTodos()).single.stock, 0);

    await _volver(tester);
    expect(find.text('Entregas pendientes'), findsNothing);
    await _tocar(tester, find.text('COMPRAS'));
    expect(
        find.text('Entrega prevista: ${Formato.fecha(pedido.fechaEntrega!)}'),
        findsOneWidget);
    await _tocar(tester, find.text('MARCAR RECIBIDA'));
    expect(find.textContaining('Recibida el'), findsOneWidget);
    final recibido = (await productos.obtenerTodos()).single;
    expect(recibido.stock, 20);
    expect(recibido.costo, 50);
    final db = await base.database;
    final entrada = (await db.query('movimientos_inventario')).single;
    expect(entrada, containsPair('compra_id', pedido.id));
    expect(entrada, containsPair('tipo', 'entrada'));
    expect(entrada, containsPair('cantidad', 20));
    await _volver(tester);

    await _tocar(tester, find.text('PROVEEDORES Y PAGOS'));
    await _tocar(tester, find.text('PAGOS A PROVEEDORES'));
    await _tocar(tester, find.text('REGISTRAR PAGO'));
    await _elegir<int>(tester, 0, 'Distribuidora Luna');
    await _elegir<int>(
        tester, 1, 'Compra #${pedido.id} · ${Formato.moneda(1000)}');
    await _escribir(tester, 'Monto', '0');
    await _tocar(tester, find.text('GUARDAR'));
    expect(
        find.textContaining('Ingrese un monto mayor que cero'), findsOneWidget);
    expect(await operaciones.obtenerPagos(), isEmpty);
    await _escribir(tester, 'Monto', '400,25');
    await _elegir<MetodoPago>(tester, 0, 'transferencia');
    await _tocar(tester, find.text('GUARDAR'));
    expect(find.text('Distribuidora Luna · ${Formato.moneda(400.25)}'),
        findsOneWidget);
    final pago = (await operaciones.obtenerPagos()).single;
    expect(pago.compraId, pedido.id);
    expect(pago.metodo, MetodoPago.transferencia);
    expect((await productos.obtenerTodos()).single.stock, 20);

    await reportes.registrarVenta([
      DetalleVenta(
          productoId: productoId,
          cantidad: 3,
          precioUnitario: 60,
          costoUnitario: 0),
    ]);
    await _volver(tester);
    await _volver(tester);
    await _tocar(tester, find.text('REPORTES'));
    await _verImporte(tester, 'Ingresos por ventas', 180);
    await _verImporte(tester, 'Flujo neto', -220.25);
    await _verImporte(tester, 'Compras recibidas', 1000);
    await _verImporte(tester, 'Costo de productos vendidos', 150);
    await _verImporte(tester, 'Ganancia estimada', 30);

    await tester.scrollUntilVisible(find.text('Semanal'), -250);
    await _tocar(tester, find.text('Semanal'));
    final hoy = DateUtils.dateOnly(DateTime.now());
    final lunes = DateTime(hoy.year, hoy.month, hoy.day - hoy.weekday + 1);
    final domingo = DateTime(lunes.year, lunes.month, lunes.day + 6);
    expect(find.text('${Formato.fecha(lunes)} al ${Formato.fecha(domingo)}'),
        findsOneWidget);
    await _verImporte(tester, 'Pagos a proveedores', 400.25);
  });
}

Future<void> _tocar(WidgetTester tester, Finder objetivo) async {
  await tester.ensureVisible(objetivo);
  await tester.tap(objetivo);
  await tester.pumpAndSettle();
}

Future<void> _volver(WidgetTester tester) =>
    _tocar(tester, find.byType(BackButton));

Future<void> _elegir<T>(WidgetTester tester, int indice, String opcion) async {
  await _tocar(tester, find.byType(DropdownButtonFormField<T>).at(indice));
  await _tocar(tester, find.text(opcion).last);
}

Future<void> _escribir(
    WidgetTester tester, String etiqueta, String valor) async {
  final campo = find.widgetWithText(TextFormField, etiqueta);
  await tester.ensureVisible(campo);
  await tester.enterText(campo, valor);
  await tester.pumpAndSettle();
}

Future<void> _verImporte(
    WidgetTester tester, String concepto, double valor) async {
  final titulo = find.text(concepto);
  await tester.scrollUntilVisible(titulo, 200);
  final fila = find.ancestor(of: titulo, matching: find.byType(ListTile));
  expect(find.descendant(of: fila, matching: find.text(Formato.moneda(valor))),
      findsOneWidget);
}
