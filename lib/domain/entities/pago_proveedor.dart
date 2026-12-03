enum MetodoPago { efectivo, transferencia, otro }

/// Entidad de dominio: pago a un proveedor (RF-08). Puede estar ligado a
/// una compra o ser un pago a cuenta (compraId = null).
class PagoProveedor {
  final int? id;
  final int proveedorId;
  final String proveedorNombre; // solo lectura, para mostrar
  final int? compraId;
  final DateTime fecha;
  final double monto;
  final MetodoPago metodo;

  const PagoProveedor({
    this.id,
    required this.proveedorId,
    this.proveedorNombre = '',
    this.compraId,
    required this.fecha,
    required this.monto,
    required this.metodo,
  });
}
