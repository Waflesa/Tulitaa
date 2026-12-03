import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/utils/formato.dart';
import '../../domain/entities/resumen_operativo.dart';
import '../../domain/repositories/ventas_reportes_repository.dart';
import '../viewmodels/reporte_viewmodel.dart';
import '../widgets/formulario_operacion.dart';

class ReportesScreen extends StatelessWidget {
  const ReportesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) =>
          ReporteViewModel(context.read<VentasReportesRepository>()),
      child: const _Informe(),
    );
  }
}

class _Informe extends StatelessWidget {
  const _Informe();

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ReporteViewModel>();
    return Scaffold(
      appBar: AppBar(title: const Text('Reportes')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            SegmentedButton<PeriodoReporte>(
              style: ButtonStyle(
                  minimumSize: WidgetStateProperty.all(const Size(0, 64))),
              segments: const [
                ButtonSegment(
                    value: PeriodoReporte.diario, label: Text('Diario')),
                ButtonSegment(
                    value: PeriodoReporte.semanal, label: Text('Semanal')),
              ],
              selected: {vm.periodo},
              onSelectionChanged: (valores) => vm.elegirPeriodo(valores.single),
            ),
            const SizedBox(height: 12),
            FechaBoton(
              etiqueta: 'Fecha',
              fecha: vm.fecha,
              ultima: DateTime.now(),
              onChanged: vm.elegirFecha,
            ),
            const SizedBox(height: 12),
            if (vm.periodo == PeriodoReporte.semanal)
              Text('${Formato.fecha(vm.desde)} al ${Formato.fecha(vm.hasta)}'),
            FutureBuilder(
              future: vm.resumen,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return FilledButton.tonal(
                    onPressed: vm.recargar,
                    child: const Text('REINTENTAR CARGA'),
                  );
                }
                return _Totales(resumen: snapshot.requireData);
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _Totales extends StatelessWidget {
  const _Totales({required this.resumen});

  final ResumenOperativo resumen;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 12),
        Text('Flujo de caja', style: tema.titleLarge),
        _importe('Ingresos por ventas', resumen.ingresos),
        _importe('Pagos a proveedores', resumen.pagos),
        _importe('Flujo neto', resumen.flujoNeto),
        const SizedBox(height: 16),
        Text('Operación y ganancia', style: tema.titleLarge),
        _importe('Compras recibidas', resumen.compras),
        _importe('Costo de productos vendidos', resumen.costoVendido),
        _importe('Ganancia estimada', resumen.ganancia),
      ],
    );
  }

  Widget _importe(String titulo, int centavos) {
    return Card(
      child: ListTile(
        title: Text(titulo),
        subtitle: Text(Formato.centavos(centavos)),
      ),
    );
  }
}
