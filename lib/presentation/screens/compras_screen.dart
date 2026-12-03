import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/utils/formato.dart';
import '../../domain/entities/operacion.dart';
import '../viewmodels/compra_proveedor_viewmodel.dart';
import '../viewmodels/proveedor_viewmodel.dart';
import '../widgets/formulario_operacion.dart';
import '../widgets/lista_operaciones.dart';
import '../widgets/partidas_operacion.dart';

class ComprasScreen extends StatefulWidget {
  const ComprasScreen({super.key});

  @override
  State<ComprasScreen> createState() => _ComprasScreenState();
}

class _ComprasScreenState extends State<ComprasScreen> {
  late Future<List<Compra>> _compras;
  int? _recibiendo;

  @override
  void initState() {
    super.initState();
    _compras = context.read<CompraProveedorViewModel>().compras();
  }

  void _recargar() {
    setState(
        () => _compras = context.read<CompraProveedorViewModel>().compras());
  }

  Future<void> _agregar() async {
    final guardado = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const _CompraFormScreen()),
    );
    if (mounted && guardado == true) _recargar();
  }

  Future<void> _recibir(Compra compra) async {
    if (_recibiendo != null) return;
    setState(() => _recibiendo = compra.id);
    try {
      await context.read<CompraProveedorViewModel>().recibirCompra(compra.id);
      if (mounted) _recargar();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(error is OperacionInvalida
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
                  datos: _compras,
                  vacio: 'Todavía no hay compras.',
                  recargar: _recargar,
                  elemento: (compra) {
                    final recepcion = compra.fechaRecepcion;
                    final entrega = compra.fechaEntrega;
                    return Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text('#${compra.id} · ${compra.proveedor}',
                                style: Theme.of(context).textTheme.titleMedium),
                            Text(
                                '${Formato.fecha(compra.fecha)} · ${Formato.centavos(compra.total)}'),
                            for (final linea in compra.lineas)
                              Text(
                                  '${linea.cantidad} × ${linea.nombre} · ${Formato.centavos(linea.unitario)} c/u'),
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
              fechaEntrega: _recibida ? null : _entrega,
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
          validator: (valor) =>
              valor == null ? 'Seleccione un proveedor' : null,
        ),
        if (!proveedores.cargando && proveedores.proveedores.isEmpty)
          const Text('Registre un proveedor antes de guardar la compra.'),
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
        if (!_recibida)
          FechaBoton(
            etiqueta: 'Fecha de entrega',
            fecha: _entrega,
            primera: _fecha,
            onChanged: (valor) => setState(() => _entrega = valor),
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
