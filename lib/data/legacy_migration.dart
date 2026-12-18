import 'database_backend.dart';
import 'store.dart';

class LegacyLedgerSnapshot {
  const LegacyLedgerSnapshot({
    required this.subjects,
    required this.workers,
    required this.entries,
  });

  final List<Map<String, Object?>> subjects;
  final List<Map<String, Object?>> workers;
  final List<Map<String, Object?>> entries;

  int get rowCount => subjects.length + workers.length + entries.length;

  List<Map<String, Object?>> get entriesForImport => entries.map((row) {
    if (row['kind'] != 'crate') return Map<String, Object?>.from(row);
    return {...row, 'quantity': 1, 'amount': row['unit_rate'] ?? 0};
  }).toList();

  double get originalEarned => entries
      .where(_isActive)
      .where(
        (row) => const {
          'attendance',
          'work',
          'weight',
          'cotton',
          'crate',
        }.contains(row['kind']),
      )
      .fold(0, (sum, row) => sum + _value(row['amount']));

  double get earned => entriesForImport
      .where(_isActive)
      .where(
        (row) => const {
          'attendance',
          'work',
          'weight',
          'cotton',
          'crate',
        }.contains(row['kind']),
      )
      .fold(0, (sum, row) => sum + _value(row['amount']));

  double get paid => entries
      .where(_isActive)
      .where((row) => const {'advance', 'payment'}.contains(row['kind']))
      .fold(0, (sum, row) => sum + _value(row['amount']));

  double get balance => earned - paid;

  static double _value(Object? value) =>
      value is num ? value.toDouble() : double.tryParse('$value') ?? 0;

  static bool _isActive(Map<String, Object?> row) =>
      row['deleted'] != true && _value(row['deleted']) == 0;
}

/// Reads the pre-Firestore database only when the user opens the migration
/// screen. No local database is used for normal app reads or writes.
class LegacyLedgerMigration {
  Future<LegacyLedgerSnapshot> inspect() async {
    await configureDatabaseBackend();
    final store = LedgerStore.instance;
    final subjects = await store.syncRows('subjects');
    final workers = await store.syncRows('workers');
    final entries = await store.syncRows('entries');
    return LegacyLedgerSnapshot(
      subjects: subjects.map(Map<String, Object?>.from).toList(),
      workers: workers.map(Map<String, Object?>.from).toList(),
      entries: entries
          .map(
            (row) => {
              ...Map<String, Object?>.from(row),
              'subject_id': row['subject_id'] ?? '',
            },
          )
          .toList(),
    );
  }
}

String legacyCsv(LegacyLedgerSnapshot snapshot) {
  final subjects = {
    for (final row in snapshot.subjects) '${row['id']}': '${row['name'] ?? ''}',
  };
  final workerMap = {for (final row in snapshot.workers) '${row['id']}': row};
  final rows = <List<Object?>>[
    [
      'विषय',
      'कामगार',
      'तारीख',
      'प्रकार',
      'क्वांटिटी',
      'दर',
      'रक्कम',
      'नोट',
      'हटाया',
    ],
  ];
  for (final row in snapshot.entries) {
    final worker = workerMap['${row['worker_id']}'];
    rows.add([
      subjects['${worker?['subject_id']}'] ?? '',
      worker?['name'] ?? '',
      row['date'] ?? '',
      row['kind'] ?? '',
      row['quantity'] ?? '',
      row['unit_rate'] ?? '',
      row['amount'] ?? '',
      row['note'] ?? row['title'] ?? '',
      row['deleted'] ?? 0,
    ]);
  }
  String cell(Object? value) => '"${'$value'.replaceAll('"', '""')}"';
  return '\uFEFF${rows.map((row) => row.map(cell).join(',')).join('\r\n')}\r\n';
}
