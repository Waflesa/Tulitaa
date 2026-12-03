import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../viewmodels/proveedor_viewmodel.dart';
import 'pagos_proveedores_screen.dart';
import 'proveedor_form_screen.dart';

class ProveedoresPagosScreen extends StatelessWidget {
  const ProveedoresPagosScreen({super.key});

  Future<void> _abrirFormulario(BuildContext context) async {
    final guardado = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const ProveedorFormScreen()),
    );
    if (guardado == true && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Proveedor guardado.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<ProveedorViewModel>();

    return Scaffold(
      appBar: AppBar(title: const Text('Proveedores')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              FilledButton.icon(
                onPressed: viewModel.cargando || viewModel.errorCarga != null
                    ? null
                    : () => _abrirFormulario(context),
                icon: const Icon(Icons.add),
                label: const Text('AGREGAR PROVEEDOR'),
              ),
              const SizedBox(height: 12),
              FilledButton.tonal(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const PagosProveedoresScreen(),
                  ),
                ),
                child: const Text('PAGOS A PROVEEDORES'),
              ),
              const SizedBox(height: 16),
              Expanded(child: _contenido(viewModel)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _contenido(ProveedorViewModel viewModel) {
    if (viewModel.cargando) {
      return const Center(child: CircularProgressIndicator());
    }
    final error = viewModel.errorCarga;
    if (error != null) {
      return ListView(
        children: [
          Text(error, textAlign: TextAlign.center),
          const SizedBox(height: 16),
          FilledButton.tonal(
            onPressed: viewModel.cargarProveedores,
            child: const Text('REINTENTAR'),
          ),
        ],
      );
    }
    final proveedores = viewModel.proveedores;
    if (proveedores.isEmpty) {
      return const Center(
        child: Text('Todavía no hay proveedores.', textAlign: TextAlign.center),
      );
    }

    return ListView.builder(
      itemCount: proveedores.length,
      itemBuilder: (context, index) {
        final proveedor = proveedores[index];
        final tema = Theme.of(context).textTheme;
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(proveedor.nombre, style: tema.titleMedium),
                if (proveedor.telefono != null)
                  Text('Teléfono: ${proveedor.telefono}',
                      style: tema.bodyLarge),
                if (proveedor.contacto != null)
                  Text('Contacto: ${proveedor.contacto}',
                      style: tema.bodyLarge),
              ],
            ),
          ),
        );
      },
    );
  }
}
