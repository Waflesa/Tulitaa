import 'package:flutter_test/flutter_test.dart';
import 'package:pulperia_tulita/core/utils/formato.dart';

void main() {
  test('lee cantidades enteras y fraccionarias con punto o coma', () {
    expect(Formato.leerCantidad('1.5'), 1.5);
    expect(Formato.leerCantidad('1,5'), 1.5);
    expect(Formato.leerCantidad('0,25'), 0.25);
    expect(Formato.leerCantidad('2'), 2);
  });
}
