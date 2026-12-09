import 'package:intl/intl.dart';

/// Utilidades de formato para mostrar dinero en córdobas.
class Formato {
  Formato._();

  static final NumberFormat _moneda =
      NumberFormat.currency(locale: 'es_NI', symbol: 'C\$ ', decimalDigits: 2);

  static final NumberFormat _cantidad =
      NumberFormat('#,##0.##', 'es_NI');

  static String moneda(double valor) => _moneda.format(valor);

  static String centavos(int valor) => moneda(valor / 100);

  /// Muestra una cantidad sin decimales innecesarios: 24, 1,5, 0,25.
  static String cantidad(num valor) => _cantidad.format(valor);

  /// Lee cantidades escritas con punto o coma (1.5 o 1,5).
  /// Acepta hasta dos decimales y, si [permitirCero], también el cero.
  static double? leerCantidad(String texto, {bool permitirCero = false}) {
    final limpio = texto.trim().replaceAll(',', '.');
    if (!RegExp(r'^\d{1,7}(?:\.\d{1,2})?$').hasMatch(limpio)) return null;
    final valor = double.parse(limpio);
    if (permitirCero ? valor < 0 : valor <= 0) return null;
    if (valor > 1000000) return null;
    return (valor * 100).roundToDouble() / 100;
  }

  static String porcentaje(double valor) =>
      '${(valor * 100).toStringAsFixed(0)}%';

  static double redondear(double valor) => (valor * 100).roundToDouble() / 100;

  static String fecha(DateTime valor) => DateFormat('dd/MM/yyyy').format(valor);

  static String fechaSql(DateTime valor) =>
      DateFormat('yyyy-MM-dd').format(valor);

  static int? leerCentavos(String texto) {
    final partes =
        RegExp(r'^(\d{1,9})(?:[.,](\d{1,2}))?$').firstMatch(texto.trim());
    if (partes == null) return null;
    final entero = int.parse(partes[1]!);
    final decimal = int.parse((partes[2] ?? '').padRight(2, '0'));
    final monto = entero * 100 + decimal;
    return monto > 0 && monto <= 10000000000 ? monto : null;
  }
}
