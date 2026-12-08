import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';

import 'core/constants/app_constants.dart';
import 'core/theme/app_theme.dart';
import 'data/database/database_helper.dart';
import 'data/repositories/operaciones_repository_impl.dart';
import 'data/repositories/producto_repository_impl.dart';
import 'data/repositories/proveedor_repository_impl.dart';
import 'data/repositories/respaldo_repository_impl.dart';
import 'data/repositories/ventas_reportes_repository_impl.dart';
import 'domain/services/pricing_service.dart';
import 'domain/repositories/compra_proveedor_repository.dart';
import 'domain/repositories/producto_repository.dart';
import 'domain/repositories/reporte_repository.dart';
import 'domain/repositories/venta_repository.dart';
import 'presentation/screens/inicio_screen.dart';
import 'presentation/viewmodels/compra_proveedor_viewmodel.dart';
import 'presentation/viewmodels/inicio_viewmodel.dart';
import 'presentation/viewmodels/inventario_viewmodel.dart';
import 'presentation/viewmodels/proveedor_viewmodel.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  // Necesario para ejecutar la app en web (Edge/Chrome) con SQLite.
  if (kIsWeb) {
    databaseFactory = databaseFactoryFfiWeb;
  }

  // Inyección de dependencias manual (suficiente para un MVP).
  final repositorio = ProductoRepositoryImpl(DatabaseHelper.instance);
  const pricing = PricingService();
  final ventas = VentasReportesRepositoryImpl(DatabaseHelper.instance, pricing);

  runApp(
    MultiProvider(
      providers: [
        Provider<CompraProveedorRepository>(
          create: (_) => OperacionesRepositoryImpl(DatabaseHelper.instance),
        ),
        Provider<ProductoRepository>.value(value: repositorio),
        Provider<VentaRepository>.value(value: ventas),
        Provider<ReporteRepository>.value(value: ventas),
        ChangeNotifierProvider(
          create: (_) => InicioViewModel(
              repositorio, RespaldoRepositoryImpl(DatabaseHelper.instance)),
        ),
        ChangeNotifierProvider(
          create: (_) =>
              InventarioViewModel(repositorio, pricing)..cargarProductos(),
        ),
        ChangeNotifierProvider(
          create: (context) => CompraProveedorViewModel(
            context.read<CompraProveedorRepository>(),
            context.read<InventarioViewModel>(),
          ),
        ),
        ChangeNotifierProvider(
          create: (_) => ProveedorViewModel(
            ProveedorRepositoryImpl(DatabaseHelper.instance),
          )..cargarProveedores(),
        ),
      ],
      child: const PulperiaTulitaApp(),
    ),
  );
}

class PulperiaTulitaApp extends StatelessWidget {
  const PulperiaTulitaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppConstants.appName,
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('es', 'NI')],
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: const InicioScreen(),
    );
  }
}
