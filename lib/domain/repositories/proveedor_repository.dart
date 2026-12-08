import '../entities/proveedor.dart';

abstract class ProveedorRepository {
  Future<List<Proveedor>> obtenerTodos();
  Future<Proveedor> insertar(Proveedor proveedor);
}
