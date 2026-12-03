import '../entities/resumen_periodo.dart';

/// Contrato del módulo de reportes (RF-09). Solo lectura.
/// Las fechas van de [desde] (incluido) a [hasta] (excluido).
abstract class ReporteRepository {
  Future<ResumenPeriodo> resumen(DateTime desde, DateTime hasta);

  /// Aquí es donde aparece el nombre del proveedor; la pantalla de
  /// inventario no lo muestra para no saturarla.
  Future<List<TotalProveedor>> totalesPorProveedor(
      DateTime desde, DateTime hasta);
}
