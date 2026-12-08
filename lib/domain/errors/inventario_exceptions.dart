/// Se lanza cuando una salida pide más unidades de las disponibles (RF-04).
/// La operación completa se revierte y no se escribe nada.
class StockInsuficienteException implements Exception {
  final int productoId;
  final String productoNombre;
  final int disponible;
  final int solicitado;

  const StockInsuficienteException({
    required this.productoId,
    required this.productoNombre,
    required this.disponible,
    required this.solicitado,
  });

  @override
  String toString() => 'No hay suficiente $productoNombre: '
      'quedan $disponible y se pidieron $solicitado.';
}

/// Se lanza al intentar eliminar un producto que ya tiene ventas, compras
/// o ajustes, para no romper el historial.
class ProductoConMovimientosException implements Exception {
  final String productoNombre;

  const ProductoConMovimientosException(this.productoNombre);

  @override
  String toString() => '$productoNombre ya tiene ventas o compras '
      'registradas y no se puede eliminar.';
}
