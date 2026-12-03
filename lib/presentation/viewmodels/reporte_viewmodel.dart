import 'package:flutter/foundation.dart';

import '../../domain/entities/resumen_operativo.dart';
import '../../domain/repositories/ventas_reportes_repository.dart';

enum PeriodoReporte { diario, semanal }

class ReporteViewModel extends ChangeNotifier {
  ReporteViewModel(this._repositorio) {
    _consultar();
  }

  final VentasReportesRepository _repositorio;
  DateTime _fecha = DateTime.now();
  PeriodoReporte _periodo = PeriodoReporte.diario;
  late Future<ResumenOperativo> _resumen;

  DateTime get fecha => _fecha;
  PeriodoReporte get periodo => _periodo;
  Future<ResumenOperativo> get resumen => _resumen;

  DateTime get desde {
    final ajuste = _periodo == PeriodoReporte.semanal
        ? _fecha.weekday - DateTime.monday
        : 0;
    return DateTime(_fecha.year, _fecha.month, _fecha.day - ajuste);
  }

  DateTime get hasta {
    final inicio = desde;
    final dias = _periodo == PeriodoReporte.diario ? 0 : 6;
    return DateTime(inicio.year, inicio.month, inicio.day + dias);
  }

  void elegirFecha(DateTime fecha) {
    _fecha = fecha;
    recargar();
  }

  void elegirPeriodo(PeriodoReporte periodo) {
    if (_periodo == periodo) return;
    _periodo = periodo;
    recargar();
  }

  void recargar() {
    _consultar();
    notifyListeners();
  }

  void _consultar() {
    final fin = hasta;
    _resumen = _repositorio.resumen(
      desde,
      DateTime(fin.year, fin.month, fin.day + 1),
    );
  }
}
