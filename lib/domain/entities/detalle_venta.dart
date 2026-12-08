/// Línea de una venta: producto vendido, cantidad y precio aplicado.
class DetalleVenta {
  final int? id;
  final int? ventaId;
  final int productoId;
  final String nombreProducto;
  final int cantidad;
  final double precioUnitario;
  final double subtotal;

  const DetalleVenta({
    this.id,
    this.ventaId,
    required this.productoId,
    required this.nombreProducto,
    required this.cantidad,
    required this.precioUnitario,
    required this.subtotal,
  });
}
