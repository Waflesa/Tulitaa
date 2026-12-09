import 'package:flutter_test/flutter_test.dart';
import 'package:pulperia_tulita/domain/entities/operacion.dart';

void main() {
  test('una línea comprada por lote conserva el total exacto', () {
    const linea = LineaOperacion(
      productoId: 1,
      nombre: 'Maizena',
      cantidad: 24,
      unitario: 833, // C$8.33 por unidad
      totalCentavos: 20000, // C$200 pagados por el lote
    );

    expect(linea.unitario, 833);
    expect(linea.subtotal, 20000);
  });

  test('sin total de lote, el subtotal usa cantidad × costo unitario', () {
    const linea = LineaOperacion(
      productoId: 1,
      nombre: 'Arroz',
      cantidad: 10,
      unitario: 500,
    );

    expect(linea.subtotal, 5000);
  });

  test('el detalle de compra conserva el total del lote', () {
    const detalle = DetalleCompra(
      productoId: 1,
      cantidad: 100,
      costoUnitario: 10,
      total: 1000,
    );

    expect(detalle.subtotal, 1000);
  });
}
