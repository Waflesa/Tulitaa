import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:pulperia_tulita/core/theme/app_theme.dart';
import 'package:pulperia_tulita/domain/entities/proveedor.dart';
import 'package:pulperia_tulita/domain/repositories/proveedor_repository.dart';
import 'package:pulperia_tulita/presentation/screens/proveedores_pagos_screen.dart';
import 'package:pulperia_tulita/presentation/viewmodels/proveedor_viewmodel.dart';

void main() {
  testWidgets('rechaza un nombre en blanco y guarda solo con el nombre',
      (tester) async {
    final repositorio = _RepositorioEnMemoria();
    await _abrirFormulario(tester, repositorio);

    await tester.enterText(find.byType(TextFormField).first, '   ');
    await tester.tap(find.text('GUARDAR'));
    await tester.pumpAndSettle();

    expect(
        find.textContaining('Escriba el nombre del proveedor'), findsOneWidget);
    expect(find.byIcon(Icons.error_outline), findsOneWidget);
    expect(repositorio.guardados, isEmpty);

    await tester.enterText(
      find.byType(TextFormField).first,
      '  Distribuidora Luna  ',
    );
    await tester.tap(find.text('GUARDAR'));
    await tester.pumpAndSettle();

    final proveedor = repositorio.guardados.single;
    expect(proveedor.nombre, 'Distribuidora Luna');
    expect(proveedor.telefono, isNull);
    expect(proveedor.contacto, isNull);
    expect(find.text('Distribuidora Luna'), findsOneWidget);
  });

  testWidgets('conserva los datos del formulario si falla el guardado',
      (tester) async {
    final repositorio = _RepositorioEnMemoria()..fallarGuardado = true;
    await _abrirFormulario(tester, repositorio);

    final campos = find.byType(TextFormField);
    await tester.enterText(campos.at(0), 'Distribuidora Luna');
    await tester.enterText(campos.at(1), '+505 5555 1234');
    await tester.enterText(campos.at(2), 'Julia');
    await tester.tap(find.text('GUARDAR'));
    await tester.pumpAndSettle();

    expect(
        find.textContaining(
            'No se pudo guardar el proveedor. Intente de nuevo.'),
        findsOneWidget);
    expect(find.text('Distribuidora Luna'), findsOneWidget);
    expect(repositorio.guardados, isEmpty);

    repositorio.fallarGuardado = false;
    await tester.tap(find.text('GUARDAR'));
    await tester.pumpAndSettle();

    expect(repositorio.guardados.single.telefono, '+505 5555 1234');
    expect(repositorio.guardados.single.contacto, 'Julia');
    expect(find.text('Contacto: Julia'), findsOneWidget);
  });
}

Future<void> _abrirFormulario(
  WidgetTester tester,
  ProveedorRepository repositorio,
) async {
  await tester.pumpWidget(
    ChangeNotifierProvider(
      create: (_) => ProveedorViewModel(repositorio)..cargarProveedores(),
      child: MaterialApp(
        theme: AppTheme.light,
        home: const ProveedoresPagosScreen(),
      ),
    ),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.text('AGREGAR PROVEEDOR'));
  await tester.pumpAndSettle();
}

class _RepositorioEnMemoria implements ProveedorRepository {
  final guardados = <Proveedor>[];
  bool fallarGuardado = false;

  @override
  Future<List<Proveedor>> obtenerTodos() async => List.unmodifiable(guardados);

  @override
  Future<Proveedor> insertar(Proveedor proveedor) async {
    if (fallarGuardado) throw StateError('Fallo simulado');
    guardados.add(proveedor);
    return proveedor;
  }
}
