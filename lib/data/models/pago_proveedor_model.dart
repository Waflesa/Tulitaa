import '../../domain/entities/pago_proveedor.dart';

/// Modelo de datos: traduce entre la entidad y las filas de SQLite.
class PagoProveedorModel extends PagoProveedor {
  const PagoProveedorModel({
    super.id,
    required super.proveedorId,
    super.proveedorNombre,
    super.compraId,
    required super.fecha,
    required super.monto,
    required super.metodo,
  });

  /// Acepta la columna opcional `proveedor_nombre` obtenida con un JOIN.
  factory PagoProveedorModel.fromMap(Map<String, Object?> map) =>
      PagoProveedorModel(
        id: map['id'] as int?,
        proveedorId: map['proveedor_id'] as int,
        proveedorNombre: (map['proveedor_nombre'] as String?) ?? '',
        compraId: map['compra_id'] as int?,
        fecha: DateTime.parse(map['fecha'] as String),
        monto: (map['monto'] as num).toDouble(),
        metodo: MetodoPago.values.byName(map['metodo'] as String),
      );

  static Map<String, Object?> toMap(PagoProveedor p) => {
        if (p.id != null) 'id': p.id,
        'proveedor_id': p.proveedorId,
        'compra_id': p.compraId,
        'fecha': p.fecha.toIso8601String(),
        'monto': p.monto,
        'metodo': p.metodo.name,
      };
}
