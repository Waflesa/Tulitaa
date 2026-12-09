import '../../core/constants/app_constants.dart';
import '../../core/utils/formato.dart';
import '../../domain/entities/movimiento_inventario.dart';
import '../../domain/entities/operacion.dart';
import '../../domain/entities/resumen_periodo.dart';
import '../../domain/entities/venta.dart';
import '../../domain/repositories/reporte_repository.dart';
import '../../domain/repositories/venta_repository.dart';
import '../../domain/services/pricing_service.dart';
import '../database/database_helper.dart';
import '../database/movimientos_dao.dart';
import '../models/venta_model.dart';

class VentasReportesRepositoryImpl
    implements VentaRepository, ReporteRepository {
  VentasReportesRepositoryImpl(this._database, this._pricing);

  final DatabaseHelper _database;
  final PricingService _pricing;
  final _movimientos = const MovimientosDao();

  @override
  Future<int> registrarVenta(List<DetalleVenta> detalles,
      {DateTime? fecha}) async {
    if (detalles.isEmpty) {
      throw const OperacionInvalida('Agregue al menos un producto.');
    }
    if (detalles
        .any((linea) => linea.cantidad <= 0 || linea.cantidad > 1000000)) {
      throw const OperacionInvalida('Revise las cantidades de la venta.');
    }
    final momento = fecha ?? DateTime.now();
    return _database.transaccion((txn) async {
      final ventaId = await txn.insert(AppConstants.tablaVentas,
          VentaModel.toMap(Venta(fecha: momento, total: 0)));
      var total = 0.0;
      for (final linea in detalles) {
        final productos = await txn.query(
          AppConstants.tablaProductos,
          columns: ['nombre', 'costo', 'margen'],
          where: 'id = ?',
          whereArgs: [linea.productoId],
        );
        if (productos.isEmpty) {
          throw OperacionInvalida(
              '${linea.productoNombre} ya no está en el inventario.');
        }
        final producto = productos.single;
        final nombre = producto['nombre'] as String;
        final costo = (producto['costo'] as num).toDouble();
        final margen = (producto['margen'] as num).toDouble();
        final precio = _pricing.precioVenta(costo, margen);
        final centavos = (precio * 100).round();
        if (centavos != (linea.precioUnitario * 100).round()) {
          throw OperacionInvalida(
              'Cambió el precio de $nombre. Vuelva a agregarlo.');
        }
        await _movimientos.registrar(
            txn,
            MovimientoInventario(
              productoId: linea.productoId,
              ventaId: ventaId,
              tipo: TipoMovimiento.salida,
              origen: OrigenMovimiento.venta,
              cantidad: linea.cantidad,
              fecha: momento,
            ));
        await txn.insert(
            AppConstants.tablaDetallesVenta,
            DetalleVentaModel.toMap(
              DetalleVenta(
                  productoId: linea.productoId,
                  cantidad: linea.cantidad,
                  precioUnitario: precio,
                  costoUnitario: Formato.redondear(costo)),
              ventaId,
            ));
        total += centavos * linea.cantidad;
      }
      await txn.update(AppConstants.tablaVentas, {'total': total.round() / 100},
          where: 'id = ?', whereArgs: [ventaId]);
      return ventaId;
    });
  }

  @override
  Future<List<Venta>> obtenerVentas(DateTime desde, DateTime hasta) async {
    final db = await _database.database;
    final filas = await db.rawQuery('''
      SELECT v.*, d.id AS detalle_id, d.producto_id, d.cantidad,
        d.precio_unitario, d.costo_unitario, p.nombre AS producto_nombre
      FROM ${AppConstants.tablaVentas} v
      LEFT JOIN ${AppConstants.tablaDetallesVenta} d ON d.venta_id = v.id
      LEFT JOIN ${AppConstants.tablaProductos} p ON p.id = d.producto_id
      WHERE v.fecha >= ? AND v.fecha < ?
      ORDER BY v.fecha DESC, v.id DESC, d.id
    ''', _rango(desde, hasta));
    final ventas = <int, Venta>{};
    for (final fila in filas) {
      final id = fila['id'] as int;
      final venta = ventas.putIfAbsent(id, () => VentaModel.fromMap(fila, []));
      if (fila['detalle_id'] != null) {
        venta.detalles.add(DetalleVentaModel.fromMap({
          ...fila,
          'id': fila['detalle_id'],
          'venta_id': id,
        }));
      }
    }
    return ventas.values.toList();
  }

  @override
  Future<ResumenPeriodo> resumen(DateTime desde, DateTime hasta) async {
    final db = await _database.database;
    final filas = await db.rawQuery('''
      WITH periodo AS (SELECT ? AS desde, ? AS hasta),
      vendido AS (
        SELECT COUNT(DISTINCT v.id) AS cantidad,
          COALESCE(SUM(d.cantidad * CAST(ROUND(d.precio_unitario * 100) AS INTEGER)), 0) AS ingresos,
          COALESCE(SUM(d.cantidad * CAST(ROUND(d.costo_unitario * 100) AS INTEGER)), 0) AS costo
        FROM ${AppConstants.tablaDetallesVenta} d
        JOIN ${AppConstants.tablaVentas} v ON v.id = d.venta_id
        CROSS JOIN periodo p
        WHERE v.fecha >= p.desde AND v.fecha < p.hasta
      )
      SELECT v.cantidad, v.ingresos, v.costo,
        (SELECT COALESCE(SUM(CAST(ROUND(c.total * 100) AS INTEGER)), 0)
         FROM ${AppConstants.tablaCompras} c
         WHERE c.fecha_recepcion >= p.desde AND c.fecha_recepcion < p.hasta) AS compras,
        (SELECT COALESCE(SUM(CAST(ROUND(monto * 100) AS INTEGER)), 0)
         FROM ${AppConstants.tablaPagos} WHERE fecha >= p.desde AND fecha < p.hasta) AS pagos
      FROM vendido v CROSS JOIN periodo p
    ''', _rango(desde, hasta));
    final fila = filas.single;
    return ResumenPeriodo(
      desde: desde,
      hasta: hasta,
      cantidadVentas: fila['cantidad'] as int,
      ingresos: (fila['ingresos'] as num).toDouble() / 100,
      costoVendido: (fila['costo'] as num).toDouble() / 100,
      compras: (fila['compras'] as num).toDouble() / 100,
      pagos: (fila['pagos'] as num).toDouble() / 100,
    );
  }

  @override
  Future<List<TotalProveedor>> totalesPorProveedor(
      DateTime desde, DateTime hasta) async {
    final db = await _database.database;
    final filas = await db.rawQuery('''
      WITH periodo AS (SELECT ? AS desde, ? AS hasta),
      actividad AS (
        SELECT proveedor_id,
          SUM(CAST(ROUND(total * 100) AS INTEGER)) AS compras, 0 AS pagos
        FROM ${AppConstants.tablaCompras}, periodo
        WHERE fecha_recepcion >= desde AND fecha_recepcion < hasta
        GROUP BY proveedor_id
        UNION ALL
        SELECT proveedor_id, 0, SUM(CAST(ROUND(monto * 100) AS INTEGER))
        FROM ${AppConstants.tablaPagos}, periodo
        WHERE fecha >= desde AND fecha < hasta
        GROUP BY proveedor_id
      )
      SELECT p.id, p.nombre, SUM(a.compras) AS compras, SUM(a.pagos) AS pagos
      FROM actividad a JOIN ${AppConstants.tablaProveedores} p ON p.id = a.proveedor_id
      GROUP BY p.id, p.nombre ORDER BY p.nombre
    ''', _rango(desde, hasta));
    return [
      for (final fila in filas)
        TotalProveedor(
          proveedorId: fila['id'] as int,
          proveedorNombre: fila['nombre'] as String,
          compras: (fila['compras'] as int) / 100,
          pagos: (fila['pagos'] as int) / 100,
        ),
    ];
  }

  List<String> _rango(DateTime desde, DateTime hasta) =>
      [Formato.fechaSql(desde), Formato.fechaSql(hasta)];
}
