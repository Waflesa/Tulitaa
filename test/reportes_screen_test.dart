import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:pulperia_tulita/core/utils/formato.dart';
import 'package:pulperia_tulita/domain/entities/resumen_periodo.dart';
import 'package:pulperia_tulita/domain/repositories/reporte_repository.dart';
import 'package:pulperia_tulita/presentation/screens/reportes_screen.dart';
import 'package:pulperia_tulita/presentation/viewmodels/reporte_viewmodel.dart';

void main() {
  test('RF-09: una semana cruza el año y el fin de la consulta es exclusivo',
      () async {
    final repositorio = _ReportesEnMemoria();
    final vm = ReporteViewModel(repositorio);
    addTearDown(vm.dispose);
    await vm.resumen;

    vm.elegirFecha(DateTime(2027, 1, 1, 17));
    await vm.resumen;
    expect(repositorio.consultas.last,
        (DateTime(2027, 1, 1), DateTime(2027, 1, 2)));

    vm.elegirPeriodo(PeriodoReporte.semanal);
    await vm.resumen;
    expect(vm.desde, DateTime(2026, 12, 28));
    expect(vm.hasta, DateTime(2027, 1, 3));
    expect(repositorio.consultas.last,
        (DateTime(2026, 12, 28), DateTime(2027, 1, 4)));
  });

  testWidgets(
      'CU-12: reintenta la consulta y presenta un periodo sin actividad',
      (tester) async {
    final repositorio = _ReportesEnMemoria()..fallar = true;
    await tester.pumpWidget(
      Provider<ReporteRepository>.value(
        value: repositorio,
        child: const MaterialApp(home: ReportesScreen()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('REINTENTAR CARGA'), findsOneWidget);
    expect(find.text('Flujo neto'), findsNothing);

    repositorio.fallar = false;
    await tester.tap(find.text('REINTENTAR CARGA'));
    await tester.pumpAndSettle();
    expect(repositorio.consultas, hasLength(2));
    expect(repositorio.consultas.first, repositorio.consultas.last);
    expect(find.text('REINTENTAR CARGA'), findsNothing);
    final flujo = find.ancestor(
        of: find.text('Flujo neto'), matching: find.byType(ListTile));
    expect(find.descendant(of: flujo, matching: find.text(Formato.moneda(0))),
        findsOneWidget);
  });
}

class _ReportesEnMemoria implements ReporteRepository {
  final consultas = <(DateTime, DateTime)>[];
  bool fallar = false;

  @override
  Future<ResumenPeriodo> resumen(DateTime desde, DateTime hasta) async {
    consultas.add((desde, hasta));
    if (fallar) throw StateError('Consulta de prueba fallida');
    return ResumenPeriodo(
      desde: desde,
      hasta: hasta,
      cantidadVentas: 0,
      ingresos: 0,
      costoVendido: 0,
      compras: 0,
      pagos: 0,
    );
  }

  @override
  Future<List<TotalProveedor>> totalesPorProveedor(
          DateTime desde, DateTime hasta) async =>
      [];
}
