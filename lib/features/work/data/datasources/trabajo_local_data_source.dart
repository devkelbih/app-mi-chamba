import 'package:mi_semana/core/database/database_helper.dart';
import 'package:mi_semana/core/utils/date_day_mapper.dart';
import 'package:mi_semana/features/work/data/models/negocio_model.dart';
import 'package:mi_semana/features/work/data/models/semana_pagada_model.dart';
import 'package:sqflite/sqflite.dart';

import '../models/trabajo_catalog_model.dart';
import '../models/trabajo_dia_model.dart';
import '../models/trabajo_dia_detalle_model.dart';

class TrabajoLocalDataSource {
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;

  // ============================================================
  // CATÁLOGO DE NEGOCIOS
  // ============================================================

  Future<List<NegocioModel>> getNegocios() async {
    final db = await _dbHelper.database;
    final maps = await db.query('negocios', orderBy: 'nombre');
    return maps.map((m) => NegocioModel.fromMap(m)).toList();
  }

  Future<bool> existeNombreNegocio(String nombre, [int? id]) async {
    final db = await _dbHelper.database;

    final result = await db.query(
      'negocios',
      where: id == null ? 'nombre = ?' : 'nombre = ? AND id != ?',
      whereArgs: id == null ? [nombre] : [nombre, id],
    );

    return result.isNotEmpty;
  }

  Future<int> insertarNegocio(NegocioModel negocio) async {
    if (await existeNombreNegocio(negocio.nombre)) {
      throw Exception('El nombre del negocio ya ha sido registrado.');
    }

    final db = await _dbHelper.database;
    return db.insert('negocios', negocio.toMap());
  }

  Future<int> actualizarNegocio(NegocioModel negocio) async {
    if (await existeNombreNegocio(negocio.nombre, negocio.id)) {
      throw Exception('El nombre del negocio no está disponible.');
    }

    final db = await _dbHelper.database;
    return db.update(
      'negocios',
      negocio.toMap(),
      where: 'id = ?',
      whereArgs: [negocio.id],
    );
  }

  Future<int> eliminarNegocio(int id) async {
    final db = await _dbHelper.database;
    return db.delete('negocios', where: 'id = ?', whereArgs: [id]);
  }

  // ============================================================
  // CATÁLOGO DE TRABAJOS
  // ============================================================

  Future<List<TrabajoCatalogoModel>> getTrabajos() async {
    final db = await _dbHelper.database;
    final maps = await db.rawQuery('''
      SELECT t.*, n.nombre AS negocio_nombre, n.color AS negocio_color, n.icono AS negocio_icono
      FROM trabajos t
      LEFT JOIN negocios n ON n.id = t.negocio_id
      ORDER BY t.nombre
    ''');
    return maps.map((m) => TrabajoCatalogoModel.fromMap(m)).toList();
  }

  Future<bool> existeNombre(String nombre, [int? id]) async {
    final db = await _dbHelper.database;

    final result = await db.query(
      'trabajos',
      where: id == null ? 'nombre = ?' : 'nombre = ? AND id != ?',
      whereArgs: id == null ? [nombre] : [nombre, id],
    );

    return result.isNotEmpty;
  }

  Future<int> insertarTrabajo(TrabajoCatalogoModel trabajo) async {
    if (await existeNombre(trabajo.nombre)) {
      throw Exception('El nombre del trabajo ya ha sido registrado.');
    }

    final db = await _dbHelper.database;
    return db.insert('trabajos', trabajo.toMap());
  }

  Future<int> actualizarTrabajo(TrabajoCatalogoModel trabajo) async {
    if (await existeNombre(trabajo.nombre, trabajo.id)) {
      throw Exception('El nombre del trabajo no está disponible.');
    }

    final db = await _dbHelper.database;
    return db.update(
      'trabajos',
      trabajo.toMap(),
      where: 'id = ?',
      whereArgs: [trabajo.id],
    );
  }

  Future<int> eliminarTrabajo(int id) async {
    final db = await _dbHelper.database;
    return db.delete('trabajos', where: 'id = ?', whereArgs: [id]);
  }

  // ============================================================
  // TRABAJOS POR DÍA
  // ============================================================

  Future<int> insertarTrabajoDia(TrabajoDiaModel dia) async {
    final db = await _dbHelper.database;

    final diaPagado = dia.detalles.isNotEmpty
        ? dia.detalles.every((d) => d.estaPagado)
        : dia.estaPagado;

    final diaNormalizado = TrabajoDiaModel(
      fecha: DateDayMapper.toLocalDay(dia.fecha),
      estaPagado: diaPagado,
      comentario: dia.comentario,
      detalles: dia.detalles,
    );

    return db.transaction<int>((txn) async {
      final diaId = await txn.insert('trabajos_dia', diaNormalizado.toMap());

      for (final detalle in dia.detalles) {
        await txn.insert(
          'trabajos_dia_detalle',
          TrabajoDiaDetalleModel(
            trabajoDiaId: diaId,
            trabajoId: detalle.trabajoId,
            cantidad: detalle.cantidad,
            pago: detalle.pago,
            estaPagado: detalle.estaPagado,
            comentario: detalle.comentario,
          ).toMap(),
        );
      }

      return diaId;
    });
  }

  Future<void> actualizarTrabajoDia(TrabajoDiaModel dia) async {
    final db = await _dbHelper.database;

    final diaPagado = dia.detalles.isNotEmpty
        ? dia.detalles.every((d) => d.estaPagado)
        : dia.estaPagado;

    final diaNormalizado = TrabajoDiaModel(
      id: dia.id,
      fecha: DateDayMapper.toLocalDay(dia.fecha),
      estaPagado: diaPagado,
      comentario: dia.comentario,
      detalles: dia.detalles,
    );

    await db.transaction((txn) async {
      await txn.update(
        'trabajos_dia',
        diaNormalizado.toMap(),
        where: 'id = ?',
        whereArgs: [dia.id],
      );

      await txn.delete(
        'trabajos_dia_detalle',
        where: 'trabajo_dia_id = ?',
        whereArgs: [dia.id],
      );

      for (final detalle in dia.detalles) {
        await txn.insert(
          'trabajos_dia_detalle',
          TrabajoDiaDetalleModel(
            trabajoDiaId: dia.id!,
            trabajoId: detalle.trabajoId,
            cantidad: detalle.cantidad,
            pago: detalle.pago,
            estaPagado: detalle.estaPagado,
            comentario: detalle.comentario,
          ).toMap(),
        );
      }
    });
  }

  Future<void> eliminarTrabajoDia(int id) async {
    final db = await _dbHelper.database;

    await db.transaction((txn) async {
      await txn.delete(
        'trabajos_dia_detalle',
        where: 'trabajo_dia_id = ?',
        whereArgs: [id],
      );
      await txn.delete('trabajos_dia', where: 'id = ?', whereArgs: [id]);
    });
  }

  Future<TrabajoDiaModel?> getTrabajoDiaPorFecha(DateTime fecha) async {
    final db = await _dbHelper.database;

    final fechaMs = DateDayMapper.toLocalDayMillis(fecha);

    final maps = await db.query(
      'trabajos_dia',
      where: 'fecha = ?',
      whereArgs: [fechaMs],
      limit: 1,
    );

    if (maps.isEmpty) return null;

    final entry = maps.first;

    final detalleMaps = await db.query(
      'trabajos_dia_detalle',
      where: 'trabajo_dia_id = ?',
      whereArgs: [entry['id']],
    );

    return TrabajoDiaModel.fromMap(
      entry,
      detalles: detalleMaps.map(TrabajoDiaDetalleModel.fromMap).toList(),
    );
  }

  // ============================================================
  // CALENDARIO MENSUAL
  // ============================================================

  Future<List<Map<String, dynamic>>> getEstadosDiasCalendarioPorMes(
    DateTime mes,
  ) async {
    final db = await _dbHelper.database;

    final inicio = DateDayMapper.toLocalDayMillis(
      DateTime(mes.year, mes.month, 1),
    );
    final fin = DateDayMapper.toLocalDayMillis(
      DateTime(mes.year, mes.month + 1, 0),
    );

    return db.rawQuery(
      '''
      SELECT
        fecha,
        1 AS tiene_registro,
        MIN(esta_pagado) AS esta_pagado
      FROM trabajos_dia
      WHERE fecha BETWEEN ? AND ?
      GROUP BY fecha
      ORDER BY fecha ASC
      ''',
      [inicio, fin],
    );
  }

  // ============================================================
  // RANGOS Y ACTUALIZACIONES DE PAGO
  // ============================================================

  Future<List<TrabajoDiaModel>> getTrabajosEntreFechas(
    DateTime inicio,
    DateTime fin,
  ) async {
    final db = await _dbHelper.database;

    final inicioMs = DateDayMapper.toLocalDayMillis(inicio);
    final finMs = DateDayMapper.toLocalDayMillis(fin);

    final diasMaps = await db.query(
      'trabajos_dia',
      where: 'fecha BETWEEN ? AND ?',
      whereArgs: [inicioMs, finMs],
      orderBy: 'fecha ASC',
    );

    if (diasMaps.isEmpty) return [];

    final ids = diasMaps.map((e) => e['id'] as int).toList();

    final detallesMaps = await db.query(
      'trabajos_dia_detalle',
      where: 'trabajo_dia_id IN (${List.filled(ids.length, '?').join(',')})',
      whereArgs: ids,
    );

    final detallesPorDia = <int, List<TrabajoDiaDetalleModel>>{};

    for (final map in detallesMaps) {
      final d = TrabajoDiaDetalleModel.fromMap(map);
      detallesPorDia.putIfAbsent(d.trabajoDiaId, () => []).add(d);
    }

    return diasMaps.map((map) {
      final id = map['id'] as int;
      return TrabajoDiaModel.fromMap(map, detalles: detallesPorDia[id] ?? []);
    }).toList();
  }

  Future<void> actualizarEstadoPagoPorRango(
    DateTime inicio,
    DateTime fin,
    bool estaPagado,
  ) async {
    final db = await _dbHelper.database;

    final inicioMs = DateDayMapper.toLocalDayMillis(inicio);
    final finMs = DateDayMapper.toLocalDayMillis(fin);

    await db.transaction((txn) async {
      await txn.update(
        'trabajos_dia',
        {'esta_pagado': estaPagado ? 1 : 0},
        where: 'fecha BETWEEN ? AND ?',
        whereArgs: [inicioMs, finMs],
      );

      await txn.rawUpdate('''
        UPDATE trabajos_dia_detalle
        SET esta_pagado = ?
        WHERE trabajo_dia_id IN (
          SELECT id FROM trabajos_dia WHERE fecha BETWEEN ? AND ?
        )
      ''', [estaPagado ? 1 : 0, inicioMs, finMs]);
    });
  }

  Future<void> actualizarEstadoPagoPorRangoYNegocio({
    required DateTime inicio,
    required DateTime fin,
    required int? negocioId,
    required bool estaPagado,
  }) async {
    final db = await _dbHelper.database;

    final inicioMs = DateDayMapper.toLocalDayMillis(inicio);
    final finMs = DateDayMapper.toLocalDayMillis(fin);

    await db.transaction((txn) async {
      if (negocioId != null) {
        await txn.rawUpdate('''
          UPDATE trabajos_dia_detalle
          SET esta_pagado = ?
          WHERE trabajo_dia_id IN (
            SELECT id FROM trabajos_dia WHERE fecha BETWEEN ? AND ?
          )
          AND trabajo_id IN (
            SELECT id FROM trabajos WHERE negocio_id = ?
          )
        ''', [estaPagado ? 1 : 0, inicioMs, finMs, negocioId]);
      } else {
        await txn.rawUpdate('''
          UPDATE trabajos_dia_detalle
          SET esta_pagado = ?
          WHERE trabajo_dia_id IN (
            SELECT id FROM trabajos_dia WHERE fecha BETWEEN ? AND ?
          )
          AND trabajo_id IN (
            SELECT id FROM trabajos WHERE negocio_id IS NULL
          )
        ''', [estaPagado ? 1 : 0, inicioMs, finMs]);
      }

      // Sincronizar el estado esta_pagado de cada día padre en el rango
      await txn.rawUpdate('''
        UPDATE trabajos_dia
        SET esta_pagado = (
          CASE 
            WHEN (
              SELECT COUNT(*) FROM trabajos_dia_detalle 
              WHERE trabajo_dia_id = trabajos_dia.id AND esta_pagado = 0
            ) = 0 THEN 1 
            ELSE 0 
          END
        )
        WHERE fecha BETWEEN ? AND ?
      ''', [inicioMs, finMs]);
    });
  }

  Future<void> actualizarEstadoPagoDetalle(
    int detalleId,
    bool estaPagado,
  ) async {
    final db = await _dbHelper.database;

    await db.transaction((txn) async {
      await txn.update(
        'trabajos_dia_detalle',
        {'esta_pagado': estaPagado ? 1 : 0},
        where: 'id = ?',
        whereArgs: [detalleId],
      );

      final detalleMaps = await txn.query(
        'trabajos_dia_detalle',
        columns: ['trabajo_dia_id'],
        where: 'id = ?',
        whereArgs: [detalleId],
        limit: 1,
      );

      if (detalleMaps.isNotEmpty) {
        final diaId = detalleMaps.first['trabajo_dia_id'] as int;

        final pendientes = await txn.query(
          'trabajos_dia_detalle',
          columns: ['id'],
          where: 'trabajo_dia_id = ? AND esta_pagado = 0',
          whereArgs: [diaId],
          limit: 1,
        );

        final diaCompleto = pendientes.isEmpty;

        await txn.update(
          'trabajos_dia',
          {'esta_pagado': diaCompleto ? 1 : 0},
          where: 'id = ?',
          whereArgs: [diaId],
        );
      }
    });
  }

  // ============================================================
  // SEMANA PAGADA
  // ============================================================
  Future<void> insertarSemanaPagada(SemanaPagadaModel semana) async {
    final db = await _dbHelper.database;

    final inicioMs = DateDayMapper.toLocalDayMillis(semana.inicioSemana);
    final finMs = DateDayMapper.toLocalDayMillis(semana.finSemana);
    final fechaPagoMs = DateDayMapper.toLocalDayMillis(semana.fechaPago);

    await db.insert('semanas_pagadas', {
      'inicio_semana': inicioMs,
      'fin_semana': finMs,
      'fecha_pago': fechaPagoMs,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> eliminarSemanaPagada(DateTime inicioSemana) async {
    final db = await _dbHelper.database;

    final inicioMs = DateDayMapper.toLocalDayMillis(inicioSemana);

    await db.delete(
      'semanas_pagadas',
      where: 'inicio_semana = ?',
      whereArgs: [inicioMs],
    );
  }

  Future<bool> existeSemanaPagada(DateTime inicioSemana) async {
    final db = await _dbHelper.database;

    final inicioMs = DateDayMapper.toLocalDayMillis(inicioSemana);

    final result = await db.query(
      'semanas_pagadas',
      columns: ['inicio_semana'],
      where: 'inicio_semana = ?',
      whereArgs: [inicioMs],
      limit: 1,
    );

    return result.isNotEmpty;
  }
}
