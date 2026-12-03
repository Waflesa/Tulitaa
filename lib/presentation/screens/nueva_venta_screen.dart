import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../domain/entities/operacion.dart';
import '../../domain/repositories/ventas_reportes_repository.dart';
import '../viewmodels/inventario_viewmodel.dart';
import '../widgets/formulario_operacion.dart';
import '../widgets/partidas_operacion.dart';

class NuevaVentaScreen extends StatefulWidget {
  const NuevaVentaScreen({super.key});

  @override
  State<NuevaVentaScreen> createState() => _NuevaVentaScreenState();
}

class _NuevaVentaScreenState extends State<NuevaVentaScreen> {
  final _lineas = <LineaOperacion>[];

  @override
  Widget build(BuildContext context) {
    return FormularioOperacion(
      titulo: 'Venta de contado',
      guardar: () async {
        final repositorio = context.read<VentasReportesRepository>();
        final inventario = context.read<InventarioViewModel>();
        await repositorio.registrarVenta(List.of(_lineas), DateTime.now());
        await inventario.cargarProductos();
      },
      campos: [
        PartidasOperacion(
          lineas: _lineas,
          esVenta: true,
          onAgregar: (linea) => setState(() => _lineas.add(linea)),
          onQuitar: (linea) => setState(() => _lineas.remove(linea)),
        ),
      ],
    );
  }
}
