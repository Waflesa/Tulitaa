import 'package:flutter/foundation.dart';

import '../../domain/entities/operacion.dart';
import '../../domain/repositories/compra_proveedor_repository.dart';
import 'inventario_viewmodel.dart';

class CompraProveedorViewModel extends ChangeNotifier {
  CompraProveedorViewModel(this._repositorio, this._inventario);

  final CompraProveedorRepository _repositorio;
  final InventarioViewModel _inventario;
  late Future<List<Compra>> _historialCompras = _repositorio.obtenerCompras();
  late Future<List<PagoProveedor>> _historialPagos =
      _repositorio.obtenerPagos();

  Future<List<Compra>> get historialCompras => _historialCompras;
  Future<List<PagoProveedor>> get historialPagos => _historialPagos;

  Future<List<Compra>> compras({int? proveedorId}) =>
      _repositorio.obtenerCompras(proveedorId: proveedorId);

  void recargarCompras() {
    _historialCompras = _repositorio.obtenerCompras();
    notifyListeners();
  }

  void recargarPagos() {
    _historialPagos = _repositorio.obtenerPagos();
    notifyListeners();
  }

  Future<void> registrarCompra({
    required int proveedorId,
    required DateTime fecha,
    required DateTime? fechaEntrega,
    required bool recibida,
    required List<LineaOperacion> lineas,
  }) async {
    await _repositorio.registrarCompra(
      Compra(
        proveedorId: proveedorId,
        fecha: fecha,
        fechaEntrega: fechaEntrega,
        total: lineas.fold(0, (total, linea) => total + linea.subtotal) / 100,
        detalles: [
          for (final linea in lineas)
            DetalleCompra(
                productoId: linea.productoId,
                productoNombre: linea.nombre,
                cantidad: linea.cantidad,
                costoUnitario: linea.unitario / 100,
                total: linea.totalCentavos == null
                    ? null
                    : linea.totalCentavos! / 100)
        ],
      ),
      recibida: recibida,
    );
    recargarCompras();
    if (recibida) await _inventario.cargarProductos();
  }

  Future<void> recibirCompra(int compraId) async {
    await _repositorio.recibirCompra(compraId, DateTime.now());
    recargarCompras();
    await _inventario.cargarProductos();
  }

  Future<void> registrarPago({
    required int proveedorId,
    required int? compraId,
    required DateTime fecha,
    required int monto,
    required MetodoPago metodo,
  }) async {
    await _repositorio.registrarPago(PagoProveedor(
      proveedorId: proveedorId,
      compraId: compraId,
      fecha: fecha,
      monto: monto / 100,
      metodo: metodo,
    ));
    recargarPagos();
  }
}
