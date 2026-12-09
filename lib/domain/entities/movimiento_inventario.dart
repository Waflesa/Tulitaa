/// Entrada suma existencias; salida las resta.
enum TipoMovimiento { entrada, salida }

/// Qué operación causó el movimiento.
enum OrigenMovimiento { venta, compra, ajuste }

/// Entidad de dominio: registro histórico de cada cambio de stock (RF-02).
class MovimientoInventario {
  final int? id;
  final int productoId;
  final int? ventaId; // solo si origen = venta
  final int? compraId; // solo si origen = compra
  final TipoMovimiento tipo;
  final OrigenMovimiento origen;
  final double cantidad; // siempre positiva; el tipo indica el sentido
  final DateTime fecha;

  const MovimientoInventario({
    this.id,
    required this.productoId,
    this.ventaId,
    this.compraId,
    required this.tipo,
    required this.origen,
    required this.cantidad,
    required this.fecha,
  });
}
