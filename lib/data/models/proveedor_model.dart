import '../../domain/entities/proveedor.dart';

/// Modelo de datos: traduce entre la entidad y las filas de SQLite.
class ProveedorModel extends Proveedor {
  const ProveedorModel({
    super.id,
    required super.nombre,
    super.telefono,
    super.contacto,
  });

  factory ProveedorModel.fromEntity(Proveedor p) => ProveedorModel(
        id: p.id,
        nombre: p.nombre,
        telefono: p.telefono,
        contacto: p.contacto,
      );

  factory ProveedorModel.fromMap(Map<String, Object?> map) => ProveedorModel(
        id: map['id'] as int?,
        nombre: map['nombre'] as String,
        telefono: map['telefono'] as String?,
        contacto: map['contacto'] as String?,
      );

  /// Los opcionales vacíos se guardan como NULL.
  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'nombre': nombre.trim(),
        'telefono': _vacioANulo(telefono),
        'contacto': _vacioANulo(contacto),
      };

  static String? _vacioANulo(String? texto) =>
      (texto == null || texto.trim().isEmpty) ? null : texto.trim();
}
