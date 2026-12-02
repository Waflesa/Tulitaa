import '../../core/constants/app_constants.dart';
import '../../domain/entities/proveedor.dart';
import '../../domain/repositories/proveedor_repository.dart';
import '../database/database_helper.dart';

class ProveedorRepositoryImpl implements ProveedorRepository {
  ProveedorRepositoryImpl(this._dbHelper);

  final DatabaseHelper _dbHelper;

  @override
  Future<List<Proveedor>> obtenerTodos() async {
    final db = await _dbHelper.database;
    final filas = await db.query(AppConstants.tablaProveedores);
    return filas
        .map((fila) => Proveedor(
              id: fila['id'] as int,
              nombre: fila['nombre'] as String,
              telefono: fila['telefono'] as String?,
              contacto: fila['contacto'] as String?,
            ))
        .toList();
  }

  @override
  Future<Proveedor> insertar(Proveedor proveedor) async {
    final db = await _dbHelper.database;
    final id = await db.insert(AppConstants.tablaProveedores, {
      'nombre': proveedor.nombre,
      'telefono': proveedor.telefono,
      'contacto': proveedor.contacto,
    });
    return Proveedor(
      id: id,
      nombre: proveedor.nombre,
      telefono: proveedor.telefono,
      contacto: proveedor.contacto,
    );
  }
}
