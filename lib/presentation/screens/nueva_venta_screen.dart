import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../domain/entities/operacion.dart';
import '../../domain/entities/venta.dart';
import '../../domain/repositories/venta_repository.dart';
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
        final repositorio = context.read<VentaRepository>();
        final inventario = context.read<InventarioViewModel>();
        await repositorio.registrarVenta([
          for (final linea in _lineas)
            DetalleVenta(
                productoId: linea.productoId,
                productoNombre: linea.nombre,
                cantidad: linea.cantidad,
                precioUnitario: linea.unitario / 100,
                costoUnitario: 0), // El repositorio captura el costo vigente.
        ]);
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
