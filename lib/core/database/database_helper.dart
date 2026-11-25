import 'dart:async';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._internal();
  factory DatabaseHelper() => instance;
  DatabaseHelper._internal();

  static Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('mi_semana.db');
    return _database!;
  }

  Future<Database> _initDB(String fileName) async {
    final documentsDirectory = await getApplicationDocumentsDirectory();
    final path = join(documentsDirectory.path, fileName);

    return await openDatabase(
      path,
      version: 4,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: (db, version) async {
        await _createTables(db);
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          // Migración v2: Agregar esta_pagado a nivel de labor individual
          await db.execute(
            'ALTER TABLE trabajos_dia_detalle ADD COLUMN esta_pagado INTEGER NOT NULL DEFAULT 0',
          );
          // Sincronizar detalles existentes con el estado de su día padre
          await db.execute('''
            UPDATE trabajos_dia_detalle
            SET esta_pagado = (
              SELECT esta_pagado FROM trabajos_dia
              WHERE trabajos_dia.id = trabajos_dia_detalle.trabajo_dia_id
            )
          ''');
        }
        if (oldVersion < 3) {
          // Migración v3: Catálogo de negocios y negocio_id opcional en trabajos
          await db.execute('''
            CREATE TABLE IF NOT EXISTS negocios (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              nombre TEXT NOT NULL UNIQUE,
              color INTEGER,
              icono INTEGER
            )
          ''');
          await db.execute(
            'ALTER TABLE trabajos ADD COLUMN negocio_id INTEGER REFERENCES negocios(id) ON DELETE SET NULL',
          );
          await db.execute(
            'CREATE INDEX IF NOT EXISTS idx_trabajos_negocio_id ON trabajos(negocio_id)',
          );
        }
        if (oldVersion < 4) {
          // Migración v4: Comentarios opcionales en día y detalle individual
          await db.execute(
            'ALTER TABLE trabajos_dia ADD COLUMN comentario TEXT',
          );
          await db.execute(
            'ALTER TABLE trabajos_dia_detalle ADD COLUMN comentario TEXT',
          );
        }
      },
    );
  }

  // ============================================================
  // CREACIÓN DE TABLAS
  // ============================================================

  Future<void> _createTables(Database db) async {
    // Catálogo de negocios
    await db.execute('''
    CREATE TABLE negocios (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      nombre TEXT NOT NULL UNIQUE,
      color INTEGER,
      icono INTEGER
    )
    ''');

    // Catálogo de trabajos
    await db.execute('''
    CREATE TABLE trabajos (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      nombre TEXT NOT NULL UNIQUE,
      pago_predeterminado REAL NOT NULL,
      color INTEGER,
      icono INTEGER,
      negocio_id INTEGER REFERENCES negocios(id) ON DELETE SET NULL
    )
    ''');

    // Registro diario
    await db.execute('''
    CREATE TABLE trabajos_dia (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      fecha INTEGER NOT NULL UNIQUE,
      esta_pagado INTEGER NOT NULL DEFAULT 0,
      comentario TEXT
    )
    ''');

    // Detalle por día (con estado de pago por labor individual)
    await db.execute('''
    CREATE TABLE trabajos_dia_detalle (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      trabajo_dia_id INTEGER NOT NULL,
      trabajo_id INTEGER NOT NULL,
      cantidad INTEGER NOT NULL DEFAULT 1,
      pago REAL NOT NULL,
      esta_pagado INTEGER NOT NULL DEFAULT 0,
      comentario TEXT,
      FOREIGN KEY (trabajo_dia_id) REFERENCES trabajos_dia(id) ON DELETE CASCADE,
      FOREIGN KEY (trabajo_id) REFERENCES trabajos(id)
    )
    ''');

    // Semanas pagadas (bloqueo por rango)
    await db.execute('''
    CREATE TABLE semanas_pagadas (
      inicio_semana INTEGER PRIMARY KEY,
      fin_semana INTEGER NOT NULL,
      fecha_pago INTEGER NOT NULL
    )
    ''');

    // ============================================================
    // ÍNDICES
    // ============================================================

    await db.execute(
      'CREATE INDEX idx_trabajos_dia_fecha ON trabajos_dia(fecha)',
    );

    await db.execute(
      'CREATE INDEX idx_trabajos_dia_detalle_trabajo_dia_id '
      'ON trabajos_dia_detalle(trabajo_dia_id)',
    );

    await db.execute(
      'CREATE INDEX idx_semanas_pagadas_rango '
      'ON semanas_pagadas(inicio_semana, fin_semana)',
    );

    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_trabajos_negocio_id ON trabajos(negocio_id)',
    );
  }

  Future<void> close() async {
    final db = await database;
    await db.close();
    _database = null;
  }
}
