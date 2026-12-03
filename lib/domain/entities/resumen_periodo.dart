/// Totales de un periodo para el módulo de reportes (RF-09).
class ResumenPeriodo {
  final DateTime desde;
  final DateTime hasta;
  final int cantidadVentas;
  final double ingresos; // suma de las ventas
  final double costoVendido; // costo de lo vendido (foto del costo)
  final double compras; // mercadería recibida
  final double pagos; // dinero pagado a proveedores

  const ResumenPeriodo({
    required this.desde,
    required this.hasta,
    required this.cantidadVentas,
    required this.ingresos,
    required this.costoVendido,
    required this.compras,
    required this.pagos,
  });

  /// Ganancia estimada: precio vendido menos costo.
  double get ganancia => ingresos - costoVendido;

  /// Flujo de caja del periodo: lo que entró por ventas menos lo pagado.
  double get flujoCaja => ingresos - pagos;
}

/// Compras y pagos agrupados por proveedor, para el reporte.
class TotalProveedor {
  final int proveedorId;
  final String proveedorNombre;
  final double compras;
  final double pagos;

  const TotalProveedor({
    required this.proveedorId,
    required this.proveedorNombre,
    required this.compras,
    required this.pagos,
  });

  /// Lo que todavía se le debe al proveedor en el periodo.
  double get saldo => compras - pagos;
}
