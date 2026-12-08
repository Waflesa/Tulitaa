import 'package:flutter/material.dart';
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
            subtitle:
                Text('${linea.cantidad} × ${Formato.centavos(linea.unitario)}'),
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

  @override
  void dispose() {
    _cantidad.dispose();
    _costo.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final producto = _producto;
    final pricing = context.read<InventarioViewModel>().pricing;
    final precio = producto == null
        ? null
        : pricing.precioVenta(producto.costo, producto.margen);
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
                if (!widget.esVenta && nuevo != null) {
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
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Cantidad'),
              errorBuilder: TextoAyuda.validacion,
              validator: (valor) {
                final cantidad = int.tryParse(valor?.trim() ?? '');
                if (cantidad == null || cantidad < 1 || cantidad > 1000000) {
                  return 'Ingrese de 1 a 1 000 000';
                }
                if (widget.esVenta &&
                    producto != null &&
                    cantidad > producto.stock) {
                  return 'Disponibles: ${producto.stock}';
                }
                return null;
              },
            ),
            const SizedBox(height: 12),
            if (widget.esVenta && precio != null)
              Text('Precio: ${Formato.moneda(precio)}'),
            if (!widget.esVenta)
              TextFormField(
                controller: _costo,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'Costo unitario'),
                errorBuilder: TextoAyuda.validacion,
                validator: (texto) => Formato.leerCentavos(texto ?? '') == null
                    ? 'Ingrese un costo válido'
                    : null,
              ),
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
            Navigator.of(context).pop(LineaOperacion(
              productoId: producto!.id!,
              nombre: producto.nombre,
              cantidad: int.parse(_cantidad.text.trim()),
              unitario: widget.esVenta
                  ? (precio! * 100).round()
                  : Formato.leerCentavos(_costo.text)!,
            ));
          },
          child: const Text('AGREGAR'),
        ),
      ],
    );
  }
}
