import '../entities/operacion.dart';

abstract class OperacionesRepository {
  Future<List<Compra>> obtenerCompras({int? proveedorId});

  Future<void> registrarCompra({
    required int proveedorId,
    required DateTime fecha,
    required DateTime? fechaEntrega,
    required bool recibida,
    required List<LineaOperacion> lineas,
  });

  Future<void> recibirCompra(int compraId, DateTime fecha);

  Future<List<PagoProveedor>> obtenerPagos();

  Future<void> registrarPago({
    required int proveedorId,
    required int? compraId,
    required DateTime fecha,
    required int monto,
    required MetodoPago metodo,
  });
}
