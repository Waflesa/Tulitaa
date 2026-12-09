import 'package:flutter/foundation.dart';

import '../../core/utils/formato.dart';
import '../../domain/entities/operacion.dart';
import '../../domain/entities/producto.dart';
import '../../domain/entities/venta.dart';
import '../../domain/errors/inventario_exceptions.dart';
import '../../domain/repositories/producto_repository.dart';
import '../../domain/repositories/venta_repository.dart';
import '../../domain/services/pricing_service.dart';

/// Línea temporal del carrito antes de confirmar la venta.
class LineaCarrito {
  final Producto producto;
  final double cantidad;

  const LineaCarrito({required this.producto, required this.cantidad});

  LineaCarrito copyWith({double? cantidad}) =>
      LineaCarrito(producto: producto, cantidad: cantidad ?? this.cantidad);
}

/// ViewModel (MVVM) para el punto de venta rápido.
class VentaViewModel extends ChangeNotifier {
  final ProductoRepository _productoRepository;
  final VentaRepository _ventaRepository;
  final PricingService pricing;

  VentaViewModel(this._productoRepository, this._ventaRepository, this.pricing);

  List<Producto> _productos = [];
  final Map<int, LineaCarrito> _carrito = {};
  bool _cargando = false;
  bool _guardando = false;
  String? _error;

  List<Producto> get productos => List.unmodifiable(_productos);
  List<LineaCarrito> get carrito {
    final items = _carrito.values.toList();
    items.sort((a, b) =>
        a.producto.nombre.toLowerCase().compareTo(b.producto.nombre.toLowerCase()));
    return List.unmodifiable(items);
  }

  bool get cargando => _cargando;
  bool get guardando => _guardando;
  String? get error => _error;
  bool get carritoVacio => _carrito.isEmpty;

  double cantidadEnCarrito(int productoId) =>
      _carrito[productoId]?.cantidad ?? 0;

  /// Precio de venta según el costo y el margen propio del producto.
  double precioDe(Producto producto) =>
      pricing.precioVenta(producto.costo, producto.margen);

  double get total {
    var suma = 0.0;
    for (final linea in _carrito.values) {
      suma += precioDe(linea.producto) * linea.cantidad;
    }
    return _redondear(suma);
  }

  double get totalArticulos =>
      _carrito.values.fold(0.0, (suma, linea) => suma + linea.cantidad);

  Future<void> cargarProductos() async {
    _cargando = true;
    _error = null;
    notifyListeners();
    try {
      _productos = await _productoRepository.obtenerTodos();
      _limpiarCarritoInvalido();
    } catch (_) {
      _error = 'No se pudo cargar los productos.';
    } finally {
      _cargando = false;
      notifyListeners();
    }
  }

  void agregarProducto(Producto producto) {
    if (producto.id == null || producto.stock <= 0) return;
    final actual = cantidadEnCarrito(producto.id!);
    if (actual >= producto.stock) {
      _error = 'No hay más stock disponible de "${producto.nombre}".';
      notifyListeners();
      return;
    }
    // Si queda menos de una unidad/libra, se agrega solo lo disponible.
    final restante = producto.stock - actual;
    final paso = restante >= 1 ? 1.0 : restante;
    _error = null;
    _carrito[producto.id!] = LineaCarrito(
      producto: producto,
      cantidad: _redondearCantidad(actual + paso),
    );
    notifyListeners();
  }

  void quitarProducto(Producto producto) {
    if (producto.id == null) return;
    final actual = cantidadEnCarrito(producto.id!);
    if (actual <= 0) return;
    _error = null;
    final paso = actual >= 1 ? 1.0 : actual;
    final nueva = _redondearCantidad(actual - paso);
    if (nueva <= 0) {
      _carrito.remove(producto.id!);
    } else {
      _carrito[producto.id!] =
          LineaCarrito(producto: producto, cantidad: nueva);
    }
    notifyListeners();
  }

  /// Fija una cantidad exacta, por ejemplo 1,5 libras de un grano.
  void establecerCantidad(Producto producto, double cantidad) {
    if (producto.id == null) return;
    final nueva = _redondearCantidad(cantidad);
    if (nueva <= 0) {
      _carrito.remove(producto.id!);
      _error = null;
      notifyListeners();
      return;
    }
    if (nueva > producto.stock) {
      _error = 'Solo hay ${Formato.cantidad(producto.stock)} disponibles '
          'de "${producto.nombre}".';
      notifyListeners();
      return;
    }
    _error = null;
    _carrito[producto.id!] =
        LineaCarrito(producto: producto, cantidad: nueva);
    notifyListeners();
  }

  void eliminarDelCarrito(int productoId) {
    _carrito.remove(productoId);
    notifyListeners();
  }

  void limpiarCarrito() {
    _carrito.clear();
    _error = null;
    notifyListeners();
  }

  /// Registra la venta y descuenta stock. Devuelve true si se guardó bien.
  Future<bool> confirmarVenta() async {
    if (_carrito.isEmpty) {
      _error = 'Agregue al menos un producto a la venta.';
      notifyListeners();
      return false;
    }

    _guardando = true;
    _error = null;
    notifyListeners();

    try {
      // El repositorio guarda el costo vigente y descuenta el stock en una
      // sola transacción; si algo falla, no se escribe nada.
      final detalles = _carrito.values
          .map((linea) => DetalleVenta(
                productoId: linea.producto.id!,
                productoNombre: linea.producto.nombre,
                cantidad: linea.cantidad,
                precioUnitario: precioDe(linea.producto),
                costoUnitario: linea.producto.costo,
              ))
          .toList();

      await _ventaRepository.registrarVenta(detalles);
      _carrito.clear();
      await cargarProductos();
      return true;
    } on StockInsuficienteException catch (e) {
      // Recarga para mostrar el stock real (cargarProductos limpia el error).
      await cargarProductos();
      _error = e.toString();
      return false;
    } on OperacionInvalida catch (e) {
      await cargarProductos();
      _error = e.mensaje;
      return false;
    } catch (_) {
      _error = 'No se pudo registrar la venta. Intente de nuevo.';
      return false;
    } finally {
      _guardando = false;
      notifyListeners();
    }
  }

  void _limpiarCarritoInvalido() {
    final idsValidos = _productos.map((p) => p.id).whereType<int>().toSet();
    _carrito.removeWhere((id, _) => !idsValidos.contains(id));

    for (final entry in _carrito.entries.toList()) {
      final producto = _productos.firstWhere((p) => p.id == entry.key);
      if (producto.stock <= 0) {
        _carrito.remove(entry.key);
      } else if (entry.value.cantidad > producto.stock) {
        _carrito[entry.key] = LineaCarrito(producto: producto, cantidad: producto.stock);
      } else {
        _carrito[entry.key] = LineaCarrito(producto: producto, cantidad: entry.value.cantidad);
      }
    }
  }

  double _redondear(double valor) => (valor * 100).roundToDouble() / 100;

  double _redondearCantidad(double valor) => _redondear(valor);
}
