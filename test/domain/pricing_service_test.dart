import 'package:flutter_test/flutter_test.dart';
import 'package:pulperia_tulita/domain/entities/producto.dart';
import 'package:pulperia_tulita/domain/services/pricing_service.dart';

void main() {
  const pricing = PricingService();

  group('PricingService (RF-05)', () {
    test('costo 100 muestra 120 con 20 % y 130 con 30 %', () {
      expect(pricing.precioVenta(100), 120);
      expect(pricing.precioVenta(100, 0.30), 130);
    });

    test('redondea al centavo', () {
      expect(pricing.precioVenta(18.55), 22.26);
      expect(pricing.ganancia(18.55), 3.71);
    });
  });

  group('Punto de reorden (RF-03)', () {
    Producto conStock(double stock) => Producto(
          nombre: 'Arroz',
          categoriaId: 1,
          costo: 10,
          stock: stock,
          creadoEn: DateTime(2026),
        );

    test('con mínimo 5, un stock de 5 es "stock bajo"', () {
      expect(conStock(5).stockBajo, isTrue);
      expect(conStock(5).agotado, isFalse);
    });

    test('un stock de 0 es "AGOTADO"', () {
      expect(conStock(0).agotado, isTrue);
    });

    test('un stock de 6 no muestra alerta', () {
      expect(conStock(6).stockBajo, isFalse);
    });
  });
}
