import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/morador.dart';

/// Banco local (SQLite) — é a fonte da verdade no aparelho. Funciona sem internet.
class LocalDb {
  Database? _db;

  Future<Database> get db async {
    if (_db != null) return _db!;
    final dir = await getDatabasesPath();
    _db = await openDatabase(
      p.join(dir, 'talao.db'),
      version: 1,
      onCreate: (d, v) async {
        await d.execute('''
          CREATE TABLE moradores(
            id TEXT PRIMARY KEY,
            nome TEXT NOT NULL,
            cpf TEXT,
            venc INTEGER NOT NULL DEFAULT 10,
            valor REAL NOT NULL DEFAULT 0,
            endereco TEXT,
            cidade TEXT,
            updated_at TEXT NOT NULL,
            deleted INTEGER NOT NULL DEFAULT 0,
            dirty INTEGER NOT NULL DEFAULT 0
          )''');
      },
    );
    return _db!;
  }

  Future<List<Morador>> todos({bool incluirExcluidos = false}) async {
    final d = await db;
    final rows = await d.query(
      'moradores',
      where: incluirExcluidos ? null : 'deleted = 0',
      orderBy: 'nome COLLATE NOCASE',
    );
    return rows.map(Morador.fromDb).toList();
  }

  Future<List<Morador>> pendentes() async {
    final d = await db;
    final rows = await d.query('moradores', where: 'dirty = 1');
    return rows.map(Morador.fromDb).toList();
  }

  Future<Morador?> porId(String id) async {
    final d = await db;
    final rows = await d.query('moradores', where: 'id = ?', whereArgs: [id], limit: 1);
    return rows.isEmpty ? null : Morador.fromDb(rows.first);
  }

  Future<void> gravar(Morador m) async {
    final d = await db;
    await d.insert('moradores', m.toDb(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  /// Marca como sincronizado apenas se ninguém editou o registro durante o envio.
  Future<void> marcarLimpo(String id, DateTime updatedAt) async {
    final d = await db;
    await d.update(
      'moradores',
      {'dirty': 0},
      where: 'id = ? AND updated_at = ?',
      whereArgs: [id, updatedAt.toUtc().toIso8601String()],
    );
  }

  Future<int> contarPendentes() async {
    final d = await db;
    final r = await d.rawQuery('SELECT COUNT(*) AS n FROM moradores WHERE dirty = 1');
    return (r.first['n'] as int?) ?? 0;
  }

  Future<void> apagarTudo() async {
    final d = await db;
    await d.delete('moradores');
  }
}
