import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/utils/formato.dart';
import '../../domain/entities/operacion.dart';
import '../viewmodels/compra_proveedor_viewmodel.dart';
import '../viewmodels/proveedor_viewmodel.dart';
import '../widgets/formulario_operacion.dart';
import '../widgets/lista_operaciones.dart';
import '../widgets/partidas_operacion.dart';
import '../widgets/texto_ayuda.dart';

class ComprasScreen extends StatefulWidget {
  const ComprasScreen({super.key});

  @override
  State<ComprasScreen> createState() => _ComprasScreenState();
}

class _ComprasScreenState extends State<ComprasScreen> {
  int? _recibiendo;

  void _agregar() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const _CompraFormScreen()),
    );
  }

  Future<void> _recibir(Compra compra) async {
    if (_recibiendo != null) return;
    setState(() => _recibiendo = compra.id);
    try {
      await context.read<CompraProveedorViewModel>().recibirCompra(compra.id!);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: TextoAyuda(error is OperacionInvalida
              ? error.mensaje
              : 'No se pudo registrar la recepción.'),
        ));
      }
    } finally {
      if (mounted) setState(() => _recibiendo = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<CompraProveedorViewModel>();
    return Scaffold(
      appBar: AppBar(title: const Text('Compras')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              FilledButton(
                  onPressed: _agregar, child: const Text('NUEVA COMPRA')),
              const SizedBox(height: 14),
              Expanded(
                child: ListaOperaciones(
                  datos: vm.historialCompras,
                  vacio: 'Todavía no hay compras.',
                  recargar: vm.recargarCompras,
                  elemento: (compra) {
                    final recepcion = compra.fechaRecepcion;
                    final entrega = compra.fechaEntrega;
                    return Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text('#${compra.id} · ${compra.proveedorNombre}',
                                style: Theme.of(context).textTheme.titleMedium),
                            Text(
                                '${Formato.fecha(compra.fecha)} · ${Formato.moneda(compra.total)}'),
                            for (final linea in compra.detalles)
                              Text(
                                  '${Formato.cantidad(linea.cantidad)} × '
                                  '${linea.productoNombre} · '
                                  '${Formato.moneda(linea.costoUnitario)} c/u'),
                            if (recepcion != null)
                              Text('Recibida el ${Formato.fecha(recepcion)}')
                            else ...[
                              Text(entrega == null
                                  ? 'Pendiente de recibir'
                                  : 'Entrega prevista: ${Formato.fecha(entrega)}'),
                              const SizedBox(height: 12),
                              FilledButton.tonal(
                                onPressed: _recibiendo == null
                                    ? () => _recibir(compra)
                                    : null,
                                child: const Text('MARCAR RECIBIDA'),
                              ),
                            ],
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CompraFormScreen extends StatefulWidget {
  const _CompraFormScreen();

  @override
  State<_CompraFormScreen> createState() => _CompraFormScreenState();
}

class _CompraFormScreenState extends State<_CompraFormScreen> {
  final _lineas = <LineaOperacion>[];
  int? _proveedor;
  DateTime _fecha = DateTime.now();
  DateTime? _entrega;
  bool _recibida = true;

  @override
  Widget build(BuildContext context) {
    final proveedores = context.watch<ProveedorViewModel>();
    return FormularioOperacion(
      titulo: 'Nueva compra',
      guardar: () {
        return context.read<CompraProveedorViewModel>().registrarCompra(
              proveedorId: _proveedor!,
              fecha: _fecha,
              fechaEntrega: _entrega,
              recibida: _recibida,
              lineas: List.of(_lineas),
            );
      },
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
          onChanged: (valor) => setState(() => _proveedor = valor),
          errorBuilder: TextoAyuda.validacion,
          validator: (valor) =>
              valor == null ? 'Seleccione un proveedor' : null,
        ),
        if (!proveedores.cargando && proveedores.proveedores.isEmpty)
          const TextoAyuda('Registre un proveedor antes de guardar la compra.'),
        FechaBoton(
          etiqueta: 'Fecha de compra',
          fecha: _fecha,
          ultima: DateTime.now(),
          onChanged: (valor) => setState(() {
            _fecha = valor;
            if (_entrega?.isBefore(valor) ?? false) _entrega = null;
          }),
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Mercancía recibida'),
          value: _recibida,
          onChanged: (valor) => setState(() => _recibida = valor),
        ),
        FechaBoton(
          etiqueta: 'Entrega prevista',
          fecha: _entrega,
          primera: _fecha,
          onChanged: (valor) => setState(() => _entrega = valor),
        ),
        if (_entrega != null)
          TextButton(
            onPressed: () => setState(() => _entrega = null),
            child: const Text('QUITAR FECHA DE ENTREGA'),
          ),
        PartidasOperacion(
          lineas: _lineas,
          esVenta: false,
          onAgregar: (linea) => setState(() => _lineas.add(linea)),
          onQuitar: (linea) => setState(() => _lineas.remove(linea)),
        ),
      ],
    );
  }
}
