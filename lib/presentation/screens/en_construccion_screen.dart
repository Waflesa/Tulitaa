import 'package:flutter/material.dart';

/// Pantalla provisional para los módulos que todavía se están programando.
/// Cada integrante la reemplaza en InicioScreen cuando termina su pantalla.
class EnConstruccionScreen extends StatelessWidget {
  final String titulo;

  const EnConstruccionScreen({super.key, required this.titulo});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(titulo)),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Icon(Icons.construction, size: 96),
              const SizedBox(height: 20),
              const Text(
                'Esta parte todavía no está lista.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 24, height: 1.4),
              ),
              const SizedBox(height: 32),
              FilledButton.icon(
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.arrow_back, size: 30),
                label: const Text('REGRESAR'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
