import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'discovery.dart';

class AppDatabase {
  AppDatabase._();
  static final AppDatabase instance = AppDatabase._();
  Database? _db;

  Future<Database> get database async {
    if (_db != null) return _db!;
    final root = await getDatabasesPath();
    _db = await openDatabase(
      p.join(root, 'gta_vi_explorer.db'),
      version: 3,
      onCreate: (db, version) async {
        await db.execute('''CREATE TABLE discoveries (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          title TEXT NOT NULL,
          description TEXT NOT NULL,
          category TEXT NOT NULL,
          status TEXT NOT NULL CHECK(status IN ('confirmado','investigacao','teoria')),
          region TEXT NOT NULL DEFAULT '',
          latitude REAL,
          longitude REAL,
          image_url TEXT,
          instructions TEXT,
          source TEXT,
          updated_at TEXT,
          favorite INTEGER NOT NULL DEFAULT 0,
          visited INTEGER NOT NULL DEFAULT 0,
          progress_state TEXT NOT NULL DEFAULT 'pendente' CHECK(progress_state IN ('pendente','encontrado','concluido'))
        )''');
        await db.execute('CREATE INDEX idx_discoveries_category ON discoveries(category)');
        await db.execute('CREATE INDEX idx_discoveries_status ON discoveries(status)');
        await _createHistory(db);
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) await _createHistory(db);
        if (oldVersion < 3) {
          await db.execute("ALTER TABLE discoveries ADD COLUMN progress_state TEXT NOT NULL DEFAULT 'pendente'");
          await db.execute("UPDATE discoveries SET progress_state = 'concluido' WHERE visited = 1");
        }
      },
    );
    return _db!;
  }

  Future<void> bootstrapCatalog() async {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getInt('seed_catalog_version') == 3) return;
    final raw = await rootBundle.loadString('assets/data/discoveries.json');
    final decoded = jsonDecode(raw) as List<dynamic>;
    final entries = decoded.map((e) => Discovery.fromMap(Map<String, Object?>.from(e as Map))).toList();
    await upsertCatalog(entries, note: 'Catálogo inicial instalado');
    await prefs.setInt('seed_catalog_version', 3);
  }

  Future<void> upsertCatalog(List<Discovery> entries, {required String note}) async {
    final db = await database;
    await db.transaction((txn) async {
      var added = 0;
      var updated = 0;
      for (final item in entries) {
        final existing = await txn.query('discoveries', columns: ['id'], where: 'title = ? AND category = ?', whereArgs: [item.title, item.category], limit: 1);
        final values = item.toMap()..remove('id')..remove('favorite')..remove('visited')..remove('progress_state');
        if (existing.isEmpty) {
          await txn.insert('discoveries', values);
          added++;
        } else {
          values.removeWhere((key, value) => value == null);
          await txn.update('discoveries', values, where: 'id = ?', whereArgs: [existing.first['id']]);
          updated++;
        }
      }
      await txn.insert('catalog_history', {
        'created_at': DateTime.now().toIso8601String(),
        'note': '$note — $added novos, $updated atualizados',
        'items_count': entries.length,
      });
    });
  }

  Future<List<Map<String, Object?>>> history() async {
    final db = await database;
    return db.query('catalog_history', orderBy: 'id DESC', limit: 30);
  }

  Future<List<Discovery>> all({
    String query = '',
    String category = 'Todas',
    String status = 'Todos',
    String progressState = 'Todos',
    bool favoritesOnly = false,
  }) async {
    final db = await database;
    final clauses = <String>[];
    final args = <Object?>[];
    if (query.trim().isNotEmpty) {
      clauses.add('(title LIKE ? OR description LIKE ? OR region LIKE ? OR instructions LIKE ?)');
      final q = '%${query.trim()}%';
      args.addAll([q, q, q, q]);
    }
    if (category != 'Todas') {
      clauses.add('category = ?');
      args.add(category);
    }
    if (status != 'Todos') {
      clauses.add('status = ?');
      args.add(status);
    }
    if (progressState != 'Todos') {
      clauses.add('progress_state = ?');
      args.add(progressState);
    }
    if (favoritesOnly) clauses.add('favorite = 1');
    final rows = await db.query(
      'discoveries',
      where: clauses.isEmpty ? null : clauses.join(' AND '),
      whereArgs: args,
      orderBy: 'title COLLATE NOCASE',
    );
    return rows.map(Discovery.fromMap).toList();
  }

  Future<int> insert(Discovery item) async => (await database).insert('discoveries', item.toMap()..remove('id'));

  Future<void> update(Discovery item) async {
    if (item.id == null) return;
    final values = item.toMap()..remove('id');
    await (await database).update('discoveries', values, where: 'id = ?', whereArgs: [item.id]);
  }

  Future<void> delete(int id) async {
    await (await database).delete('discoveries', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> setFavorite(int id, bool value) async => (await database).update('discoveries', {'favorite': value ? 1 : 0}, where: 'id = ?', whereArgs: [id]);
  Future<void> setVisited(int id, bool value) async => setProgressState(id, value ? 'concluido' : 'pendente');

  Future<void> setProgressState(int id, String state) async {
    if (!{'pendente', 'encontrado', 'concluido'}.contains(state)) throw ArgumentError('Estado de progresso inválido');
    await (await database).update('discoveries', {'progress_state': state, 'visited': state == 'concluido' ? 1 : 0}, where: 'id = ?', whereArgs: [id]);
  }

  Future<void> resetProgress() async {
    await (await database).update('discoveries', {'progress_state': 'pendente', 'visited': 0});
  }

  Future<Map<String, int>> stats() async {
    final db = await database;
    final rows = await db.rawQuery('SELECT COUNT(*) total, SUM(visited) visited, SUM(favorite) favorites FROM discoveries');
    final r = rows.first;
    final states = await db.rawQuery("SELECT progress_state, COUNT(*) amount FROM discoveries GROUP BY progress_state");
    final counts = {for (final row in states) row['progress_state'] as String: row['amount'] as int};
    return {'total': (r['total'] as int?) ?? 0, 'visited': counts['concluido'] ?? 0, 'found': counts['encontrado'] ?? 0, 'pending': counts['pendente'] ?? 0, 'favorites': (r['favorites'] as int?) ?? 0};
  }

  Future<Map<String, Map<String, int>>> categoryStats() async {
    final rows = await (await database).rawQuery('SELECT category, progress_state, COUNT(*) amount FROM discoveries GROUP BY category, progress_state ORDER BY category');
    final result = <String, Map<String, int>>{};
    for (final row in rows) {
      final category = row['category'] as String;
      result.putIfAbsent(category, () => {'pendente': 0, 'encontrado': 0, 'concluido': 0});
      result[category]![row['progress_state'] as String] = row['amount'] as int;
    }
    return result;
  }

  static Future<void> _createHistory(DatabaseExecutor db) async {
    await db.execute('''CREATE TABLE IF NOT EXISTS catalog_history (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      created_at TEXT NOT NULL,
      note TEXT NOT NULL,
      items_count INTEGER NOT NULL DEFAULT 0
    )''');
  }
}
