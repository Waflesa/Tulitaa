import 'package:flutter/material.dart';

class ListaOperaciones<T> extends StatelessWidget {
  const ListaOperaciones({
    super.key,
    required this.datos,
    required this.vacio,
    required this.recargar,
    required this.elemento,
  });

  final Future<List<T>> datos;
  final String vacio;
  final VoidCallback recargar;
  final Widget Function(T) elemento;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
      future: datos,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(
            child: FilledButton.tonal(
              onPressed: recargar,
              child: const Text('REINTENTAR CARGA'),
            ),
          );
        }
        final items = snapshot.requireData;
        if (items.isEmpty) return Center(child: Text(vacio));
        return ListView.builder(
          itemCount: items.length,
          itemBuilder: (_, index) => elemento(items[index]),
        );
      },
    );
  }
}
