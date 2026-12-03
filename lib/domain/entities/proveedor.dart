/// Entidad de dominio: proveedor de mercadería (RF-07).
/// Solo el nombre es obligatorio; teléfono y contacto son opcionales.
class Proveedor {
  static const maxNombre = 100;
  static const maxTelefono = 20;
  static const maxContacto = 100;

  final int? id;
  final String nombre;
  final String? telefono;
  final String? contacto;

  const Proveedor({
    this.id,
    required this.nombre,
    this.telefono,
    this.contacto,
  });

  Proveedor copyWith({String? nombre, String? telefono, String? contacto}) {
    return Proveedor(
      id: id,
      nombre: nombre ?? this.nombre,
      telefono: telefono ?? this.telefono,
      contacto: contacto ?? this.contacto,
    );
  }
}
