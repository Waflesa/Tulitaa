/// Contrato de la copia de seguridad manual (CU-13). No es sincronización:
/// solo deja un archivo que se puede copiar a una computadora.
abstract class RespaldoRepository {
  /// Crea la copia y devuelve la ruta del archivo creado.
  Future<String> exportar();
}
