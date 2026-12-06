import 'detalle_venta.dart';

/// Entidad de dominio: una venta realizada en la pulpería.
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
