import '../entities/compra.dart';
import '../entities/pago_proveedor.dart';
import '../entities/proveedor.dart';

/// Contrato del módulo de proveedores, compras y pagos (RF-07 y RF-08).
abstract class CompraProveedorRepository {
  // --- Proveedores ---
  Future<List<Proveedor>> obtenerProveedores();
  Future<int> insertarProveedor(Proveedor proveedor);
  Future<int> actualizarProveedor(Proveedor proveedor);

  /// Solo si el proveedor no tiene compras ni pagos registrados.
  Future<int> eliminarProveedor(int id);

  // --- Compras ---
  /// Guarda la compra. Si es recibida, la entrada y el costo se guardan en
  /// la misma transacción.
  Future<int> registrarCompra(Compra compra, {bool recibida = true});

  Future<void> recibirCompra(int compraId, DateTime fecha);

  /// Compras entre [desde] (incluido) y [hasta] (excluido), con sus detalles.
  Future<List<Compra>> obtenerCompras({
    DateTime? desde,
    DateTime? hasta,
    int? proveedorId,
  });

  // --- Pagos ---
  /// El monto debe ser mayor que cero.
  Future<int> registrarPago(PagoProveedor pago);

  /// Pagos entre [desde] (incluido) y [hasta] (excluido).
  Future<List<PagoProveedor>> obtenerPagos({DateTime? desde, DateTime? hasta});
}
