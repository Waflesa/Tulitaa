import 'package:flutter/material.dart';

import '../../core/utils/formato.dart';
import '../../domain/entities/operacion.dart';
import '../../domain/errors/inventario_exceptions.dart';
import 'texto_ayuda.dart';

class FormularioOperacion extends StatefulWidget {
  const FormularioOperacion({
    super.key,
    required this.titulo,
    required this.guardar,
    required this.campos,
  });

  final String titulo;
  final Future<void> Function() guardar;
  final List<Widget> campos;

  @override
  State<FormularioOperacion> createState() => _FormularioOperacionState();
}

class _FormularioOperacionState extends State<FormularioOperacion> {
  final _formulario = GlobalKey<FormState>();
  bool _guardando = false;
  String? _error;

  Future<void> _guardar() async {
    if (_guardando || !_formulario.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _guardando = true;
      _error = null;
    });
    try {
      await widget.guardar();
      if (mounted) Navigator.of(context).pop();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _guardando = false;
        _error = switch (error) {
          OperacionInvalida() => error.mensaje,
          StockInsuficienteException() => error.toString(),
          _ => 'No se pudo guardar. Revise los datos y vuelva a intentar.',
        };
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_guardando,
      child: Scaffold(
        appBar: AppBar(title: Text(widget.titulo)),
        body: SafeArea(
          child: Form(
            key: _formulario,
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final campo in widget.campos) ...[
                    IgnorePointer(ignoring: _guardando, child: campo),
                    const SizedBox(height: 14),
                  ],
                  if (_error != null)
                    Semantics(liveRegion: true, child: TextoAyuda(_error!)),
                  FilledButton(
                    onPressed: _guardando ? null : _guardar,
                    child: Text(_guardando ? 'GUARDANDO...' : 'GUARDAR'),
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

class FechaBoton extends StatelessWidget {
  const FechaBoton({
    super.key,
    required this.etiqueta,
    required this.fecha,
    required this.onChanged,
    this.primera,
    this.ultima,
  });

  final String etiqueta;
  final DateTime? fecha;
  final ValueChanged<DateTime> onChanged;
  final DateTime? primera;
  final DateTime? ultima;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(64)),
      onPressed: () async {
        final ahora = DateTime.now();
        final inicial = fecha ?? ahora;
        final inicio = primera ?? DateTime(2000);
        final fin = ultima ?? DateTime(ahora.year + 2, 12, 31);
        final nueva = await showDatePicker(
          context: context,
          initialDate: inicial.isBefore(inicio)
              ? inicio
              : inicial.isAfter(fin)
                  ? fin
                  : inicial,
          firstDate: inicio,
          lastDate: fin,
        );
        if (nueva != null && context.mounted) onChanged(nueva);
      },
      child: Text(
          fecha == null ? etiqueta : '$etiqueta: ${Formato.fecha(fecha!)}'),
    );
  }
}
