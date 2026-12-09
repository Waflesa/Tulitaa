import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/utils/formato.dart';
import '../viewmodels/inventario_viewmodel.dart';
import '../widgets/texto_ayuda.dart';
import '../../domain/entities/producto.dart';

/// Formulario para registrar un producto nuevo o editar uno existente.
/// Muestra en vivo el precio de venta mientras se escribe el costo.
class ProductoFormScreen extends StatefulWidget {
  final Producto? producto; // null = producto nuevo

  const ProductoFormScreen({super.key, this.producto});

  @override
  State<ProductoFormScreen> createState() => _ProductoFormScreenState();
}

class _ProductoFormScreenState extends State<ProductoFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nombreCtrl = TextEditingController();
  final _costoCtrl = TextEditingController();
  final _stockCtrl = TextEditingController();
  int? _categoriaId;
  bool _guardando = false;

  /// Si está activo, el costo escrito es el total del lote y se divide entre
  /// la cantidad para obtener el costo por unidad o libra.
  bool _porLote = false;

  bool get _editando => widget.producto != null;

  double? get _costoIngresado => _leerCosto(_costoCtrl.text);
  double? get _stockLeido =>
      Formato.leerCantidad(_stockCtrl.text, permitirCero: true);

  /// Costo por unidad que se guardará en la base de datos.
  double? get _costoUnitario {
    final costo = _costoIngresado;
    if (costo == null) return null;
    if (!_porLote) return costo;
    final stock = _stockLeido;
    if (stock == null || stock <= 0) return null;
    return Formato.redondear(costo / stock);
  }

  /// Al cambiar de modo se convierte el valor escrito para no perderlo.
  void _cambiarModoLote(bool valor) {
    final costo = _costoIngresado;
    final stock = _stockLeido;
    setState(() {
      if (costo != null && stock != null && stock > 0) {
        final convertido = valor ? costo * stock : costo / stock;
        _costoCtrl.text = convertido.toStringAsFixed(2);
      } else {
        // Sin cantidad no se puede convertir: se pide escribir el valor.
        _costoCtrl.clear();
      }
      _porLote = valor;
    });
  }

  @override
  void initState() {
    super.initState();
    final p = widget.producto;
    if (p != null) {
      _nombreCtrl.text = p.nombre;
      _costoCtrl.text = p.costo.toString();
      _stockCtrl.text = Formato.cantidad(p.stock);
      _categoriaId = p.categoriaId;
    }
  }

  @override
  void dispose() {
    _nombreCtrl.dispose();
    _costoCtrl.dispose();
    _stockCtrl.dispose();
    super.dispose();
  }

  /// Acepta "12,50" o "12.50".
  double? _leerCosto(String texto) =>
      double.tryParse(texto.trim().replaceAll(',', '.'));

  Future<void> _guardar() async {
    if (!_formKey.currentState!.validate()) return;

    final vm = context.read<InventarioViewModel>();
    setState(() => _guardando = true);

    final costoIngresado = _leerCosto(_costoCtrl.text)!;
    final stock = Formato.leerCantidad(_stockCtrl.text, permitirCero: true)!;
    final costo =
        _porLote ? Formato.redondear(costoIngresado / stock) : costoIngresado;
    final ok = _editando
        ? await vm.actualizarProducto(
            widget.producto!,
            nombre: _nombreCtrl.text,
            costo: costo,
            categoriaId: _categoriaId!,
            stock: stock,
          )
        : await vm.agregarProducto(
            nombre: _nombreCtrl.text,
            costo: costo,
            categoriaId: _categoriaId!,
            stock: stock,
          );

    if (!mounted) return;
    setState(() => _guardando = false);

    if (ok) {
      Navigator.of(context).pop(true);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: TextoAyuda(vm.error ?? 'Ocurrió un error.',
              style: const TextStyle(fontSize: 20)),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<InventarioViewModel>();
    final pricing = vm.pricing;
    final margen = widget.producto?.margen ?? pricing.margen;
    final tema = Theme.of(context);

    return Scaffold(
      appBar:
          AppBar(title: Text(_editando ? 'Editar producto' : 'Nuevo producto')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  controller: _nombreCtrl,
                  style: const TextStyle(fontSize: 24),
                  textCapitalization: TextCapitalization.sentences,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Nombre del producto',
                    hint: TextoAyuda.pista('Ej: Arroz 1 libra'),
                  ),
                  errorBuilder: TextoAyuda.validacion,
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Escriba el nombre del producto'
                      : null,
                ),
                const SizedBox(height: 20),
                TextFormField(
                  controller: _costoCtrl,
                  style: const TextStyle(fontSize: 24),
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                  ],
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(
                    labelText: _porLote
                        ? 'Costo total del lote (C\$)'
                        : 'Costo de compra por unidad/libra (C\$)',
                    hint:
                        TextoAyuda.pista(_porLote ? 'Ej: 200.00' : 'Ej: 8.33'),
                  ),
                  errorBuilder: TextoAyuda.validacion,
                  validator: (v) {
                    final costo = _leerCosto(v ?? '');
                    if (costo == null) return 'Escriba el costo con números';
                    if (costo <= 0) return 'El costo debe ser mayor que cero';
                    if (_porLote) {
                      final stock = _stockLeido;
                      if (stock == null || stock <= 0) {
                        return 'Escriba primero la cantidad del lote';
                      }
                      if (Formato.redondear(costo / stock) <= 0) {
                        return 'El total es demasiado bajo para esa cantidad';
                      }
                    }
                    return null;
                  },
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('El costo es el total del lote'),
                  subtitle: const Text(
                      'Ejemplo: 24 unidades por C\$200. Se guarda C\$8.33 por unidad.'),
                  value: _porLote,
                  onChanged: _cambiarModoLote,
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<int>(
                  initialValue: _categoriaId,
                  isExpanded: true,
                  style:
                      tema.textTheme.bodyLarge?.copyWith(color: Colors.black87),
                  decoration: const InputDecoration(labelText: 'Categoría'),
                  items: vm.categorias
                      .map((c) =>
                          DropdownMenuItem(value: c.id, child: Text(c.nombre)))
                      .toList(),
                  onChanged: (v) => setState(() => _categoriaId = v),
                  errorBuilder: TextoAyuda.validacion,
                  validator: (v) => v == null ? 'Escoja una categoría' : null,
                ),
                const SizedBox(height: 20),
                TextFormField(
                  controller: _stockCtrl,
                  style: const TextStyle(fontSize: 24),
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                  ],
                  textInputAction: TextInputAction.done,
                  decoration: InputDecoration(
                    labelText: _porLote
                        ? 'Cantidad del lote (unidades o libras)'
                        : 'Cantidad en stock (unidades o libras)',
                    hint: const TextoAyuda.pista('Ej: 24, 100 o 1,5'),
                  ),
                  errorBuilder: TextoAyuda.validacion,
                  validator: (v) {
                    final n = Formato.leerCantidad(v ?? '',
                        permitirCero: true);
                    if (n == null) return 'Escriba la cantidad con números';
                    if (n < 0) return 'La cantidad no puede ser negativa';
                    if (_porLote && n <= 0) {
                      return 'Para un lote, la cantidad debe ser mayor que cero';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 24),

                // Vista previa en vivo del precio de venta.
                AnimatedBuilder(
                  animation: Listenable.merge([_costoCtrl, _stockCtrl]),
                  builder: (_, __) {
                    final unitario = _costoUnitario;
                    final texto = (unitario != null && unitario > 0)
                        ? Formato.moneda(pricing.precioVenta(unitario, margen))
                        : '—';
                    return Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: tema.colorScheme.primaryContainer,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Column(
                        children: [
                          if (_porLote) ...[
                            Text(
                              unitario != null && unitario > 0
                                  ? 'Costo por unidad/libra: ${Formato.moneda(unitario)}'
                                  : 'Escriba el total y la cantidad del lote.',
                              style: tema.textTheme.bodyLarge,
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 10),
                          ],
                          Text(
                            'Precio de venta (+${Formato.porcentaje(margen)})',
                            style: tema.textTheme.bodyLarge,
                          ),
                          const SizedBox(height: 6),
                          Text(texto, style: tema.textTheme.titleLarge),
                        ],
                      ),
                    );
                  },
                ),
                const SizedBox(height: 28),

                FilledButton.icon(
                  onPressed: _guardando ? null : _guardar,
                  icon: const Icon(Icons.save, size: 30),
                  label: Text(_guardando ? 'GUARDANDO...' : 'GUARDAR'),
                ),
                const SizedBox(height: 14),
                OutlinedButton(
                  onPressed:
                      _guardando ? null : () => Navigator.of(context).pop(),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(60),
                    textStyle: const TextStyle(fontSize: 22),
                  ),
                  child: const Text('CANCELAR'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
