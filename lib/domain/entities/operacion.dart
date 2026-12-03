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

class Compra {
  const Compra({
    required this.id,
    required this.proveedor,
    required this.fecha,
    required this.fechaEntrega,
    required this.fechaRecepcion,
    required this.lineas,
  });

  final int id;
  final String proveedor;
  final DateTime fecha;
  final DateTime? fechaEntrega;
  final DateTime? fechaRecepcion;
  final List<LineaOperacion> lineas;

  int get total => lineas.fold(0, (suma, linea) => suma + linea.subtotal);
}

enum MetodoPago { efectivo, transferencia, otro }

class PagoProveedor {
  const PagoProveedor({
    required this.proveedor,
    required this.compraId,
    required this.fecha,
    required this.monto,
    required this.metodo,
  });

  final String proveedor;
  final int? compraId;
  final DateTime fecha;
  final int monto;
  final MetodoPago metodo;
}

class OperacionInvalida implements Exception {
  const OperacionInvalida(this.mensaje);

  final String mensaje;
}
