import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';

import 'core/constants/app_constants.dart';
import 'core/theme/app_theme.dart';
import 'data/database/database_helper.dart';
import 'data/repositories/operaciones_repository_impl.dart';
import 'data/repositories/producto_repository_impl.dart';
import 'data/repositories/proveedor_repository_impl.dart';
import 'data/repositories/ventas_reportes_repository_impl.dart';
import 'domain/services/pricing_service.dart';
import 'domain/repositories/operaciones_repository.dart';
import 'domain/repositories/ventas_reportes_repository.dart';
import 'presentation/screens/inicio_screen.dart';
import 'presentation/viewmodels/compra_proveedor_viewmodel.dart';
import 'presentation/viewmodels/inventario_viewmodel.dart';
import 'presentation/viewmodels/proveedor_viewmodel.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  // Inyección de dependencias manual (suficiente para un MVP).
  final repositorio = ProductoRepositoryImpl(DatabaseHelper.instance);
  const pricing = PricingService(); // margen del 20 %

  runApp(
    MultiProvider(
      providers: [
        Provider<OperacionesRepository>(
          create: (_) => OperacionesRepositoryImpl(DatabaseHelper.instance),
        ),
        Provider<VentasReportesRepository>(
          create: (_) =>
              VentasReportesRepositoryImpl(DatabaseHelper.instance, pricing),
        ),
        ChangeNotifierProvider(
          create: (_) =>
              InventarioViewModel(repositorio, pricing)..cargarProductos(),
        ),
        ChangeNotifierProvider(
          create: (context) => CompraProveedorViewModel(
            context.read<OperacionesRepository>(),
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
