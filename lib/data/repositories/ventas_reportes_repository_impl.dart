import '../../core/utils/formato.dart';
import '../../domain/entities/operacion.dart';
import '../../domain/entities/resumen_operativo.dart';
import '../../domain/repositories/ventas_reportes_repository.dart';
import '../../domain/services/pricing_service.dart';
import '../database/database_helper.dart';

class VentasReportesRepositoryImpl implements VentasReportesRepository {
  VentasReportesRepositoryImpl(this._database, this._pricing);

  final DatabaseHelper _database;
  final PricingService _pricing;

  @override
  Future<void> registrarVenta(
      List<LineaOperacion> lineas, DateTime fecha) async {
    if (lineas.isEmpty) {
      throw const OperacionInvalida('Agregue al menos un producto.');
    }
    if (lineas.any((linea) => linea.cantidad < 1 || linea.cantidad > 1000000)) {
      throw const OperacionInvalida('Revise las cantidades de la venta.');
    }
    final dia = Formato.fechaSql(fecha);
    final db = await _database.database;
    await db.transaction((txn) async {
      final ventaId = await txn.insert('ventas', {'fecha': dia});
      for (final linea in lineas) {
        final productos = await txn.query(
          'productos',
          columns: ['nombre', 'costo'],
          where: 'id = ?',
          whereArgs: [linea.productoId],
        );
        if (productos.isEmpty) {
          throw OperacionInvalida(
              '${linea.nombre} ya no está en el inventario.');
        }
        final producto = productos.single;
        final nombre = producto['nombre'] as String;
        final costo = (producto['costo'] as num).toDouble();
        final precio = (_pricing.precioVenta(costo) * 100).round();
        if (precio != linea.unitario) {
          throw OperacionInvalida(
              'Cambió el precio de $nombre. Vuelva a agregarlo.');
        }
        final actualizadas = await txn.rawUpdate(
          'UPDATE productos SET stock = stock - ? WHERE id = ? AND stock >= ?',
          [linea.cantidad, linea.productoId, linea.cantidad],
        );
        if (actualizadas != 1) {
          throw OperacionInvalida('No hay suficiente stock de $nombre.');
        }
        await txn.insert('detalle_venta', {
          'venta_id': ventaId,
          'producto_id': linea.productoId,
          'cantidad': linea.cantidad,
          'precio_centavos': precio,
          'costo_centavos': (costo * 100).round(),
        });
        await txn.insert('movimientos_inventario', {
          'producto_id': linea.productoId,
          'venta_id': ventaId,
          'fecha': dia,
          'cantidad': linea.cantidad,
        });
      }
    });
  }

  @override
  Future<ResumenOperativo> resumen(
    DateTime desde,
    DateTime hastaExclusivo,
  ) async {
    final db = await _database.database;
    final filas = await db.rawQuery('''
      WITH periodo AS (SELECT ? AS desde, ? AS hasta),
      vendido AS (
        SELECT COALESCE(SUM(d.cantidad * d.precio_centavos), 0) AS ingresos,
          COALESCE(SUM(d.cantidad * d.costo_centavos), 0) AS costo
        FROM detalle_venta d
        JOIN ventas v ON v.id = d.venta_id
        CROSS JOIN periodo p
        WHERE v.fecha >= p.desde AND v.fecha < p.hasta
      )
      SELECT v.ingresos, v.costo,
        (SELECT COALESCE(SUM(d.cantidad * d.costo_centavos), 0)
         FROM detalle_compra d JOIN compras c ON c.id = d.compra_id
         WHERE c.fecha_recepcion >= p.desde AND c.fecha_recepcion < p.hasta) AS compras,
        (SELECT COALESCE(SUM(monto_centavos), 0) FROM pagos_proveedor
         WHERE fecha >= p.desde AND fecha < p.hasta) AS pagos
      FROM vendido v CROSS JOIN periodo p
    ''', [Formato.fechaSql(desde), Formato.fechaSql(hastaExclusivo)]);
    final fila = filas.single;
    return ResumenOperativo(
      ingresos: fila['ingresos'] as int,
      costoVendido: fila['costo'] as int,
      compras: fila['compras'] as int,
      pagos: fila['pagos'] as int,
    );
  }
}
