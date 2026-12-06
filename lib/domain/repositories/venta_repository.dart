import '../entities/venta.dart';

/// Contrato para registrar ventas.
abstract class VentaRepository {
  Future<int> registrarVenta(Venta venta);
}
