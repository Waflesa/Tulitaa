import '../../domain/entities/movimiento_inventario.dart';

/// Modelo de datos: traduce entre la entidad y las filas de SQLite.
/// Los enums se guardan por su nombre ('entrada', 'venta', ...).
class MovimientoInventarioModel extends MovimientoInventario {
  const MovimientoInventarioModel({
    super.id,
    required super.productoId,
    super.ventaId,
    super.compraId,
    required super.tipo,
    required super.origen,
    required super.cantidad,
    required super.fecha,
  });

  factory MovimientoInventarioModel.fromEntity(MovimientoInventario m) =>
      MovimientoInventarioModel(
        id: m.id,
        productoId: m.productoId,
        ventaId: m.ventaId,
        compraId: m.compraId,
        tipo: m.tipo,
        origen: m.origen,
        cantidad: m.cantidad,
        fecha: m.fecha,
      );

  factory MovimientoInventarioModel.fromMap(Map<String, Object?> map) =>
      MovimientoInventarioModel(
        id: map['id'] as int?,
        productoId: map['producto_id'] as int,
        ventaId: map['venta_id'] as int?,
        compraId: map['compra_id'] as int?,
        tipo: TipoMovimiento.values.byName(map['tipo'] as String),
        origen: OrigenMovimiento.values.byName(map['origen'] as String),
        cantidad: (map['cantidad'] as num).toDouble(),
        fecha: DateTime.parse(map['fecha'] as String),
      );

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'producto_id': productoId,
        'venta_id': ventaId,
        'compra_id': compraId,
        'tipo': tipo.name,
        'origen': origen.name,
        'cantidad': cantidad,
        'fecha': fecha.toIso8601String(),
      };
}
