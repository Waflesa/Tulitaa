import '../../core/constants/app_constants.dart';

/// Entidad de dominio: un producto del inventario.
/// No conoce SQLite ni Flutter; solo describe el negocio.
class Producto {
  final int? id; // null mientras no se haya guardado
  final String nombre;
  final int categoriaId;

  /// Nombre de la categoría. Solo lectura: lo llena el repositorio.
  final String categoria;

  /// Proveedor habitual. Se usa en los reportes, no en la pantalla de precios.
  final int? proveedorId;

  final double costo; // costo vigente (el de la última compra)
  final double margen; // recargo sobre el costo: 0.20 o 0.30
  final double stock; // admite libras fraccionarias, por ejemplo 1.5
  final int stockMinimo; // punto de reorden (RF-03)
  final DateTime creadoEn;

  const Producto({
    this.id,
    required this.nombre,
    required this.categoriaId,
    this.categoria = '',
    this.proveedorId,
    required this.costo,
    this.margen = AppConstants.margenGanancia,
    required this.stock,
    this.stockMinimo = AppConstants.stockBajo,
    required this.creadoEn,
  });

  bool get agotado => stock <= 0;

  /// Verdadero cuando el stock llegó al punto de reorden (incluye agotado).
  bool get stockBajo => stock <= stockMinimo;

  Producto copyWith({
    String? nombre,
    int? categoriaId,
    String? categoria,
    int? proveedorId,
    double? costo,
    double? margen,
    double? stock,
    int? stockMinimo,
  }) {
    return Producto(
      id: id,
      nombre: nombre ?? this.nombre,
      categoriaId: categoriaId ?? this.categoriaId,
      categoria: categoria ?? this.categoria,
      proveedorId: proveedorId ?? this.proveedorId,
      costo: costo ?? this.costo,
      margen: margen ?? this.margen,
      stock: stock ?? this.stock,
      stockMinimo: stockMinimo ?? this.stockMinimo,
      creadoEn: creadoEn,
    );
  }
}
