import 'package:sqflite/sqflite.dart';

import '../../core/constants/app_constants.dart';
import '../../core/utils/formato.dart';
import '../../domain/entities/movimiento_inventario.dart';
import '../../domain/entities/operacion.dart';
import '../../domain/entities/proveedor.dart';
import '../../domain/repositories/compra_proveedor_repository.dart';
import '../database/database_helper.dart';
import '../database/movimientos_dao.dart';
import '../models/compra_model.dart';
import '../models/pago_proveedor_model.dart';
import '../models/proveedor_model.dart';
import 'proveedor_repository_impl.dart';

class OperacionesRepositoryImpl implements CompraProveedorRepository {
  OperacionesRepositoryImpl(this._database);

  final DatabaseHelper _database;
  final _movimientos = const MovimientosDao();
  late final _proveedores = ProveedorRepositoryImpl(_database);

  @override
  Future<List<Proveedor>> obtenerProveedores() => _proveedores.obtenerTodos();

  @override
  Future<int> insertarProveedor(Proveedor proveedor) async =>
      (await _proveedores.insertar(proveedor)).id!;

  @override
  Future<int> actualizarProveedor(Proveedor proveedor) async {
    final db = await _database.database;
    return db.update(
      AppConstants.tablaProveedores,
      ProveedorModel.fromEntity(proveedor).toMap()..remove('id'),
      where: 'id = ?',
      whereArgs: [proveedor.id],
    );
  }

  @override
  Future<int> eliminarProveedor(int id) async {
    final db = await _database.database;
    return db.delete(AppConstants.tablaProveedores,
        where: 'id = ?', whereArgs: [id]);
  }

  @override
  Future<List<Compra>> obtenerCompras({
    DateTime? desde,
    DateTime? hasta,
    int? proveedorId,
  }) async {
    final db = await _database.database;
    final filas = await db.rawQuery('''
      SELECT c.*, p.nombre AS proveedor_nombre, d.id AS detalle_id,
        d.producto_id, d.cantidad, d.costo_unitario, d.subtotal,
        i.nombre AS producto_nombre
      FROM ${AppConstants.tablaCompras} c
      JOIN ${AppConstants.tablaProveedores} p ON p.id = c.proveedor_id
      LEFT JOIN ${AppConstants.tablaDetallesCompra} d ON d.compra_id = c.id
      LEFT JOIN ${AppConstants.tablaProductos} i ON i.id = d.producto_id
      WHERE (? IS NULL OR c.proveedor_id = ?)
        AND (? IS NULL OR c.fecha >= ?) AND (? IS NULL OR c.fecha < ?)
      ORDER BY c.fecha DESC, c.id DESC, d.id
    ''', [proveedorId, proveedorId, ..._rango(desde, hasta)]);
    final compras = <int, Compra>{};
    for (final fila in filas) {
      final id = fila['id'] as int;
      final compra =
          compras.putIfAbsent(id, () => CompraModel.fromMap(fila, []));
      if (fila['detalle_id'] != null) {
        compra.detalles.add(DetalleCompraModel.fromMap({
          ...fila,
          'id': fila['detalle_id'],
          'compra_id': id,
        }));
      }
    }
    return compras.values.toList();
  }

  @override
  Future<int> registrarCompra(Compra compra, {bool recibida = true}) async {
    if (compra.detalles.isEmpty) {
      throw const OperacionInvalida('Agregue al menos un producto.');
    }
    final dia = Formato.fechaSql(compra.fecha);
    final entrega = compra.fechaEntrega;
    if (entrega != null && Formato.fechaSql(entrega).compareTo(dia) < 0) {
      throw const OperacionInvalida(
          'La entrega debe ser a partir de la compra.');
    }
    return _database.transaccion((txn) async {
      final id = await txn.insert(AppConstants.tablaCompras, {
        ...CompraModel.toMap(compra),
        'fecha_recepcion': null,
        // Se usa el subtotal de la línea para conservar el total exacto del
        // lote (por ejemplo, 24 unidades por C$200), aunque el costo unitario
        // se redondee a centavos.
        'total': compra.detalles
            .fold<double>(0, (suma, detalle) => suma + detalle.subtotal),
      });
      for (final detalle in compra.detalles) {
        await txn.insert(AppConstants.tablaDetallesCompra,
            DetalleCompraModel.toMap(detalle, id));
      }
      if (recibida) await _recibir(txn, id, compra.fecha);
      return id;
    });
  }

  @override
  Future<void> recibirCompra(int compraId, DateTime fecha) =>
      _database.transaccion((txn) => _recibir(txn, compraId, fecha));

  Future<void> _recibir(Transaction txn, int compraId, DateTime fecha) async {
    final actualizadas = await txn.update(
      AppConstants.tablaCompras,
      {'fecha_recepcion': fecha.toIso8601String()},
      where: 'id = ? AND fecha_recepcion IS NULL AND substr(fecha, 1, 10) <= ?',
      whereArgs: [compraId, Formato.fechaSql(fecha)],
    );
    if (actualizadas != 1) {
      throw const OperacionInvalida(
          'La compra ya fue recibida o su fecha aún no llega.');
    }
    final lineas = await txn.query(AppConstants.tablaDetallesCompra,
        where: 'compra_id = ?', whereArgs: [compraId]);
    for (final linea in lineas.map(DetalleCompraModel.fromMap)) {
      await _movimientos.registrar(
          txn,
          MovimientoInventario(
            productoId: linea.productoId,
            compraId: compraId,
            tipo: TipoMovimiento.entrada,
            origen: OrigenMovimiento.compra,
            cantidad: linea.cantidad,
            fecha: fecha,
          ));
      await txn.update(
          AppConstants.tablaProductos, {'costo': linea.costoUnitario},
          where: 'id = ?', whereArgs: [linea.productoId]);
    }
  }

  @override
  Future<List<PagoProveedor>> obtenerPagos(
      {DateTime? desde, DateTime? hasta}) async {
    final db = await _database.database;
    final filas = await db.rawQuery('''
      SELECT a.*, p.nombre AS proveedor_nombre
      FROM ${AppConstants.tablaPagos} a
      JOIN ${AppConstants.tablaProveedores} p ON p.id = a.proveedor_id
      WHERE (? IS NULL OR a.fecha >= ?) AND (? IS NULL OR a.fecha < ?)
      ORDER BY a.fecha DESC, a.id DESC
    ''', _rango(desde, hasta));
    return filas.map(PagoProveedorModel.fromMap).toList();
  }

  @override
  Future<int> registrarPago(PagoProveedor pago) async {
    return _database.transaccion((txn) async {
      if (pago.compraId != null) {
        final compras = await txn.query(AppConstants.tablaCompras,
            columns: ['id'],
            where: 'id = ? AND proveedor_id = ?',
            whereArgs: [pago.compraId, pago.proveedorId]);
        if (compras.isEmpty) {
          throw const OperacionInvalida(
              'La compra no pertenece a este proveedor.');
        }
      }
      return txn.insert(
          AppConstants.tablaPagos, PagoProveedorModel.toMap(pago));
    });
  }

  List<String?> _rango(DateTime? desde, DateTime? hasta) {
    final inicio = desde == null ? null : Formato.fechaSql(desde);
    final fin = hasta == null ? null : Formato.fechaSql(hasta);
    return [inicio, inicio, fin, fin];
  }
}
