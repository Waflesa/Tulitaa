/// Entidad de dominio: una venta de contado (RF-06).
class Venta {
  final int? id;
  final DateTime fecha;
  final double total;
  final List<DetalleVenta> detalles;

  const Venta({
    this.id,
    required this.fecha,
    required this.total,
    this.detalles = const [],
  });
}

/// Una línea de la venta. Guarda una "foto" del precio y del costo del
/// momento, para que los reportes no cambien si después cambia el precio.
class DetalleVenta {
  final int? id;
  final int? ventaId;
  final int productoId;
  final String productoNombre; // solo lectura, para mostrar
  final double cantidad; // puede ser fraccionaria (libras)
  final double precioUnitario;
  final double costoUnitario;

  const DetalleVenta({
    this.id,
    this.ventaId,
    required this.productoId,
    this.productoNombre = '',
    required this.cantidad,
    required this.precioUnitario,
    required this.costoUnitario,
  });

  double get subtotal => cantidad * precioUnitario;
}
