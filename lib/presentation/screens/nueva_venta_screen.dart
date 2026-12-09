import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/utils/formato.dart';
import '../../domain/entities/producto.dart';
import '../../domain/repositories/producto_repository.dart';
import '../../domain/repositories/venta_repository.dart';
import '../viewmodels/inventario_viewmodel.dart';
import '../viewmodels/venta_viewmodel.dart';

/// Pantalla de punto de venta rápido: selecciona productos, calcula total y
/// registra la venta descontando stock. Crea su propio [VentaViewModel], así
/// se puede abrir igual desde Inicio o desde Inventario.
class NuevaVentaScreen extends StatelessWidget {
  const NuevaVentaScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (ctx) => VentaViewModel(
        ctx.read<ProductoRepository>(),
        ctx.read<VentaRepository>(),
        ctx.read<InventarioViewModel>().pricing,
      ),
      child: const _NuevaVentaVista(),
    );
  }
}

class _NuevaVentaVista extends StatefulWidget {
  const _NuevaVentaVista();

  @override
  State<_NuevaVentaVista> createState() => _NuevaVentaVistaState();
}

class _NuevaVentaVistaState extends State<_NuevaVentaVista> {
  final _busquedaCtrl = TextEditingController();
  String _filtro = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => context.read<VentaViewModel>().cargarProductos(),
    );
  }

  @override
  void dispose() {
    _busquedaCtrl.dispose();
    super.dispose();
  }

  String _normalizar(String texto) {
    const con = 'áéíóúüñ';
    const sin = 'aeiouun';
    var r = texto.toLowerCase().trim();
    for (var i = 0; i < con.length; i++) {
      r = r.replaceAll(con[i], sin[i]);
    }
    return r;
  }

  List<Producto> _filtrar(List<Producto> productos) {
    final q = _normalizar(_filtro);
    if (q.isEmpty) return productos;
    return productos
        .where((p) =>
            _normalizar(p.nombre).contains(q) ||
            _normalizar(p.categoria).contains(q))
        .toList();
  }

  Future<void> _confirmarVenta(VentaViewModel vm) async {
    final ok = await vm.confirmarVenta();
    if (!mounted) return;

    if (ok) {
      // El inventario y los avisos de stock bajo deben ver el nuevo stock.
      await context.read<InventarioViewModel>().cargarProductos();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('¡Venta guardada!', style: TextStyle(fontSize: 22)),
          duration: Duration(seconds: 3),
        ),
      );
      Navigator.of(context).pop(true);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            vm.error ?? 'No se pudo registrar la venta.',
            style: const TextStyle(fontSize: 20),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<VentaViewModel>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Nueva venta'),
        actions: [
          if (!vm.carritoVacio)
            TextButton(
              onPressed: vm.guardando ? null : vm.limpiarCarrito,
              child: const Text(
                'LIMPIAR',
                style: TextStyle(color: Colors.white, fontSize: 18),
              ),
            ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            _buscador(),
            Expanded(child: _listaProductos(vm)),
            _resumen(vm),
          ],
        ),
      ),
    );
  }

  Widget _buscador() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: TextField(
        controller: _busquedaCtrl,
        style: const TextStyle(fontSize: 24),
        textInputAction: TextInputAction.search,
        onChanged: (v) => setState(() => _filtro = v),
        decoration: InputDecoration(
          hintText: 'Buscar producto',
          prefixIcon: const Icon(Icons.search, size: 32),
          suffixIcon: _filtro.isEmpty
              ? null
              : IconButton(
                  iconSize: 32,
                  tooltip: 'Borrar búsqueda',
                  icon: const Icon(Icons.close),
                  onPressed: () {
                    _busquedaCtrl.clear();
                    setState(() => _filtro = '');
                  },
                ),
        ),
      ),
    );
  }

  Widget _listaProductos(VentaViewModel vm) {
    if (vm.cargando && vm.productos.isEmpty) {
      return const Center(child: CircularProgressIndicator(strokeWidth: 6));
    }
    if (vm.error != null && vm.productos.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            vm.error!,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 22),
          ),
        ),
      );
    }
    if (vm.productos.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(32),
          child: Text(
            'No hay productos en el inventario.\nAgregue productos antes de vender.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 24, height: 1.4),
          ),
        ),
      );
    }

    final visibles = _filtrar(vm.productos);
    if (visibles.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(32),
          child: Text(
            'No se encontró ningún producto con ese nombre.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 24, height: 1.4),
          ),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      itemCount: visibles.length,
      itemBuilder: (_, i) {
        final p = visibles[i];
        return _TarjetaProductoVenta(
          producto: p,
          precio: vm.precioDe(p),
          cantidad: p.id == null ? 0.0 : vm.cantidadEnCarrito(p.id!),
          onAgregar: () => vm.agregarProducto(p),
          onQuitar: () => vm.quitarProducto(p),
          onCambiarCantidad: (cantidad) =>
              vm.establecerCantidad(p, cantidad),
        );
      },
    );
  }

  Widget _resumen(VentaViewModel vm) {
    final tema = Theme.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Colors.grey.shade300, width: 2)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Cantidad: ${Formato.cantidad(vm.totalArticulos)}',
                  style: tema.textTheme.bodyLarge,
                ),
              ),
              Text(
                'Total: ${Formato.moneda(vm.total)}',
                style: tema.textTheme.titleLarge?.copyWith(
                  color: tema.colorScheme.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: (vm.guardando || vm.carritoVacio)
                ? null
                : () => _confirmarVenta(vm),
            icon: const Icon(Icons.point_of_sale, size: 30),
            label: Text(vm.guardando ? 'GUARDANDO...' : 'COBRAR VENTA'),
          ),
        ],
      ),
    );
  }
}

class _TarjetaProductoVenta extends StatelessWidget {
  final Producto producto;
  final double precio;
  final double cantidad;
  final VoidCallback onAgregar;
  final VoidCallback onQuitar;
  final ValueChanged<double> onCambiarCantidad;

  const _TarjetaProductoVenta({
    required this.producto,
    required this.precio,
    required this.cantidad,
    required this.onAgregar,
    required this.onQuitar,
    required this.onCambiarCantidad,
  });

  /// Abre un cuadro para escribir una cantidad exacta, por ejemplo 1,5 libras.
  Future<void> _editarCantidad(BuildContext context) async {
    final nueva = await showDialog<double>(
      context: context,
      builder: (_) =>
          _DialogoCantidad(producto: producto, cantidadActual: cantidad),
    );
    if (nueva != null) onCambiarCantidad(nueva);
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final agotado = producto.stock <= 0;
    final sinMasStock = cantidad >= producto.stock;

    return Card(
      elevation: 1,
      margin: const EdgeInsets.symmetric(vertical: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(producto.nombre, style: tema.textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(
              '${Formato.moneda(precio)}  ·  '
              'Stock: ${Formato.cantidad(producto.stock)}',
              style: tema.textTheme.bodyLarge?.copyWith(
                color: agotado ? Colors.red.shade700 : Colors.grey.shade800,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                _BotonCantidad(
                  icono: Icons.remove,
                  etiqueta: 'Quitar',
                  onPressed: cantidad > 0 ? onQuitar : null,
                ),
                Semantics(
                  button: true,
                  label: 'Cantidad ${Formato.cantidad(cantidad)}. '
                      'Tocar para escribir otra cantidad.',
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => _editarCantidad(context),
                    child: Container(
                      width: 86,
                      height: 64,
                      alignment: Alignment.center,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            Formato.cantidad(cantidad),
                            style: const TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const Text(
                            'EDITAR',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: Colors.blueGrey,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                _BotonCantidad(
                  icono: Icons.add,
                  etiqueta: 'Agregar',
                  onPressed: (!agotado && !sinMasStock) ? onAgregar : null,
                ),
                const Spacer(),
                Text(
                  Formato.moneda(precio * cantidad),
                  style: tema.textTheme.titleMedium?.copyWith(
                    color: tema.colorScheme.primary,
                  ),
                ),
              ],
            ),
            if (agotado)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Text(
                  'AGOTADO',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.red.shade700,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _BotonCantidad extends StatelessWidget {
  final IconData icono;
  final String etiqueta;
  final VoidCallback? onPressed;

  const _BotonCantidad({
    required this.icono,
    required this.etiqueta,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 64,
      height: 64,
      child: FilledButton(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          padding: EdgeInsets.zero,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        child: Icon(icono, size: 34, semanticLabel: etiqueta),
      ),
    );
  }
}

/// Cuadro para escribir una cantidad exacta, incluidas fracciones de libra.
class _DialogoCantidad extends StatefulWidget {
  final Producto producto;
  final double cantidadActual;

  const _DialogoCantidad({
    required this.producto,
    required this.cantidadActual,
  });

  @override
  State<_DialogoCantidad> createState() => _DialogoCantidadState();
}

class _DialogoCantidadState extends State<_DialogoCantidad> {
  late final _cantidadCtrl = TextEditingController(
      text: Formato.cantidad(widget.cantidadActual));
  String? _error;

  @override
  void dispose() {
    _cantidadCtrl.dispose();
    super.dispose();
  }

  void _aceptar() {
    final cantidad = Formato.leerCantidad(_cantidadCtrl.text);
    if (cantidad == null) {
      setState(() => _error = 'Escriba una cantidad mayor que cero.');
      return;
    }
    if (cantidad > widget.producto.stock) {
      setState(() => _error = 'Solo hay '
          '${Formato.cantidad(widget.producto.stock)} disponibles.');
      return;
    }
    Navigator.of(context).pop(cantidad);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Cantidad de ${widget.producto.nombre}'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _cantidadCtrl,
            autofocus: true,
            keyboardType:
                const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
            ],
            onSubmitted: (_) => _aceptar(),
            style: const TextStyle(fontSize: 26),
            decoration: InputDecoration(
              labelText: 'Cantidad (unidades o libras)',
              hintText: 'Ej: 1,5',
              errorText: _error,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Disponible: ${Formato.cantidad(widget.producto.stock)}',
            style: Theme.of(context).textTheme.bodyLarge,
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('CANCELAR'),
        ),
        FilledButton(
          onPressed: _aceptar,
          child: const Text('PONER'),
        ),
      ],
    );
  }
}
