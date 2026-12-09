/// Entidad de dominio: recepción de mercadería de un proveedor (RF-08).
class Compra {
  final int? id;
  final int proveedorId;
  final String proveedorNombre; // solo lectura, para mostrar
  final DateTime fecha;
  final DateTime? fechaEntrega;
  final DateTime? fechaRecepcion;
  final double total;
  final List<DetalleCompra> detalles;

  const Compra({
    this.id,
    required this.proveedorId,
    this.proveedorNombre = '',
    required this.fecha,
    this.fechaEntrega,
    this.fechaRecepcion,
    required this.total,
    this.detalles = const [],
  });
}

/// Una línea de la compra: qué producto, cuántas unidades y a qué costo.
class DetalleCompra {
  final int? id;
  final int? compraId;
  final int productoId;
  final String productoNombre; // solo lectura, para mostrar
  final double cantidad; // puede ser fraccionaria (libras)
  final double costoUnitario;

  /// Total real de la línea cuando se compró por lote. Si es null, se usa
  /// [cantidad] × [costoUnitario].
  final double? total;

  const DetalleCompra({
    this.id,
    this.compraId,
    required this.productoId,
    this.productoNombre = '',
    required this.cantidad,
    required this.costoUnitario,
    this.total,
  });

  double get subtotal => total ?? cantidad * costoUnitario;
}
