import '../../core/constants/app_constants.dart';
import '../../domain/entities/proveedor.dart';
import '../../domain/repositories/proveedor_repository.dart';
import '../database/database_helper.dart';
import '../models/proveedor_model.dart';

class ProveedorRepositoryImpl implements ProveedorRepository {
  ProveedorRepositoryImpl(this._dbHelper);

  final DatabaseHelper _dbHelper;

  @override
  Future<List<Proveedor>> obtenerTodos() async {
    final db = await _dbHelper.database;
    final filas = await db.query(AppConstants.tablaProveedores);
    return filas.map(ProveedorModel.fromMap).toList();
  }

  @override
  Future<Proveedor> insertar(Proveedor proveedor) async {
    final db = await _dbHelper.database;
    final datos = ProveedorModel.fromEntity(proveedor).toMap()..remove('id');
    final id = await db.insert(AppConstants.tablaProveedores, datos);
    return ProveedorModel.fromMap({...datos, 'id': id});
  }
}
