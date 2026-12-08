import '../../domain/entities/venta.dart';
import 'detalle_venta_model.dart';

/// Modelo de datos: traduce entre la venta y SQLite.
class VentaModel extends Venta {
  const VentaModel({
    super.id,
    required super.fecha,
    required super.total,
    super.detalles = const [],
  });

  factory VentaModel.fromEntity(Venta v) => VentaModel(
        id: v.id,
        fecha: v.fecha,
        total: v.total,
        detalles: v.detalles,
      );

  factory VentaModel.fromMap(
    Map<String, Object?> map, {
    List<DetalleVentaModel> detalles = const [],
  }) =>
      VentaModel(
        id: map['id'] as int?,
        fecha: DateTime.parse(map['fecha'] as String),
        total: (map['total'] as num).toDouble(),
        detalles: detalles,
      );

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'fecha': fecha.toIso8601String(),
        'total': total,
      };
}
