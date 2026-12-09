import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/utils/formato.dart';
import '../../domain/entities/operacion.dart';
import '../../domain/entities/producto.dart';
import '../viewmodels/inventario_viewmodel.dart';
import 'texto_ayuda.dart';

class PartidasOperacion extends StatelessWidget {
  const PartidasOperacion({
    super.key,
    required this.lineas,
    required this.esVenta,
    required this.onAgregar,
    required this.onQuitar,
  });

  final List<LineaOperacion> lineas;
  final bool esVenta;
  final ValueChanged<LineaOperacion> onAgregar;
  final ValueChanged<LineaOperacion> onQuitar;

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<InventarioViewModel>();
    final productos = vm.productos.where((p) {
      return p.id != null &&
          (!esVenta || p.stock > 0) &&
          lineas.every((linea) => linea.productoId != p.id);
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final linea in lineas)
          ListTile(
            title: Text(linea.nombre),
            subtitle: Text(
                '${Formato.cantidad(linea.cantidad)} × ${Formato.centavos(linea.unitario)} = ${Formato.centavos(linea.subtotal)}'),
            trailing: IconButton(
              tooltip: 'Quitar ${linea.nombre}',
              onPressed: () => onQuitar(linea),
              icon: const Icon(Icons.remove_circle_outline),
            ),
          ),
        if (productos.isEmpty && lineas.isEmpty)
          TextoAyuda(esVenta
              ? 'No hay productos disponibles para vender.'
              : 'Agregue productos al inventario antes de registrar la compra.'),
        FilledButton.tonal(
          onPressed: productos.isEmpty
              ? null
              : () async {
                  final linea = await showDialog<LineaOperacion>(
                    context: context,
                    builder: (_) => _DialogoPartida(productos, esVenta),
                  );
                  if (context.mounted && linea != null) onAgregar(linea);
                },
          child: const Text('AGREGAR PRODUCTO'),
        ),
        const SizedBox(height: 12),
        Text(
          'Total: ${Formato.centavos(lineas.fold(0, (total, linea) => total + linea.subtotal))}',
          style: Theme.of(context).textTheme.titleMedium,
        ),
      ],
    );
  }
}

class _DialogoPartida extends StatefulWidget {
  const _DialogoPartida(this.productos, this.esVenta);

  final List<Producto> productos;
  final bool esVenta;

  @override
  State<_DialogoPartida> createState() => _DialogoPartidaState();
}

class _DialogoPartidaState extends State<_DialogoPartida> {
  final _formulario = GlobalKey<FormState>();
  final _cantidad = TextEditingController();
  final _costo = TextEditingController();
  Producto? _producto;
  bool _porLote = false;

  @override
  void dispose() {
    _cantidad.dispose();
    _costo.dispose();
    super.dispose();
  }

  double? get _cantidadLeida => Formato.leerCantidad(_cantidad.text);

  /// Costo por unidad que se guardará, calculado a partir del total del lote.
  int? get _unitarioDelLote {
    final total = Formato.leerCentavos(_costo.text);
    final cantidad = _cantidadLeida;
    if (total == null || cantidad == null || cantidad <= 0) return null;
    return (total / cantidad).round();
  }

  @override
  Widget build(BuildContext context) {
    final producto = _producto;
    final pricing = context.read<InventarioViewModel>().pricing;
    final precio = producto == null
        ? null
        : pricing.precioVenta(producto.costo, producto.margen);
    final unitarioDelLote = _porLote ? _unitarioDelLote : null;

    return AlertDialog(
      title: const Text('Agregar producto'),
      scrollable: true,
      content: Form(
        key: _formulario,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DropdownButtonFormField<Producto>(
              initialValue: producto,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Producto'),
              items: [
                for (final opcion in widget.productos)
                  DropdownMenuItem(
                      value: opcion,
                      child:
                          Text(opcion.nombre, overflow: TextOverflow.ellipsis)),
              ],
              onChanged: (nuevo) => setState(() {
                _producto = nuevo;
                if (!widget.esVenta && nuevo != null && !_porLote) {
                  _costo.text = nuevo.costo.toStringAsFixed(2);
                }
              }),
              errorBuilder: TextoAyuda.validacion,
              validator: (valor) =>
                  valor == null ? 'Seleccione un producto' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _cantidad,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
              ],
              decoration: const InputDecoration(
                labelText: 'Cantidad (unidades o libras)',
                hint: TextoAyuda.pista('Ej: 24, 100 o 1,5'),
              ),
              onChanged: (_) => setState(() {}),
              errorBuilder: TextoAyuda.validacion,
              validator: (valor) {
                final cantidad = Formato.leerCantidad(valor ?? '');
                if (cantidad == null) {
                  return 'Ingrese una cantidad mayor que cero';
                }
                if (widget.esVenta &&
                    producto != null &&
                    cantidad > producto.stock) {
                  return 'Disponibles: ${Formato.cantidad(producto.stock)}';
                }
                return null;
              },
            ),
            const SizedBox(height: 12),
            if (widget.esVenta && precio != null)
              Text('Precio: ${Formato.moneda(precio)}'),
            if (!widget.esVenta) ...[
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Compré un lote (precio total)'),
                subtitle: const Text(
                    'Divida el total entre la cantidad para obtener el costo por unidad o libra.'),
                value: _porLote,
                onChanged: (valor) => setState(() {
                  _porLote = valor;
                  _costo.clear();
                  if (!valor && producto != null) {
                    _costo.text = producto.costo.toStringAsFixed(2);
                  }
                }),
              ),
              TextFormField(
                controller: _costo,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  labelText: _porLote
                      ? 'Precio total del lote (C\$)'
                      : 'Costo por unidad (C\$)',
                  hint: TextoAyuda.pista(_porLote ? 'Ej: 200.00' : 'Ej: 8.33'),
                ),
                onChanged: (_) => setState(() {}),
                errorBuilder: TextoAyuda.validacion,
                validator: (texto) {
                  final centavos = Formato.leerCentavos(texto ?? '');
                  if (centavos == null) return 'Ingrese un costo válido';
                  if (_porLote) {
                    final unitario = _unitarioDelLote;
                    if (unitario == null) {
                      return 'Escriba la cantidad del lote';
                    }
                    if (unitario < 1) {
                      return 'El total es demasiado bajo para esa cantidad';
                    }
                  }
                  return null;
                },
              ),
              if (_porLote) ...[
                const SizedBox(height: 8),
                Text(
                  unitarioDelLote == null || unitarioDelLote < 1
                      ? 'Escriba la cantidad para calcular el costo unitario.'
                      : 'Costo por unidad/libra: ${Formato.centavos(unitarioDelLote)}',
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
              ],
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('CANCELAR'),
        ),
        FilledButton(
          onPressed: () {
            if (!_formulario.currentState!.validate()) return;
            final cantidad = Formato.leerCantidad(_cantidad.text)!;
            if (widget.esVenta) {
              Navigator.of(context).pop(LineaOperacion(
                productoId: producto!.id!,
                nombre: producto.nombre,
                cantidad: cantidad,
                unitario: (precio! * 100).round(),
              ));
              return;
            }
            final centavos = Formato.leerCentavos(_costo.text)!;
            Navigator.of(context).pop(LineaOperacion(
              productoId: producto!.id!,
              nombre: producto.nombre,
              cantidad: cantidad,
              unitario: _porLote ? (centavos / cantidad).round() : centavos,
              totalCentavos: _porLote ? centavos : null,
            ));
          },
          child: const Text('AGREGAR'),
        ),
      ],
    );
  }
}
