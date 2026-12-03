import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_constants.dart';
import '../../core/utils/formato.dart';
import '../../domain/entities/operacion.dart';
import '../viewmodels/compra_proveedor_viewmodel.dart';
import 'compras_screen.dart';
import 'inventario_screen.dart';
import 'proveedores_pagos_screen.dart';

class InicioScreen extends StatefulWidget {
  const InicioScreen({super.key});

  @override
  State<InicioScreen> createState() => _InicioScreenState();
}

class _InicioScreenState extends State<InicioScreen> {
  late Future<List<Compra>> _compras;

  @override
  void initState() {
    super.initState();
    _compras = context.read<CompraProveedorViewModel>().compras();
  }

  Future<void> _abrir(Widget pantalla) async {
    await Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => pantalla));
    if (mounted) {
      setState(
          () => _compras = context.read<CompraProveedorViewModel>().compras());
    }
  }

  @override
  Widget build(BuildContext context) {
    final ahora = DateTime.now();
    final pasadoManana = DateTime(ahora.year, ahora.month, ahora.day + 2);
    return Scaffold(
      appBar: AppBar(title: const Text(AppConstants.appName)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            FilledButton.tonalIcon(
              onPressed: () => _abrir(const InventarioScreen()),
              icon: const Icon(Icons.inventory_2_outlined),
              label: const Text('INVENTARIO'),
            ),
            const SizedBox(height: 12),
            FilledButton.tonalIcon(
              onPressed: () => _abrir(const ProveedoresPagosScreen()),
              icon: const Icon(Icons.local_shipping_outlined),
              label: const Text('PROVEEDORES Y PAGOS'),
            ),
            const SizedBox(height: 12),
            FilledButton.tonalIcon(
              onPressed: () => _abrir(const ComprasScreen()),
              icon: const Icon(Icons.shopping_cart_outlined),
              label: const Text('COMPRAS'),
            ),
            FutureBuilder(
              future: _compras,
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
