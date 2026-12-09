export 'compra.dart';
export 'pago_proveedor.dart';

class LineaOperacion {
  const LineaOperacion({
    required this.productoId,
    required this.nombre,
    required this.cantidad,
    required this.unitario,
    this.totalCentavos,
  });

  final int productoId;
  final String nombre;

  /// Puede ser fraccionaria: 1.5 libras de un grano, por ejemplo.
  final double cantidad;

  /// Costo por unidad (o por libra) en centavos.
  final int unitario;

  /// Total real de la línea cuando se compró un lote. Si es null, el total
  /// se calcula como [cantidad] × [unitario].
  final int? totalCentavos;

  int get subtotal => totalCentavos ?? (cantidad * unitario).round();
}

class OperacionInvalida implements Exception {
  const OperacionInvalida(this.mensaje);

  final String mensaje;
}
