import '../../domain/entities/detalle_venta.dart';

/// Modelo de datos: traduce entre el detalle de venta y SQLite.
class DetalleVentaModel extends DetalleVenta {
  const DetalleVentaModel({
    super.id,
    super.ventaId,
    required super.productoId,
    required super.nombreProducto,
    required super.cantidad,
    required super.precioUnitario,
    required super.subtotal,
  });

  factory DetalleVentaModel.fromEntity(DetalleVenta d) => DetalleVentaModel(
        id: d.id,
        ventaId: d.ventaId,
        productoId: d.productoId,
        nombreProducto: d.nombreProducto,
        cantidad: d.cantidad,
        precioUnitario: d.precioUnitario,
        subtotal: d.subtotal,
      );

  factory DetalleVentaModel.fromMap(Map<String, Object?> map) =>
      DetalleVentaModel(
        id: map['id'] as int?,
        ventaId: map['venta_id'] as int?,
        productoId: map['producto_id'] as int,
        nombreProducto: map['nombre_producto'] as String,
        cantidad: map['cantidad'] as int,
        precioUnitario: (map['precio_unitario'] as num).toDouble(),
        subtotal: (map['subtotal'] as num).toDouble(),
      );

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'venta_id': ventaId,
        'producto_id': productoId,
        'nombre_producto': nombreProducto,
        'cantidad': cantidad,
        'precio_unitario': precioUnitario,
        'subtotal': subtotal,
      };
}
