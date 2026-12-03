import '../../domain/entities/operacion.dart';
import '../../domain/repositories/operaciones_repository.dart';
import 'inventario_viewmodel.dart';

class CompraProveedorViewModel {
  CompraProveedorViewModel(this._repositorio, this._inventario);

  final OperacionesRepository _repositorio;
  final InventarioViewModel _inventario;

  Future<List<Compra>> compras({int? proveedorId}) =>
      _repositorio.obtenerCompras(proveedorId: proveedorId);

  Future<List<PagoProveedor>> pagos() => _repositorio.obtenerPagos();

  Future<void> registrarCompra({
    required int proveedorId,
    required DateTime fecha,
    required DateTime? fechaEntrega,
    required bool recibida,
    required List<LineaOperacion> lineas,
  }) async {
    await _repositorio.registrarCompra(
      proveedorId: proveedorId,
      fecha: fecha,
      fechaEntrega: fechaEntrega,
      recibida: recibida,
      lineas: lineas,
    );
    if (recibida) await _inventario.cargarProductos();
  }

  Future<void> recibirCompra(int compraId) async {
    await _repositorio.recibirCompra(compraId, DateTime.now());
    await _inventario.cargarProductos();
  }

  Future<void> registrarPago({
    required int proveedorId,
    required int? compraId,
    required DateTime fecha,
    required int monto,
    required MetodoPago metodo,
  }) {
    return _repositorio.registrarPago(
      proveedorId: proveedorId,
      compraId: compraId,
      fecha: fecha,
      monto: monto,
      metodo: metodo,
    );
  }
}
