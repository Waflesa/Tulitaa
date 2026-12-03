/// Constantes globales de la aplicación.
class AppConstants {
  AppConstants._();

  static const String appName = 'Pulpería Tulita';

  // --- Base de datos ---
  static const String dbName = 'pulperia_tulita.db';

  /// v5: esquema base con pedidos pendientes y migración del inventario local.
  static const int dbVersion = 5;

  static const String tablaCategorias = 'categorias';
  static const String tablaProveedores = 'proveedores';
  static const String tablaProductos = 'productos';
  static const String tablaMovimientos = 'movimientos_inventario';
  static const String tablaVentas = 'ventas';
  static const String tablaDetallesVenta = 'detalles_venta';
  static const String tablaCompras = 'compras';
  static const String tablaDetallesCompra = 'detalles_compra';
  static const String tablaPagos = 'pagos_proveedor';

  // --- Regla de negocio ---
  /// Recargo por defecto sobre el costo (20 %). Precio venta = costo * (1 + margen).
  static const double margenGanancia = 0.20;

  /// Recargos permitidos (RF-05). La tabla productos solo acepta estos valores.
  static const List<double> margenes = [0.20, 0.30];

  /// Punto de reorden por defecto de cada producto nuevo (RF-03).
  static const int stockBajo = 5;

  /// Categorías predefinidas: evitan escribir y reducen errores de digitación.
  /// Se insertan en la tabla categorias al crear la base.
  static const List<String> categorias = [
    'Abarrotes',
    'Granos básicos',
    'Bebidas',
    'Lácteos y huevos',
    'Dulces y snacks',
    'Limpieza e higiene',
    'Otros',
  ];
}
