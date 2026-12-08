export 'compra.dart';
export 'pago_proveedor.dart';

class LineaOperacion {
  const LineaOperacion({
    required this.productoId,
    required this.nombre,
    required this.cantidad,
    required this.unitario,
  });

  final int productoId;
  final String nombre;
  final int cantidad;
  final int unitario;

  int get subtotal => cantidad * unitario;
}

class OperacionInvalida implements Exception {
  const OperacionInvalida(this.mensaje);

  final String mensaje;
}
