import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../domain/entities/proveedor.dart';
import '../viewmodels/proveedor_viewmodel.dart';
import '../widgets/texto_ayuda.dart';

class ProveedorFormScreen extends StatefulWidget {
  const ProveedorFormScreen({super.key});

  @override
  State<ProveedorFormScreen> createState() => _ProveedorFormScreenState();
}

class _ProveedorFormScreenState extends State<ProveedorFormScreen> {
  final _formulario = GlobalKey<FormState>();
  final _nombre = TextEditingController();
  final _telefono = TextEditingController();
  final _contacto = TextEditingController();
  bool _guardando = false;
  String? _error;

  @override
  void dispose() {
    _nombre.dispose();
    _telefono.dispose();
    _contacto.dispose();
    super.dispose();
  }

  String? _validarLongitud(String? valor, int limite) {
    if ((valor?.trim().runes.length ?? 0) > limite) {
      return 'Escriba hasta $limite caracteres';
    }
    return null;
  }

  String? _textoOpcional(TextEditingController controlador) {
    final texto = controlador.text.trim();
    return texto.isEmpty ? null : texto;
  }

  Future<void> _guardar() async {
    if (_guardando || !_formulario.currentState!.validate()) return;

    FocusScope.of(context).unfocus();
    final viewModel = context.read<ProveedorViewModel>();
    setState(() {
      _guardando = true;
      _error = null;
    });
    final guardado = await viewModel.guardarProveedor(
      Proveedor(
        nombre: _nombre.text.trim(),
        telefono: _textoOpcional(_telefono),
        contacto: _textoOpcional(_contacto),
      ),
    );

    if (!mounted) return;
    if (guardado) {
      Navigator.of(context).pop(true);
      return;
    }
    setState(() {
      _guardando = false;
      _error = 'No se pudo guardar el proveedor. Intente de nuevo.';
    });
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_guardando,
      child: Scaffold(
        appBar: AppBar(title: const Text('Nuevo proveedor')),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Form(
              key: _formulario,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextFormField(
                    controller: _nombre,
                    enabled: !_guardando,
                    textCapitalization: TextCapitalization.words,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(labelText: 'Nombre'),
                    errorBuilder: TextoAyuda.validacion,
                    validator: (valor) {
                      if (valor == null || valor.trim().isEmpty) {
                        return 'Escriba el nombre del proveedor';
                      }
                      return _validarLongitud(valor, Proveedor.maxNombre);
                    },
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _telefono,
                    enabled: !_guardando,
                    keyboardType: TextInputType.phone,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      labelText: 'Teléfono (opcional)',
                    ),
                    errorBuilder: TextoAyuda.validacion,
                    validator: (valor) =>
                        _validarLongitud(valor, Proveedor.maxTelefono),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _contacto,
                    enabled: !_guardando,
                    textCapitalization: TextCapitalization.words,
                    textInputAction: TextInputAction.done,
                    decoration: const InputDecoration(
                      labelText: 'Persona de contacto (opcional)',
                    ),
                    errorBuilder: TextoAyuda.validacion,
                    validator: (valor) =>
                        _validarLongitud(valor, Proveedor.maxContacto),
                  ),
                  const SizedBox(height: 24),
                  if (_error != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Semantics(
                          liveRegion: true, child: TextoAyuda(_error!)),
                    ),
                  FilledButton.icon(
                    onPressed: _guardando ? null : _guardar,
                    icon: const Icon(Icons.save_outlined),
                    label: Text(_guardando ? 'GUARDANDO...' : 'GUARDAR'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
