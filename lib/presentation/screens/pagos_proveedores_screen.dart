import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/utils/formato.dart';
import '../../domain/entities/operacion.dart';
import '../viewmodels/compra_proveedor_viewmodel.dart';
import '../viewmodels/proveedor_viewmodel.dart';
import '../widgets/formulario_operacion.dart';
import '../widgets/lista_operaciones.dart';

class PagosProveedoresScreen extends StatefulWidget {
  const PagosProveedoresScreen({super.key});

  @override
  State<PagosProveedoresScreen> createState() => _PagosProveedoresScreenState();
}

class _PagosProveedoresScreenState extends State<PagosProveedoresScreen> {
  late Future<List<PagoProveedor>> _pagos;

  @override
  void initState() {
    super.initState();
    _pagos = context.read<CompraProveedorViewModel>().pagos();
  }

  void _recargar() {
    setState(() => _pagos = context.read<CompraProveedorViewModel>().pagos());
  }

  Future<void> _agregar() async {
    final guardado = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const _PagoFormScreen()),
    );
    if (mounted && guardado == true) _recargar();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Pagos a proveedores')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              FilledButton(
                  onPressed: _agregar, child: const Text('REGISTRAR PAGO')),
              const SizedBox(height: 14),
              Expanded(
                child: ListaOperaciones(
                  datos: _pagos,
                  vacio: 'Todavía no hay pagos.',
                  recargar: _recargar,
                  elemento: (pago) => Card(
                    child: ListTile(
                      title: Text(
                          '${pago.proveedor} · ${Formato.centavos(pago.monto)}'),
                      subtitle: Text(
                        '${Formato.fecha(pago.fecha)} · ${pago.metodo.name}\n'
                        '${pago.compraId == null ? 'Pago a cuenta' : 'Compra #${pago.compraId}'}',
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PagoFormScreen extends StatefulWidget {
  const _PagoFormScreen();

  @override
  State<_PagoFormScreen> createState() => _PagoFormScreenState();
}

class _PagoFormScreenState extends State<_PagoFormScreen> {
  final _monto = TextEditingController();
  DateTime _fecha = DateTime.now();
  int? _proveedor;
  int? _compra;
  Future<List<Compra>>? _compras;
  MetodoPago _metodo = MetodoPago.efectivo;

  @override
  void dispose() {
    _monto.dispose();
    super.dispose();
  }

  void _seleccionarProveedor(int? id) {
    setState(() {
      _proveedor = id;
      _compra = null;
      _compras = id == null
          ? null
          : context.read<CompraProveedorViewModel>().compras(proveedorId: id);
    });
  }

  @override
  Widget build(BuildContext context) {
    final proveedores = context.watch<ProveedorViewModel>();
    return FormularioOperacion(
      titulo: 'Nuevo pago',
      guardar: () => context.read<CompraProveedorViewModel>().registrarPago(
            proveedorId: _proveedor!,
            compraId: _compra,
            fecha: _fecha,
            monto: Formato.leerCentavos(_monto.text)!,
            metodo: _metodo,
          ),
      campos: [
        DropdownButtonFormField<int>(
          initialValue: _proveedor,
          isExpanded: true,
          decoration: const InputDecoration(labelText: 'Proveedor'),
          items: [
            for (final proveedor in proveedores.proveedores)
              DropdownMenuItem(
                  value: proveedor.id!,
                  child:
                      Text(proveedor.nombre, overflow: TextOverflow.ellipsis)),
          ],
          onChanged: _seleccionarProveedor,
          validator: (valor) =>
              valor == null ? 'Seleccione un proveedor' : null,
        ),
        if (_proveedor != null)
          FutureBuilder(
            future: _compras,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return const LinearProgressIndicator();
              }
              if (snapshot.hasError) {
                return TextButton(
                  onPressed: () => _seleccionarProveedor(_proveedor),
                  child: const Text('REINTENTAR CARGA DE COMPRAS'),
                );
              }
              return DropdownButtonFormField<int>(
                key: ValueKey(_proveedor),
                initialValue: _compra ?? 0,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Aplicar pago a'),
                items: [
                  const DropdownMenuItem(
                      value: 0, child: Text('Pago a cuenta')),
                  for (final compra in snapshot.requireData)
                    DropdownMenuItem(
                      value: compra.id,
                      child: Text(
                          'Compra #${compra.id} · ${Formato.centavos(compra.total)}',
                          overflow: TextOverflow.ellipsis),
                    ),
                ],
                onChanged: (valor) =>
                    setState(() => _compra = valor == 0 ? null : valor),
              );
            },
          ),
        FechaBoton(
          etiqueta: 'Fecha de pago',
          fecha: _fecha,
          ultima: DateTime.now(),
          onChanged: (valor) => setState(() => _fecha = valor),
        ),
        TextFormField(
          controller: _monto,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(labelText: 'Monto'),
          validator: (valor) => Formato.leerCentavos(valor ?? '') == null
              ? 'Ingrese un monto mayor que cero'
              : null,
        ),
        DropdownButtonFormField<MetodoPago>(
          initialValue: _metodo,
          isExpanded: true,
          decoration: const InputDecoration(labelText: 'Método de pago'),
          items: [
            for (final metodo in MetodoPago.values)
              DropdownMenuItem(value: metodo, child: Text(metodo.name)),
          ],
          onChanged: (valor) => setState(() => _metodo = valor!),
        ),
      ],
    );
  }
}
