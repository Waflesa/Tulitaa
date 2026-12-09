import '../../core/constants/app_constants.dart';
import 'package:sqflite/sqflite.dart';
import '../../domain/entities/categoria.dart';
import '../../domain/entities/movimiento_inventario.dart';
import '../../domain/entities/producto.dart';
import '../../domain/errors/inventario_exceptions.dart';
import '../../domain/repositories/producto_repository.dart';
import '../database/database_helper.dart';
import '../database/movimientos_dao.dart';
import '../models/categoria_model.dart';
import '../models/producto_model.dart';

/// Implementación del repositorio usando SQLite (sqflite).
class ProductoRepositoryImpl implements ProductoRepository {
  final DatabaseHelper _dbHelper;
  final MovimientosDao _movimientos;

  ProductoRepositoryImpl(this._dbHelper,
      [this._movimientos = const MovimientosDao()]);

  /// Producto con el nombre de su categoría.
  static const _select = '''
    SELECT p.*, c.nombre AS categoria
    FROM ${AppConstants.tablaProductos} p
    JOIN ${AppConstants.tablaCategorias} c ON c.id = p.categoria_id
  ''';

  @override
  Future<List<Producto>> obtenerTodos() async {
    final db = await _dbHelper.database;
    final filas =
        await db.rawQuery('$_select ORDER BY p.nombre COLLATE NOCASE ASC');
    return filas.map(ProductoModel.fromMap).toList();
  }

  @override
  Future<List<Producto>> obtenerConStockBajo() async {
    final db = await _dbHelper.database;
    // Primero los agotados, luego los que tienen menos unidades.
    final filas = await db.rawQuery('$_select '
        'WHERE p.stock <= p.stock_minimo '
        'ORDER BY p.stock ASC, p.nombre COLLATE NOCASE ASC');
    return filas.map(ProductoModel.fromMap).toList();
  }

  @override
  Future<List<Categoria>> obtenerCategorias() async {
    final db = await _dbHelper.database;
    final filas = await db.query(AppConstants.tablaCategorias, orderBy: 'id');
    return filas.map(CategoriaModel.fromMap).toList();
  }

  @override
  Future<int> insertar(Producto producto) async {
    final db = await _dbHelper.database;
    return db.insert(
      AppConstants.tablaProductos,
      ProductoModel.fromEntity(producto).toMap(),
    );
  }

  /// No cambia el stock: eso se hace con [ajustarStock] para que quede
  /// registrado el movimiento.
  @override
  Future<int> actualizar(Producto producto, {double? stockContado}) async {
    final datos = ProductoModel.fromEntity(producto).toMap()
      ..remove('id')
      ..remove('stock');
    return _dbHelper.transaccion((txn) async {
      final filas = await txn.update(
        AppConstants.tablaProductos,
        datos,
        where: 'id = ?',
        whereArgs: [producto.id],
      );
      if (filas == 1 && stockContado != null) {
        await _ajustarStock(txn, producto, stockContado);
      }
      return filas;
    });
  }

  @override
  Future<int> eliminar(Producto producto) async {
    return _dbHelper.transaccion((txn) async {
      final compras = await txn.query(
        AppConstants.tablaDetallesCompra,
        columns: ['id'],
        where: 'producto_id = ?',
        whereArgs: [producto.id],
        limit: 1,
      );
      final ventas = await txn.query(
        AppConstants.tablaDetallesVenta,
        columns: ['id'],
        where: 'producto_id = ?',
        whereArgs: [producto.id],
        limit: 1,
      );
      if (compras.isNotEmpty ||
          ventas.isNotEmpty ||
          await _movimientos.tieneMovimientos(txn, producto.id!)) {
        throw ProductoConMovimientosException(producto.nombre);
      }
      return txn.delete(
        AppConstants.tablaProductos,
        where: 'id = ?',
        whereArgs: [producto.id],
      );
    });
  }

  @override
  Future<void> ajustarStock(Producto producto, double stockContado) => _dbHelper
      .transaccion((txn) => _ajustarStock(txn, producto, stockContado));

  Future<void> _ajustarStock(
    Transaction txn,
    Producto producto,
    double stockContado,
  ) async {
    if (stockContado < 0) {
      throw ArgumentError.value(stockContado, 'stockContado', 'negativo');
    }
    final filas = await txn.query(
      AppConstants.tablaProductos,
      columns: ['stock'],
      where: 'id = ?',
      whereArgs: [producto.id],
    );
    final diferencia =
        stockContado - (filas.first['stock'] as num).toDouble();
    if (diferencia == 0) return;

    await _movimientos.registrar(
      txn,
      MovimientoInventario(
        productoId: producto.id!,
        tipo: diferencia > 0 ? TipoMovimiento.entrada : TipoMovimiento.salida,
        origen: OrigenMovimiento.ajuste,
        cantidad: diferencia.abs(),
        fecha: DateTime.now(),
      ),
    );
  }
}
