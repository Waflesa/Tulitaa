import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/constants/app_constants.dart';
import 'core/theme/app_theme.dart';
import 'data/database/database_helper.dart';
import 'data/repositories/producto_repository_impl.dart';
import 'data/repositories/respaldo_repository_impl.dart';
import 'domain/services/pricing_service.dart';
import 'presentation/screens/inicio_screen.dart';
import 'presentation/viewmodels/inicio_viewmodel.dart';
import 'presentation/viewmodels/inventario_viewmodel.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  // Inyección de dependencias manual. Cada módulo nuevo agrega aquí su
  // repositorio y su ViewModel.
  final productos = ProductoRepositoryImpl(DatabaseHelper.instance);
  final respaldo = RespaldoRepositoryImpl(DatabaseHelper.instance);
  const pricing = PricingService(); // margen por defecto del 20 %

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(
            create: (_) => InicioViewModel(productos, respaldo)),
        ChangeNotifierProvider(
            create: (_) => InventarioViewModel(productos, pricing)),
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
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: const InicioScreen(),
    );
  }
}
