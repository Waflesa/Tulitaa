import '../../domain/entities/producto.dart';

/// Modelo de datos: traduce entre la entidad y las filas de SQLite.
class ProductoModel extends Producto {
  const ProductoModel({
    super.id,
    required super.nombre,
    required super.categoriaId,
    super.categoria,
    super.proveedorId,
    required super.costo,
    super.margen,
    required super.stock,
    super.stockMinimo,
    required super.creadoEn,
  });

  factory ProductoModel.fromEntity(Producto p) => ProductoModel(
        id: p.id,
        nombre: p.nombre,
        categoriaId: p.categoriaId,
        categoria: p.categoria,
        proveedorId: p.proveedorId,
        costo: p.costo,
        margen: p.margen,
        stock: p.stock,
        stockMinimo: p.stockMinimo,
        creadoEn: p.creadoEn,
      );

  /// Espera la columna `categoria` (nombre) obtenida con un JOIN.
  factory ProductoModel.fromMap(Map<String, Object?> map) => ProductoModel(
        id: map['id'] as int?,
        nombre: map['nombre'] as String,
        categoriaId: map['categoria_id'] as int,
        categoria: (map['categoria'] as String?) ?? '',
        proveedorId: map['proveedor_id'] as int?,
        costo: (map['costo'] as num).toDouble(),
        margen: (map['margen'] as num).toDouble(),
        stock: (map['stock'] as num).toDouble(),
        stockMinimo: map['stock_minimo'] as int,
        creadoEn: DateTime.parse(map['creado_en'] as String),
      );

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'nombre': nombre,
        'categoria_id': categoriaId,
        'proveedor_id': proveedorId,
        'costo': costo,
        'margen': margen,
        'stock': stock,
        'stock_minimo': stockMinimo,
        'creado_en': creadoEn.toIso8601String(),
      };
}
