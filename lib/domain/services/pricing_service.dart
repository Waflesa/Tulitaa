import '../../core/constants/app_constants.dart';
import '../../core/utils/formato.dart';

/// Servicio con la regla de negocio de precios.
///
/// Regla: Precio de venta = Costo * (1 + margen), con margen de 20 % o 30 %.
///
/// El precio NO se guarda en la base de datos: se calcula siempre a partir
/// del costo y del margen de cada producto. Así, si el costo cambia, todos
/// los precios quedan consistentes sin migrar datos.
class PricingService {
  /// Margen que se usa cuando no se indica el del producto.
  final double margen;

  const PricingService({this.margen = AppConstants.margenGanancia});

  /// Precio de venta sugerido, redondeado a 2 decimales (centavos).
  double precioVenta(double costo, [double? margen]) =>
      Formato.redondear(costo * (1 + (margen ?? this.margen)));

  /// Ganancia en córdobas por unidad vendida.
  double ganancia(double costo, [double? margen]) =>
      Formato.redondear(precioVenta(costo, margen) - costo);

  /// Margen expresado como texto, p. ej. "20%".
  String get margenTexto => Formato.porcentaje(margen);
}
