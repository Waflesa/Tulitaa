import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_constants.dart';
import '../../core/utils/formato.dart';
import '../../domain/entities/operacion.dart';
import '../viewmodels/compra_proveedor_viewmodel.dart';
import 'compras_screen.dart';
import 'inventario_screen.dart';
import 'nueva_venta_screen.dart';
import 'proveedores_pagos_screen.dart';
import 'reportes_screen.dart';

class InicioScreen extends StatelessWidget {
  const InicioScreen({super.key});

  void _abrir(BuildContext context, Widget pantalla) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => pantalla));
  }

  @override
  Widget build(BuildContext context) {
    final compras = context.watch<CompraProveedorViewModel>().historialCompras;
    final ahora = DateTime.now();
    final pasadoManana = DateTime(ahora.year, ahora.month, ahora.day + 2);
    return Scaffold(
      appBar: AppBar(title: const Text(AppConstants.appName)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            FilledButton.tonalIcon(
              onPressed: () => _abrir(context, const InventarioScreen()),
              icon: const Icon(Icons.inventory_2_outlined),
              label: const Text('INVENTARIO'),
            ),
            const SizedBox(height: 12),
            FilledButton.tonalIcon(
              onPressed: () => _abrir(context, const ProveedoresPagosScreen()),
              icon: const Icon(Icons.local_shipping_outlined),
              label: const Text('PROVEEDORES Y PAGOS'),
            ),
            const SizedBox(height: 12),
            FilledButton.tonalIcon(
              onPressed: () => _abrir(context, const ComprasScreen()),
              icon: const Icon(Icons.shopping_cart_outlined),
              label: const Text('COMPRAS'),
            ),
            const SizedBox(height: 12),
            FilledButton.tonalIcon(
              onPressed: () => _abrir(context, const NuevaVentaScreen()),
              icon: const Icon(Icons.point_of_sale_outlined),
              label: const Text('NUEVA VENTA'),
            ),
            const SizedBox(height: 12),
            FilledButton.tonalIcon(
              onPressed: () => _abrir(context, const ReportesScreen()),
              icon: const Icon(Icons.bar_chart),
              label: const Text('REPORTES'),
            ),
            FutureBuilder(
              future: compras,
              builder: (context, snapshot) {
                final entregas =
                    (snapshot.data ?? const <Compra>[]).where((compra) {
                  final entrega = compra.fechaEntrega;
                  return compra.fechaRecepcion == null &&
                      entrega != null &&
                      entrega.isBefore(pasadoManana);
                }).toList();
                if (entregas.isEmpty) return const SizedBox.shrink();
                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Entregas pendientes',
                            style: Theme.of(context).textTheme.titleMedium),
                        for (final compra in entregas)
                          Text(
                              '${compra.proveedor} · ${Formato.fecha(compra.fechaEntrega!)}'),
                      ],
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
