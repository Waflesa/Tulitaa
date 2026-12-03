class ResumenOperativo {
  const ResumenOperativo({
    required this.ingresos,
    required this.costoVendido,
    required this.compras,
    required this.pagos,
  });

  final int ingresos;
  final int costoVendido;
  final int compras;
  final int pagos;

  int get flujoNeto => ingresos - pagos;
  int get ganancia => ingresos - costoVendido;
}
