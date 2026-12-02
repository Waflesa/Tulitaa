class Proveedor {
  static const maxNombre = 100;
  static const maxTelefono = 20;
  static const maxContacto = 100;

  const Proveedor({
    this.id,
    required this.nombre,
    this.telefono,
    this.contacto,
  });

  final int? id;
  final String nombre;
  final String? telefono;
  final String? contacto;
}
