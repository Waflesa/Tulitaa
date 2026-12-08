import 'package:flutter/foundation.dart';

import '../../domain/entities/proveedor.dart';
import '../../domain/repositories/proveedor_repository.dart';

class ProveedorViewModel extends ChangeNotifier {
  ProveedorViewModel(this._repositorio);

  final ProveedorRepository _repositorio;
  List<Proveedor> _proveedores = const [];
  bool _cargando = false;
  String? _errorCarga;

  List<Proveedor> get proveedores => _proveedores;
  bool get cargando => _cargando;
  String? get errorCarga => _errorCarga;

  Future<void> cargarProveedores() async {
    if (_cargando) return;
    _cargando = true;
    _errorCarga = null;
    notifyListeners();
    try {
      _actualizarLista(await _repositorio.obtenerTodos());
    } catch (_) {
      _errorCarga = 'No se pudo cargar la lista de proveedores.';
    } finally {
      _cargando = false;
      notifyListeners();
    }
  }

  Future<bool> guardarProveedor(Proveedor proveedor) async {
    try {
      final guardado = await _repositorio.insertar(proveedor);
      _actualizarLista([..._proveedores, guardado]);
      notifyListeners();
      return true;
    } catch (_) {
      return false;
    }
  }

  void _actualizarLista(List<Proveedor> proveedores) {
    final ordenados = List.of(proveedores)
      ..sort((a, b) {
        return a.nombre.toLowerCase().compareTo(b.nombre.toLowerCase());
      });
    _proveedores = List.unmodifiable(ordenados);
  }
}
