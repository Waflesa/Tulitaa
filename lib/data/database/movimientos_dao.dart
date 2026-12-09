import 'package:sqflite/sqflite.dart';

import '../../core/constants/app_constants.dart';
import '../../domain/entities/movimiento_inventario.dart';
import '../../domain/errors/inventario_exceptions.dart';
import '../models/movimiento_inventario_model.dart';

/// Única puerta para cambiar el stock (RF-02). Ventas, compras y ajustes
/// llaman a [registrar] dentro de su transacción, así ninguna alteración
/// de existencias queda sin movimiento en el historial.
class MovimientosDao {
  const MovimientosDao();

  /// Inserta el movimiento y suma o resta el stock del producto.
  /// En una salida sin existencias suficientes lanza
  /// [StockInsuficienteException]; la transacción que llama se revierte.
  Future<void> registrar(
    DatabaseExecutor txn,
    MovimientoInventario movimiento,
  ) async {
    final esSalida = movimiento.tipo == TipoMovimiento.salida;

    // El "AND stock >= ?" hace la validación y el descuento en un solo paso.
    final cambiados = await txn.rawUpdate(
      esSalida
          ? 'UPDATE ${AppConstants.tablaProductos} SET stock = stock - ? '
              'WHERE id = ? AND stock >= ?'
          : 'UPDATE ${AppConstants.tablaProductos} SET stock = stock + ? '
              'WHERE id = ?',
      [
        movimiento.cantidad,
        movimiento.productoId,
        if (esSalida) movimiento.cantidad,
      ],
    );

    if (cambiados == 0) {
      final filas = await txn.query(
        AppConstants.tablaProductos,
        columns: ['nombre', 'stock'],
        where: 'id = ?',
        whereArgs: [movimiento.productoId],
      );
      if (filas.isEmpty) {
        throw StateError('Producto ${movimiento.productoId} no existe.');
      }
      throw StockInsuficienteException(
        productoId: movimiento.productoId,
        productoNombre: filas.first['nombre'] as String,
        disponible: (filas.first['stock'] as num).toDouble(),
        solicitado: movimiento.cantidad,
      );
    }

    await txn.insert(
      AppConstants.tablaMovimientos,
      MovimientoInventarioModel.fromEntity(movimiento).toMap(),
    );
  }

  /// Verdadero si el producto ya tiene historial (no se puede eliminar).
  Future<bool> tieneMovimientos(DatabaseExecutor db, int productoId) async {
    final filas = await db.query(
      AppConstants.tablaMovimientos,
      columns: ['id'],
      where: 'producto_id = ?',
      whereArgs: [productoId],
      limit: 1,
    );
    return filas.isNotEmpty;
  }
}
