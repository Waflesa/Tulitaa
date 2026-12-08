import 'package:flutter/foundation.dart';

import '../../domain/entities/producto.dart';
import '../../domain/repositories/producto_repository.dart';
import '../../domain/repositories/respaldo_repository.dart';

/// ViewModel del tablero de inicio: avisos de productos por acabarse (RF-03)
/// y copia de seguridad manual (CU-13).
class InicioViewModel extends ChangeNotifier {
  final ProductoRepository _repositorio;
  final RespaldoRepository _respaldo;

  InicioViewModel(this._repositorio, this._respaldo);

  List<Producto> _alertas = [];
  bool _hayProductos = false;
  bool _cargando = true;
  bool _respaldando = false;
  String? _error;

  /// Productos agotados o en su punto de reorden; los agotados primero.
  List<Producto> get alertas => List.unmodifiable(_alertas);
  int get agotados => _alertas.where((p) => p.agotado).length;
  bool get hayProductos => _hayProductos;
  bool get cargando => _cargando;
  bool get respaldando => _respaldando;
  String? get error => _error;

  Future<void> cargar() async {
    _cargando = true;
    _error = null;
    notifyListeners();
    try {
      final productos = await _repositorio.obtenerTodos();
      _hayProductos = productos.isNotEmpty;
      _alertas = productos.where((producto) => producto.stockBajo).toList()
        ..sort((a, b) {
          final porStock = a.stock.compareTo(b.stock);
          if (porStock != 0) return porStock;
          return a.nombre.toLowerCase().compareTo(b.nombre.toLowerCase());
        });
    } catch (_) {
      _error = 'No se pudieron revisar las existencias.';
    } finally {
      _cargando = false;
      notifyListeners();
    }
  }

  /// Devuelve la ruta del archivo creado, o null si falló.
  Future<String?> crearRespaldo() async {
    _respaldando = true;
    notifyListeners();
    try {
      return await _respaldo.exportar();
    } catch (_) {
      return null;
    } finally {
      _respaldando = false;
      notifyListeners();
    }
  }
}
