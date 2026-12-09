import '../../domain/entities/compra.dart';

/// Modelo de datos: traduce entre la entidad y las filas de SQLite.
class CompraModel extends Compra {
  const CompraModel({
    super.id,
    required super.proveedorId,
    super.proveedorNombre,
    required super.fecha,
    super.fechaEntrega,
    super.fechaRecepcion,
    required super.total,
    super.detalles,
  });

  /// Acepta la columna opcional `proveedor_nombre` obtenida con un JOIN.
  factory CompraModel.fromMap(
    Map<String, Object?> map, [
    List<DetalleCompra> detalles = const [],
  ]) {
    final entrega = map['fecha_entrega'] as String?;
    final recepcion = map['fecha_recepcion'] as String?;
    return CompraModel(
      id: map['id'] as int?,
      proveedorId: map['proveedor_id'] as int,
      proveedorNombre: (map['proveedor_nombre'] as String?) ?? '',
      fecha: DateTime.parse(map['fecha'] as String),
      fechaEntrega: entrega == null ? null : DateTime.parse(entrega),
      fechaRecepcion: recepcion == null ? null : DateTime.parse(recepcion),
      total: (map['total'] as num).toDouble(),
      detalles: detalles,
    );
  }

  static Map<String, Object?> toMap(Compra c) => {
        if (c.id != null) 'id': c.id,
        'proveedor_id': c.proveedorId,
        'fecha': c.fecha.toIso8601String(),
        'fecha_entrega': c.fechaEntrega?.toIso8601String(),
        'fecha_recepcion': c.fechaRecepcion?.toIso8601String(),
        'total': c.total,
      };
}

/// Modelo de datos de cada línea de la compra.
class DetalleCompraModel extends DetalleCompra {
  const DetalleCompraModel({
    super.id,
    super.compraId,
    required super.productoId,
    super.productoNombre,
    required super.cantidad,
    required super.costoUnitario,
    super.total,
  });

  /// Acepta la columna opcional `producto_nombre` obtenida con un JOIN.
  factory DetalleCompraModel.fromMap(Map<String, Object?> map) =>
      DetalleCompraModel(
        id: map['id'] as int?,
        compraId: map['compra_id'] as int?,
        productoId: map['producto_id'] as int,
        productoNombre: (map['producto_nombre'] as String?) ?? '',
        cantidad: (map['cantidad'] as num).toDouble(),
        costoUnitario: (map['costo_unitario'] as num).toDouble(),
        total: (map['subtotal'] as num?)?.toDouble(),
      );

  static Map<String, Object?> toMap(DetalleCompra d, int compraId) => {
        'compra_id': compraId,
        'producto_id': d.productoId,
        'cantidad': d.cantidad,
        'costo_unitario': d.costoUnitario,
        'subtotal': d.subtotal,
      };
}
