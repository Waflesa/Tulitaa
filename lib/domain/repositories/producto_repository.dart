import '../entities/categoria.dart';
import '../entities/producto.dart';

/// Contrato del repositorio. La capa de presentación depende de esta
/// abstracción, no de SQLite (se puede cambiar el almacenamiento sin tocar la UI).
abstract class ProductoRepository {
  Future<List<Producto>> obtenerTodos();

  /// Productos con stock menor o igual a su punto de reorden (RF-03).
  Future<List<Producto>> obtenerConStockBajo();

  Future<List<Categoria>> obtenerCategorias();

  Future<int> insertar(Producto producto);

  /// Actualiza el producto. Si se incluye un conteo, registra el ajuste dentro
  /// de la misma transacción.
  Future<int> actualizar(Producto producto, {double? stockContado});

  /// Lanza [ProductoConMovimientosException] si el producto tiene historial.
  Future<int> eliminar(Producto producto);

  /// Corrige el stock por conteo físico y registra un movimiento de
  /// origen "ajuste" en la misma transacción (CU-04).
  Future<void> ajustarStock(Producto producto, double stockContado);
}
