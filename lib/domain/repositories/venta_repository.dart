import '../entities/venta.dart';

/// Contrato del módulo de ventas (RF-06).
abstract class VentaRepository {
  /// Guarda la venta, sus detalles y los movimientos de salida, y descuenta
  /// el stock en una sola transacción. Si algún producto no alcanza, lanza
  /// [StockInsuficienteException] y no se escribe nada. Devuelve el id.
  Future<int> registrarVenta(List<DetalleVenta> detalles, {DateTime? fecha});

  /// Ventas entre [desde] (incluido) y [hasta] (excluido), con sus detalles.
  Future<List<Venta>> obtenerVentas(DateTime desde, DateTime hasta);
}
