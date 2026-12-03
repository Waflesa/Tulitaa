import 'package:sqflite/sqflite.dart';

import '../../core/utils/formato.dart';
import '../../domain/entities/operacion.dart';
import '../../domain/repositories/operaciones_repository.dart';
import '../database/database_helper.dart';

class OperacionesRepositoryImpl implements OperacionesRepository {
  OperacionesRepositoryImpl(this._database);

  final DatabaseHelper _database;

  @override
  Future<List<Compra>> obtenerCompras({int? proveedorId}) async {
    final db = await _database.database;
    final filas = await db.rawQuery('''
      SELECT c.*, p.nombre AS proveedor, d.producto_id, d.cantidad,
        d.costo_centavos, i.nombre AS producto
      FROM compras c
      JOIN proveedores p ON p.id = c.proveedor_id
      JOIN detalle_compra d ON d.compra_id = c.id
      JOIN productos i ON i.id = d.producto_id
      WHERE (? IS NULL OR c.proveedor_id = ?)
      ORDER BY c.fecha DESC, c.id DESC, d.producto_id
    ''', [proveedorId, proveedorId]);
    final compras = <int, Compra>{};
    for (final fila in filas) {
      final id = fila['id'] as int;
      final entrega = fila['fecha_entrega'] as String?;
      final recepcion = fila['fecha_recepcion'] as String?;
      final compra = compras.putIfAbsent(
        id,
        () => Compra(
          id: id,
          proveedor: fila['proveedor'] as String,
          fecha: DateTime.parse(fila['fecha'] as String),
          fechaEntrega: entrega == null ? null : DateTime.parse(entrega),
          fechaRecepcion: recepcion == null ? null : DateTime.parse(recepcion),
          lineas: [],
        ),
      );
      compra.lineas.add(LineaOperacion(
        productoId: fila['producto_id'] as int,
        nombre: fila['producto'] as String,
        cantidad: fila['cantidad'] as int,
        unitario: fila['costo_centavos'] as int,
      ));
    }
    return compras.values.toList();
  }

  @override
  Future<void> registrarCompra({
    required int proveedorId,
    required DateTime fecha,
    required DateTime? fechaEntrega,
    required bool recibida,
    required List<LineaOperacion> lineas,
  }) async {
    if (lineas.isEmpty) {
      throw const OperacionInvalida('Agregue al menos un producto.');
    }
    final dia = Formato.fechaSql(fecha);
    final entrega =
        fechaEntrega == null ? null : Formato.fechaSql(fechaEntrega);
    if (entrega != null && entrega.compareTo(dia) < 0) {
      throw const OperacionInvalida(
          'La entrega debe ser a partir de la compra.');
    }
    final db = await _database.database;
    await db.transaction((txn) async {
      final id = await txn.insert('compras', {
        'proveedor_id': proveedorId,
        'fecha': dia,
        'fecha_entrega': entrega,
      });
      for (final linea in lineas) {
        await txn.insert('detalle_compra', {
          'compra_id': id,
          'producto_id': linea.productoId,
          'cantidad': linea.cantidad,
          'costo_centavos': linea.unitario,
        });
      }
      if (recibida) await _recibir(txn, id, dia);
    });
  }

  @override
  Future<void> recibirCompra(int compraId, DateTime fecha) async {
    final db = await _database.database;
    await db
        .transaction((txn) => _recibir(txn, compraId, Formato.fechaSql(fecha)));
  }

  Future<void> _recibir(Transaction txn, int compraId, String dia) async {
    final actualizadas = await txn.update(
      'compras',
      {'fecha_recepcion': dia},
      where: 'id = ? AND fecha_recepcion IS NULL AND fecha <= ?',
      whereArgs: [compraId, dia],
    );
    if (actualizadas != 1) {
      throw const OperacionInvalida(
        'La compra ya fue recibida o su fecha aún no llega.',
      );
    }
    final lineas = await txn.query(
      'detalle_compra',
      where: 'compra_id = ?',
      whereArgs: [compraId],
    );
    for (final linea in lineas) {
      final producto = linea['producto_id'] as int;
      final cantidad = linea['cantidad'] as int;
      await txn.rawUpdate(
        'UPDATE productos SET stock = stock + ?, costo = ? WHERE id = ?',
        [cantidad, (linea['costo_centavos'] as int) / 100, producto],
      );
      await txn.insert('movimientos_inventario', {
        'producto_id': producto,
        'compra_id': compraId,
        'fecha': dia,
        'cantidad': cantidad,
      });
    }
  }

  @override
  Future<List<PagoProveedor>> obtenerPagos() async {
    final db = await _database.database;
    final filas = await db.rawQuery('''
      SELECT a.*, p.nombre AS proveedor
      FROM pagos_proveedor a JOIN proveedores p ON p.id = a.proveedor_id
      ORDER BY a.fecha DESC, a.id DESC
    ''');
    return [
      for (final fila in filas)
        PagoProveedor(
          proveedor: fila['proveedor'] as String,
          compraId: fila['compra_id'] as int?,
          fecha: DateTime.parse(fila['fecha'] as String),
          monto: fila['monto_centavos'] as int,
          metodo: MetodoPago.values.byName(fila['metodo'] as String),
        ),
    ];
  }

  @override
  Future<void> registrarPago({
    required int proveedorId,
    required int? compraId,
    required DateTime fecha,
    required int monto,
    required MetodoPago metodo,
  }) async {
    final db = await _database.database;
    await db.insert('pagos_proveedor', {
      'proveedor_id': proveedorId,
      'compra_id': compraId,
      'fecha': Formato.fechaSql(fecha),
      'monto_centavos': monto,
      'metodo': metodo.name,
    });
  }
}
