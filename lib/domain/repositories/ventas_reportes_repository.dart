import '../entities/operacion.dart';
import '../entities/resumen_operativo.dart';

abstract class VentasReportesRepository {
  Future<void> registrarVenta(List<LineaOperacion> lineas, DateTime fecha);

  Future<ResumenOperativo> resumen(DateTime desde, DateTime hastaExclusivo);
}
