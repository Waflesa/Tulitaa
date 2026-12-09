import '../../domain/entities/venta.dart';

/// Modelo de datos: traduce entre la entidad y las filas de SQLite.
class VentaModel extends Venta {
  const VentaModel({
    super.id,
    required super.fecha,
    required super.total,
    super.detalles,
  });

  factory VentaModel.fromMap(
    Map<String, Object?> map, [
    List<DetalleVenta> detalles = const [],
  ]) =>
      VentaModel(
        id: map['id'] as int?,
        fecha: DateTime.parse(map['fecha'] as String),
        total: (map['total'] as num).toDouble(),
        detalles: detalles,
      );

  static Map<String, Object?> toMap(Venta v) => {
        if (v.id != null) 'id': v.id,
        'fecha': v.fecha.toIso8601String(),
        'total': v.total,
      };
}

/// Modelo de datos de cada línea de la venta.
class DetalleVentaModel extends DetalleVenta {
  const DetalleVentaModel({
    super.id,
    super.ventaId,
    required super.productoId,
    super.productoNombre,
    required super.cantidad,
    required super.precioUnitario,
    required super.costoUnitario,
  });

  /// Acepta la columna opcional `producto_nombre` obtenida con un JOIN.
  factory DetalleVentaModel.fromMap(Map<String, Object?> map) =>
      DetalleVentaModel(
        id: map['id'] as int?,
        ventaId: map['venta_id'] as int?,
        productoId: map['producto_id'] as int,
        productoNombre: (map['producto_nombre'] as String?) ?? '',
        cantidad: (map['cantidad'] as num).toDouble(),
        precioUnitario: (map['precio_unitario'] as num).toDouble(),
        costoUnitario: (map['costo_unitario'] as num).toDouble(),
      );

  static Map<String, Object?> toMap(DetalleVenta d, int ventaId) => {
        'venta_id': ventaId,
        'producto_id': d.productoId,
        'cantidad': d.cantidad,
        'precio_unitario': d.precioUnitario,
        'costo_unitario': d.costoUnitario,
      };
}
