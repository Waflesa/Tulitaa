import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_constants.dart';
import '../../core/utils/formato.dart';
import '../../domain/entities/compra.dart';
import '../../domain/entities/producto.dart';
import '../viewmodels/inicio_viewmodel.dart';
import '../viewmodels/compra_proveedor_viewmodel.dart';
import '../widgets/texto_ayuda.dart';
import 'compras_screen.dart';
import 'inventario_screen.dart';
import 'nueva_venta_screen.dart';
import 'proveedores_pagos_screen.dart';
import 'reportes_screen.dart';

/// Pantalla de inicio (RNF-03): botones grandes hacia cada módulo, sin menús
/// anidados, y avisos de productos por acabarse (RF-03).
class InicioScreen extends StatefulWidget {
  const InicioScreen({super.key});

  @override
  State<InicioScreen> createState() => _InicioScreenState();
}

class _InicioScreenState extends State<InicioScreen> {
  /// Cuántos productos se nombran en el aviso; el resto se ve en Inventario.
  static const _maxAlertasVisibles = 4;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => context.read<InicioViewModel>().cargar(),
    );
  }

  /// Abre un módulo y, al regresar, vuelve a revisar las existencias.
  Future<void> _abrir(Widget pantalla) async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => pantalla),
    );
    if (mounted) await context.read<InicioViewModel>().cargar();
  }

  /// Copia de seguridad manual (CU-13). Muestra dónde quedó el archivo
  /// para copiarlo a una computadora por cable.
  Future<void> _respaldar() async {
    final ruta = await context.read<InicioViewModel>().crearRespaldo();
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          ruta != null ? 'Copia guardada' : 'No se pudo guardar la copia',
          style: const TextStyle(fontSize: 24),
        ),
        content: TextoAyuda(
          ruta != null
              ? 'Conecte el teléfono a una computadora y copie este '
                  'archivo:\n\n$ruta'
              : 'Intente de nuevo. Si el problema sigue, avise al equipo.',
          style: const TextStyle(fontSize: 20),
        ),
        actions: [
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(130, 56)),
            onPressed: () => Navigator.pop(ctx),
            child: const Text('ENTENDIDO', style: TextStyle(fontSize: 20)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<InicioViewModel>();
    final compras = context.watch<CompraProveedorViewModel>().historialCompras;
    final hoy = DateTime.now();
    final limite = DateTime(hoy.year, hoy.month, hoy.day + 2);

    return Scaffold(
      appBar: AppBar(title: const Text(AppConstants.appName)),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: vm.cargar,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _avisos(vm),
              FutureBuilder(
                future: compras,
                builder: (context, snapshot) {
                  final pendientes = (snapshot.data ?? const <Compra>[])
                      .where(
                        (c) =>
                            c.fechaRecepcion == null &&
                            (c.fechaEntrega?.isBefore(limite) ?? false),
                      )
                      .toList();
                  if (pendientes.isEmpty) return const SizedBox.shrink();
                  return Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: _Aviso(
                      color: Colors.orange.shade900,
                      icono: Icons.local_shipping_outlined,
                      titulo: 'Entregas pendientes',
                      lineas: [
                        for (final c in pendientes)
                          '${c.proveedorNombre} · ${Formato.fecha(c.fechaEntrega!)}',
                      ],
                      onTap: () => _abrir(const ComprasScreen()),
                    ),
                  );
                },
              ),
              const SizedBox(height: 8),
              _BotonModulo(
                icono: Icons.inventory_2,
                texto: 'INVENTARIO Y PRECIOS',
                onPressed: () => _abrir(const InventarioScreen()),
              ),
              _BotonModulo(
                icono: Icons.point_of_sale,
                texto: 'NUEVA VENTA',
                onPressed: () => _abrir(const NuevaVentaScreen()),
              ),
              _BotonModulo(
                icono: Icons.local_shipping,
                texto: 'COMPRAS',
                onPressed: () => _abrir(const ComprasScreen()),
              ),
              _BotonModulo(
                icono: Icons.people,
                texto: 'PROVEEDORES Y PAGOS',
                onPressed: () => _abrir(const ProveedoresPagosScreen()),
              ),
              _BotonModulo(
                icono: Icons.bar_chart,
                texto: 'REPORTES',
                onPressed: () => _abrir(const ReportesScreen()),
              ),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(64),
                  textStyle: const TextStyle(
                      fontSize: 22, fontWeight: FontWeight.w700),
                ),
                onPressed: vm.respaldando ? null : _respaldar,
                icon: const Icon(Icons.save_alt, size: 32),
                label: Text(vm.respaldando
                    ? 'GUARDANDO COPIA...'
                    : 'COPIA DE SEGURIDAD'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _avisos(InicioViewModel vm) {
    if (vm.cargando && vm.alertas.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(16),
        child: Center(child: CircularProgressIndicator(strokeWidth: 6)),
      );
    }
    if (vm.error != null) {
      return _Aviso(
        color: Colors.grey.shade700,
        icono: Icons.error_outline,
        titulo: vm.error!,
      );
    }
    if (!vm.hayProductos) {
      return _Aviso(
        color: Colors.grey.shade700,
        icono: Icons.inventory_2_outlined,
        titulo: 'Todavía no hay productos en el inventario',
        onTap: () => _abrir(const InventarioScreen()),
      );
    }
    if (vm.alertas.isEmpty) {
      return _Aviso(
        color: Colors.green.shade800,
        icono: Icons.check_circle,
        titulo: 'Hay existencias de todos los productos',
      );
    }

    final visibles = vm.alertas.take(_maxAlertasVisibles).toList();
    final restantes = vm.alertas.length - visibles.length;
    return _Aviso(
      color: vm.agotados > 0 ? Colors.red.shade700 : Colors.orange.shade900,
      icono: Icons.warning_amber_rounded,
      titulo: vm.alertas.length == 1
          ? '1 producto por acabarse'
          : '${vm.alertas.length} productos por acabarse',
      lineas: [
        for (final p in visibles) _textoAlerta(p),
        if (restantes > 0) 'y $restantes más (vea Inventario)',
      ],
      onTap: () => _abrir(const InventarioScreen()),
    );
  }

  String _textoAlerta(Producto p) =>
      p.agotado ? '${p.nombre}: AGOTADO' : '${p.nombre}: quedan ${p.stock}';
}

/// Recuadro de color con un título y, opcionalmente, una lista corta.
class _Aviso extends StatelessWidget {
  final Color color;
  final IconData icono;
  final String titulo;
  final List<String> lineas;
  final VoidCallback? onTap;

  const _Aviso({
    required this.color,
    required this.icono,
    required this.titulo,
    this.lineas = const [],
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    const blanco = TextStyle(color: Colors.white, fontSize: 20);
    return Card(
      color: color,
      margin: const EdgeInsets.only(bottom: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(icono, color: Colors.white, size: 34),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      titulo,
                      style: blanco.copyWith(
                          fontSize: 22, fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
              for (final linea in lineas) ...[
                const SizedBox(height: 6),
                Text('•  $linea', style: blanco),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Botón ancho de al menos 64 dp (RNF-01) que lleva a un módulo.
class _BotonModulo extends StatelessWidget {
  final IconData icono;
  final String texto;
  final VoidCallback onPressed;

  const _BotonModulo({
    required this.icono,
    required this.texto,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: FilledButton.icon(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(76),
          alignment: Alignment.centerLeft,
          padding: const EdgeInsets.symmetric(horizontal: 24),
        ),
        onPressed: onPressed,
        icon: Icon(icono, size: 36),
        label: Text(texto),
      ),
    );
  }
}
