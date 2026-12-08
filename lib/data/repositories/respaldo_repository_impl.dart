import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';

import '../../domain/repositories/respaldo_repository.dart';
import '../database/database_helper.dart';

/// Guarda la copia en la carpeta de la app en el almacenamiento del teléfono
/// (Android/data/com.example.pulperia_tulita/files). Esa carpeta se ve al
/// conectar el teléfono por cable a una computadora y no pide permisos.
class RespaldoRepositoryImpl implements RespaldoRepository {
  final DatabaseHelper _dbHelper;

  RespaldoRepositoryImpl(this._dbHelper);

  @override
  Future<String> exportar() async {
    final carpeta = await getExternalStorageDirectory() ??
        await getApplicationDocumentsDirectory();
    final ahora = DateTime.now();
    String dos(int n) => n.toString().padLeft(2, '0');
    final nombre = 'respaldo_tulita_${ahora.year}-${dos(ahora.month)}-'
        '${dos(ahora.day)}_${dos(ahora.hour)}${dos(ahora.minute)}.db';

    final archivo =
        await _dbHelper.exportarRespaldo(join(carpeta.path, nombre));
    return archivo.path;
  }
}
