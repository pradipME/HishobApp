import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

class LedgerStore {
  LedgerStore._();
  static final LedgerStore instance = LedgerStore._();
  Database? _db;

  Future<Database> get db async {
    if (_db != null) return _db!;
    final path = kIsWeb
        ? 'hishob.db'
        : p.join(await getDatabasesPath(), 'hishob.db');
    _db = await openDatabase(
      path,
      version: 6,
      onCreate: (db, version) async {
        await db.execute('''CREATE TABLE subjects (
        id TEXT PRIMARY KEY, name TEXT NOT NULL, wage_mode TEXT NOT NULL DEFAULT 'daily',
        daily_rate REAL NOT NULL DEFAULT 0, kg_rate REAL NOT NULL DEFAULT 0,
        crate_rate REAL NOT NULL DEFAULT 0, created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL, deleted INTEGER NOT NULL DEFAULT 0)''');
        await db.execute('''CREATE TABLE workers (
        id TEXT PRIMARY KEY, name TEXT NOT NULL, phone TEXT NOT NULL DEFAULT '',
        wage_mode TEXT NOT NULL DEFAULT 'daily', daily_rate REAL NOT NULL DEFAULT 0,
        subject_id TEXT NOT NULL,
        last_kg_rate REAL NOT NULL DEFAULT 0, created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL, deleted INTEGER NOT NULL DEFAULT 0)''');
        await db.execute('''CREATE TABLE entries (
        id TEXT PRIMARY KEY, worker_id TEXT NOT NULL, kind TEXT NOT NULL,
        date TEXT NOT NULL, title TEXT NOT NULL DEFAULT '', quantity REAL NOT NULL DEFAULT 0,
        unit_rate REAL NOT NULL DEFAULT 0, amount REAL NOT NULL DEFAULT 0,
        bag_weights TEXT NOT NULL DEFAULT '[]',
        note TEXT NOT NULL DEFAULT '', created_at TEXT NOT NULL, updated_at TEXT NOT NULL,
        deleted INTEGER NOT NULL DEFAULT 0)''');
        await db.execute(
          'CREATE INDEX entries_worker_date ON entries(worker_id, date)',
        );
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          final now = DateTime.now().toUtc().toIso8601String();
          await db.execute('''CREATE TABLE subjects (
          id TEXT PRIMARY KEY, name TEXT NOT NULL, created_at TEXT NOT NULL,
          updated_at TEXT NOT NULL, deleted INTEGER NOT NULL DEFAULT 0)''');
          await db.insert('subjects', {
            'id': 'default',
            'name': 'माझा हिशोब',
            'created_at': now,
            'updated_at': now,
            'deleted': 0,
          });
          await db.execute(
            "ALTER TABLE workers ADD COLUMN subject_id TEXT NOT NULL DEFAULT 'default'",
          );
          await db.execute(
            "ALTER TABLE entries ADD COLUMN bag_weights TEXT NOT NULL DEFAULT '[]'",
          );
        }
        if (oldVersion < 3) {
          await db.execute(
            "ALTER TABLE subjects ADD COLUMN wage_mode TEXT NOT NULL DEFAULT 'daily'",
          );
          await db.execute(
            "UPDATE subjects SET wage_mode = COALESCE((SELECT CASE WHEN wage_mode = 'cotton' THEN 'weight' ELSE wage_mode END FROM workers WHERE workers.subject_id = subjects.id ORDER BY created_at LIMIT 1), 'daily')",
          );
          await db.execute(
            "UPDATE workers SET wage_mode = 'weight' WHERE wage_mode = 'cotton'",
          );
          await db.execute(
            "UPDATE entries SET kind = 'weight', title = 'किलोप्रमाणे नोंद' WHERE kind = 'cotton'",
          );
        }
        if (oldVersion < 4) {
          await db.execute(
            'ALTER TABLE subjects ADD COLUMN kg_rate REAL NOT NULL DEFAULT 0',
          );
          await db.execute("""UPDATE subjects SET kg_rate = COALESCE(
          (SELECT e.unit_rate FROM entries e JOIN workers w ON w.id = e.worker_id
           WHERE w.subject_id = subjects.id AND e.kind IN ('weight', 'cotton') AND e.deleted = 0
           ORDER BY e.date DESC, e.created_at DESC LIMIT 1), 0)""");
        }
        if (oldVersion < 5) {
          await db.execute(
            'ALTER TABLE subjects ADD COLUMN daily_rate REAL NOT NULL DEFAULT 0',
          );
          await db.execute("""UPDATE subjects SET daily_rate = COALESCE(
          (SELECT w.daily_rate FROM workers w WHERE w.subject_id = subjects.id
           ORDER BY w.created_at LIMIT 1), 0)""");
          await db.execute(
            "UPDATE subjects SET wage_mode = 'daily' WHERE wage_mode = 'work'",
          );
          await db.execute(
            "UPDATE workers SET wage_mode = 'daily' WHERE wage_mode = 'work'",
          );
        }
        if (oldVersion < 6) {
          await db.execute(
            'ALTER TABLE subjects ADD COLUMN crate_rate REAL NOT NULL DEFAULT 0',
          );
        }
      },
    );
    return _db!;
  }

  Future<List<Map<String, Object?>>> subjects({
    bool includeDeleted = false,
  }) async {
    final database = await db;
    return database.query(
      'subjects',
      where: includeDeleted ? null : 'deleted = 0',
      orderBy: 'created_at DESC',
    );
  }

  Future<List<Map<String, Object?>>> workers({
    String? subjectId,
    bool includeDeleted = false,
  }) async {
    final database = await db;
    final clauses = <String>[];
    final args = <Object?>[];
    if (!includeDeleted) clauses.add('deleted = 0');
    if (subjectId != null) {
      clauses.add('subject_id = ?');
      args.add(subjectId);
    }
    return database.query(
      'workers',
      where: clauses.isEmpty ? null : clauses.join(' AND '),
      whereArgs: args.isEmpty ? null : args,
      orderBy: 'name COLLATE NOCASE',
    );
  }

  Future<List<Map<String, Object?>>> entries({
    String? workerId,
    String? subjectId,
    bool includeDeleted = false,
  }) async {
    final database = await db;
    final clauses = <String>[];
    final args = <Object?>[];
    if (!includeDeleted) clauses.add('deleted = 0');
    if (workerId != null) {
      clauses.add('worker_id = ?');
      args.add(workerId);
    }
    if (subjectId != null) {
      clauses.add('worker_id IN (SELECT id FROM workers WHERE subject_id = ?)');
      args.add(subjectId);
    }
    return database.query(
      'entries',
      where: clauses.isEmpty ? null : clauses.join(' AND '),
      whereArgs: args.isEmpty ? null : args,
      orderBy: 'date DESC, created_at DESC',
    );
  }

  Future<void> saveWorker(Map<String, Object?> worker) async {
    final database = await db;
    await database.insert(
      'workers',
      worker,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> saveSubject(Map<String, Object?> subject) async {
    final database = await db;
    await database.insert(
      'subjects',
      subject,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<Map<String, Object?>>> syncRows(String table) async {
    final database = await db;
    return database.query(table);
  }

  Future<void> saveEntry(Map<String, Object?> entry) async {
    final database = await db;
    await database.transaction((txn) async {
      await txn.insert(
        'entries',
        entry,
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      if (entry['kind'] == 'weight' || entry['kind'] == 'cotton') {
        await txn.rawUpdate(
          'UPDATE workers SET last_kg_rate = ?, updated_at = ? WHERE id = ?',
          [entry['unit_rate'], entry['updated_at'], entry['worker_id']],
        );
      }
    });
  }

  Future<void> deleteEntry(Map<String, Object?> entry) async {
    final now = DateTime.now().toUtc().toIso8601String();
    await saveEntry({...entry, 'deleted': 1, 'updated_at': now});
  }

  Future<void> deleteWorker(Map<String, Object?> worker) async {
    final database = await db;
    final now = DateTime.now().toUtc().toIso8601String();
    await database.update(
      'workers',
      {...worker, 'deleted': 1, 'updated_at': now},
      where: 'id = ?',
      whereArgs: [worker['id']],
    );
  }

  Future<void> mergeRemote(String table, Map<String, Object?> row) async {
    final database = await db;
    final existing = await database.query(
      table,
      where: 'id = ?',
      whereArgs: [row['id']],
      limit: 1,
    );
    if (existing.isEmpty) {
      await database.insert(
        table,
        row,
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      return;
    }
    final localTime =
        DateTime.tryParse('${existing.first['updated_at']}') ?? DateTime(1970);
    final remoteTime =
        DateTime.tryParse('${row['updated_at']}') ?? DateTime(1970);
    if (remoteTime.isAfter(localTime)) {
      await database.insert(
        table,
        row,
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
  }
}
