import '../../core/constants/app_constants.dart';
import '../../domain/entities/venta.dart';
import '../../domain/repositories/venta_repository.dart';
import '../database/database_helper.dart';
import '../models/detalle_venta_model.dart';
import '../models/venta_model.dart';

/// Implementación del repositorio de ventas usando SQLite.
/// Registra la venta y descuenta stock en una sola transacción.
class VentaRepositoryImpl implements VentaRepository {
  final DatabaseHelper _dbHelper;

  VentaRepositoryImpl(this._dbHelper);

  @override
  Future<int> registrarVenta(Venta venta) async {
    final db = await _dbHelper.database;

    return db.transaction<int>((txn) async {
      final ventaId = await txn.insert(
        AppConstants.tablaVentas,
        VentaModel.fromEntity(venta).toMap(),
      );

      for (final detalle in venta.detalles) {
        await txn.insert(
          AppConstants.tablaDetalleVentas,
          DetalleVentaModel.fromEntity(detalle).toMap()
            ..['venta_id'] = ventaId,
        );

        // Descuenta stock solo si hay unidades suficientes.
        final filasActualizadas = await txn.rawUpdate(
          '''
          UPDATE ${AppConstants.tablaProductos}
          SET stock = stock - ?
          WHERE id = ? AND stock >= ?
          ''',
          [detalle.cantidad, detalle.productoId, detalle.cantidad],
        );

        if (filasActualizadas != 1) {
          throw StateError(
            'Stock insuficiente para "${detalle.nombreProducto}".',
          );
        }
      }

      return ventaId;
    });
  }
}
