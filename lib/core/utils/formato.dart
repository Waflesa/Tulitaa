import 'package:intl/intl.dart';

/// Utilidades de formato para mostrar dinero en córdobas y fechas.
class Formato {
  Formato._();

  static final NumberFormat _moneda =
      NumberFormat.currency(locale: 'es_NI', symbol: 'C\$ ', decimalDigits: 2);

  static String moneda(double valor) => _moneda.format(valor);

  /// Recargo como texto, p. ej. 0.20 -> "20%".
  static String porcentaje(double valor) =>
      '${(valor * 100).toStringAsFixed(0)}%';

  /// Fecha corta día/mes/año, p. ej. "03/12/2026".
  static String fecha(DateTime fecha) =>
      '${_dos(fecha.day)}/${_dos(fecha.month)}/${fecha.year}';

  /// Redondea al centavo (mitad hacia arriba) antes de guardar un importe.
  static double redondear(double valor) => (valor * 100).roundToDouble() / 100;

  static String _dos(int n) => n.toString().padLeft(2, '0');
}
