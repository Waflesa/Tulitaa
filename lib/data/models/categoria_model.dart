import '../../domain/entities/categoria.dart';

/// Modelo de datos: traduce entre la entidad y las filas de SQLite.
class CategoriaModel extends Categoria {
  const CategoriaModel({super.id, required super.nombre});

  factory CategoriaModel.fromMap(Map<String, Object?> map) => CategoriaModel(
        id: map['id'] as int?,
        nombre: map['nombre'] as String,
      );

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'nombre': nombre,
      };
}
