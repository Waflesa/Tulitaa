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

  /// Actualiza los datos del producto, excepto el stock (ver [ajustarStock]).
  Future<int> actualizar(Producto producto);

  /// Lanza [ProductoConMovimientosException] si el producto tiene historial.
  Future<int> eliminar(Producto producto);

  /// Corrige el stock por conteo físico y registra un movimiento de
  /// origen "ajuste" en la misma transacción (CU-04).
  Future<void> ajustarStock(Producto producto, int stockContado);
}
