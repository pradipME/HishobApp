import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

/// Firestore is the live data source. The short snake_case/rupee-shaped maps
/// returned here are view models used by the existing UI; persisted values use
/// the Firestore schema (camelCase, integer paise, integer grams).
class FirestoreLedgerStore {
  FirestoreLedgerStore._();
  static final FirestoreLedgerStore instance = FirestoreLedgerStore._();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  String? _uid;
  final List<StreamSubscription<QuerySnapshot<Map<String, dynamic>>>>
  _subscriptions = [];
  List<Map<String, Object?>> _subjectDocs = [];
  List<Map<String, Object?>> _workerDocs = [];
  List<Map<String, Object?>> _entryDocs = [];
  bool _subjectsReady = false;
  bool _workersReady = false;
  bool _entriesReady = false;

  String get uid => _uid ?? FirebaseAuth.instance.currentUser?.uid ?? '';
  bool get ready => _subjectsReady && _workersReady && _entriesReady;

  int get pendingWritesCount => [
    ..._subjectDocs,
    ..._workerDocs,
    ..._entryDocs,
  ].where((row) => row['hasPendingWrites'] == true).length;

  int get pendingEntriesCount =>
      _entryDocs.where((row) => row['hasPendingWrites'] == true).length;

  Future<void> start(
    String userId, {
    required void Function() onChanged,
    required void Function(Object error) onError,
  }) async {
    await stop();
    _uid = userId;
    _subjectsReady = _workersReady = _entriesReady = false;
    final ready = Completer<void>();

    void changed() {
      if (this.ready && !ready.isCompleted) ready.complete();
      onChanged();
    }

    _subscriptions.add(
      _collection('subjects')
          .snapshots(includeMetadataChanges: true)
          .listen(
            (snapshot) {
              _subjectDocs = snapshot.docs
                  .map((doc) => _decodeSubject(doc))
                  .toList();
              _subjectsReady = true;
              changed();
            },
            onError: (Object error) {
              onError(error);
              if (!ready.isCompleted) ready.complete();
            },
          ),
    );
    _subscriptions.add(
      _collection('workers')
          .snapshots(includeMetadataChanges: true)
          .listen(
            (snapshot) {
              _workerDocs = snapshot.docs
                  .map((doc) => _decodeWorker(doc))
                  .toList();
              _workersReady = true;
              changed();
            },
            onError: (Object error) {
              onError(error);
              if (!ready.isCompleted) ready.complete();
            },
          ),
    );
    _subscriptions.add(
      _collection('entries')
          .snapshots(includeMetadataChanges: true)
          .listen(
            (snapshot) {
              _entryDocs = snapshot.docs
                  .map((doc) => _decodeEntry(doc))
                  .toList();
              _entriesReady = true;
              changed();
            },
            onError: (Object error) {
              onError(error);
              if (!ready.isCompleted) ready.complete();
            },
          ),
    );
    await ready.future.timeout(const Duration(seconds: 12), onTimeout: () {});
  }

  Future<void> stop() async {
    for (final subscription in _subscriptions) {
      await subscription.cancel();
    }
    _subscriptions.clear();
    _uid = null;
    _subjectDocs = [];
    _workerDocs = [];
    _entryDocs = [];
    _subjectsReady = _workersReady = _entriesReady = false;
  }

  CollectionReference<Map<String, dynamic>> _collection(String name) {
    final userId = uid;
    if (userId.isEmpty) throw StateError('Google sign-in required');
    return _firestore.collection('users').doc(userId).collection(name);
  }

  List<Map<String, Object?>> subjects({bool includeDeleted = false}) =>
      _visible(_subjectDocs, includeDeleted)
        ..sort((a, b) => '${b['created_at']}'.compareTo('${a['created_at']}'));

  List<Map<String, Object?>> workers({
    String? subjectId,
    bool includeDeleted = false,
  }) =>
      _visible(_workerDocs, includeDeleted)
          .where((row) => subjectId == null || row['subject_id'] == subjectId)
          .toList()
        ..sort(
          (a, b) => '${a['name']}'.toLowerCase().compareTo(
            '${b['name']}'.toLowerCase(),
          ),
        );

  List<Map<String, Object?>> entries({
    String? workerId,
    String? subjectId,
    bool includeDeleted = false,
  }) =>
      _visible(_entryDocs, includeDeleted)
          .where((row) => workerId == null || row['worker_id'] == workerId)
          .where((row) => subjectId == null || row['subject_id'] == subjectId)
          .toList()
        ..sort((a, b) {
          final dateOrder = '${b['date']}'.compareTo('${a['date']}');
          return dateOrder != 0
              ? dateOrder
              : '${b['created_at']}'.compareTo('${a['created_at']}');
        });

  Future<void> saveSubject(Map<String, Object?> row) async => _enqueue(
    _collection('subjects').doc('${row['id']}').set(_encodeSubject(row)),
  );

  Future<void> saveWorker(Map<String, Object?> row) async => _enqueue(
    _collection('workers').doc('${row['id']}').set(_encodeWorker(row)),
  );

  Future<void> saveEntry(Map<String, Object?> row) async {
    final batch = _firestore.batch();
    batch.set(_collection('entries').doc('${row['id']}'), _encodeEntry(row));
    final kind = '${row['kind']}';
    final workerId = '${row['worker_id']}';
    final workerFields = <String, Object?>{'updatedAt': Timestamp.now()};
    if (kind == 'attendance') {
      workerFields['lastDayRate'] = _toPaise(row['unit_rate']);
    } else if (kind == 'weight' || kind == 'cotton') {
      workerFields['lastKgRate'] = _toPaise(row['unit_rate']);
    } else if (kind == 'crate') {
      workerFields['lastCrateRate'] = _toPaise(row['unit_rate']);
    }
    if (workerFields.length > 1) {
      batch.set(
        _collection('workers').doc(workerId),
        workerFields,
        SetOptions(merge: true),
      );
    }
    await _enqueue(batch.commit());
  }

  Future<void> deleteEntry(Map<String, Object?> row) async => _enqueue(
    _collection('entries')
        .doc('${row['id']}')
        .set(
          _encodeEntry({
            ...row,
            'deleted': 1,
            'updated_at': DateTime.now().toUtc().toIso8601String(),
          }),
        ),
  );

  Future<void> deleteWorker(Map<String, Object?> row) async => _enqueue(
    _collection('workers')
        .doc('${row['id']}')
        .set(
          _encodeWorker({
            ...row,
            'deleted': 1,
            'updated_at': DateTime.now().toUtc().toIso8601String(),
          }),
        ),
  );

  Future<void> _enqueue(Future<void> write) async {
    unawaited(
      write.catchError((Object error) {
        debugPrint('Firestore write failed: $error');
      }),
    );
  }

  Future<void> waitForPendingWrites() => _firestore.waitForPendingWrites();

  Future<bool> verifyLegacyEntries(List<Map<String, Object?>> entries) async {
    for (final row in entries) {
      final snapshot = await _collection('entries')
          .doc('${row['id']}')
          .get(const GetOptions(source: Source.server));
      if (!snapshot.exists) return false;
      final actual = snapshot.data()!;
      final expected = _encodeEntry(row);
      for (final key in const [
        'workerId',
        'subjectId',
        'date',
        'type',
        'amount',
        'deleted',
        'dayFraction',
        'ratePerDay',
        'workName',
        'grams',
        'crateCount',
        'ratePerKg',
        'ratePerCrate',
      ]) {
        if (expected.containsKey(key) && actual[key] != expected[key]) {
          return false;
        }
      }
    }
    return true;
  }

  /// Imports the old SQLite ledger without deleting it. Existing document IDs
  /// are checked first so a retry cannot silently overwrite cloud records.
  Future<int> importLegacyRows({
    required List<Map<String, Object?>> subjects,
    required List<Map<String, Object?>> workers,
    required List<Map<String, Object?>> entries,
  }) async {
    final workerSubjects = {
      for (final row in workers) '${row['id']}': '${row['subject_id'] ?? ''}',
    };
    final collections = <String, List<Map<String, Object?>>>{
      'subjects': subjects,
      'workers': workers,
      'entries': entries
          .map(
            (row) => {
              ...row,
              'subject_id':
                  row['subject_id'] ??
                  workerSubjects['${row['worker_id']}'] ??
                  '',
            },
          )
          .toList(),
    };
    final existingLegacy = <String>{};
    for (final collection in collections.entries) {
      for (final row in collection.value) {
        final doc = _collection(collection.key).doc('${row['id']}');
        final snapshot = await doc.get();
        if (snapshot.exists) {
          if (snapshot.data()?['migrationSource'] == 'sqlite-v6') {
            existingLegacy.add('${collection.key}/${row['id']}');
          } else {
            throw StateError(
              'Cloud मध्ये आधीच ${collection.key}/${row['id']} आहे. Import थांबवला; कोणताही record overwrite केला नाही.',
            );
          }
        }
      }
    }
    var count = 0;
    var batch = _firestore.batch();
    var operations = 0;
    for (final collection in collections.entries) {
      for (final row in collection.value) {
        final doc = _collection(collection.key).doc('${row['id']}');
        if (existingLegacy.contains('${collection.key}/${row['id']}')) continue;
        final data = switch (collection.key) {
          'subjects' => _encodeSubject(row),
          'workers' => _encodeWorker(row),
          _ => _encodeEntry(row),
        };
        batch.set(doc, {...data, 'migrationSource': 'sqlite-v6'});
        count++;
        operations++;
        if (operations == 450) {
          await batch.commit();
          batch = _firestore.batch();
          operations = 0;
        }
      }
    }
    if (operations > 0) await batch.commit();
    return count;
  }

  Map<String, Object?> _decodeSubject(
    QueryDocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data();
    return {
      'id': doc.id,
      'name': data['name'] ?? '',
      'wage_mode': data['wageMode'] ?? 'daily',
      'daily_rate': _fromPaise(data['dailyRate']),
      'kg_rate': _fromPaise(data['kgRate']),
      'crate_rate': _fromPaise(data['crateRate']),
      'created_at': _dateString(data['createdAt']),
      'updated_at': _dateString(data['updatedAt']),
      'deleted': data['deleted'] == true ? 1 : 0,
      'hasPendingWrites': doc.metadata.hasPendingWrites,
      'fromCache': doc.metadata.isFromCache,
    };
  }

  Map<String, Object?> _decodeWorker(
    QueryDocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data();
    return {
      'id': doc.id,
      'name': data['name'] ?? '',
      'phone': data['phone'] ?? '',
      'subject_id': data['subjectId'] ?? '',
      'wage_mode': data['wageMode'] ?? 'daily',
      'daily_rate': _fromPaise(data['lastDayRate'] ?? data['dailyRate']),
      'last_kg_rate': _fromPaise(data['lastKgRate']),
      'last_crate_rate': _fromPaise(data['lastCrateRate']),
      'created_at': _dateString(data['createdAt']),
      'updated_at': _dateString(data['updatedAt']),
      'deleted': data['deleted'] == true ? 1 : 0,
      'hasPendingWrites': doc.metadata.hasPendingWrites,
      'fromCache': doc.metadata.isFromCache,
    };
  }

  Map<String, Object?> _decodeEntry(
    QueryDocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data();
    final type = '${data['type'] ?? ''}';
    final kind = switch (type) {
      'dihadi' => 'attendance',
      'kg' => 'weight',
      'kaam' => 'work',
      'peshgi' => 'advance',
      'crate' => 'crate',
      'payment' => 'payment',
      _ => type,
    };
    final bagGrams = (data['bagGrams'] as List? ?? const [])
        .map(
          (value) => value is num ? value.round() : int.tryParse('$value') ?? 0,
        )
        .toList();
    final grams = data['grams'] is num
        ? (data['grams'] as num).round()
        : bagGrams.fold<int>(0, (total, value) => total + value);
    final unitRatePaise = switch (kind) {
      'attendance' => data['ratePerDay'],
      'weight' => data['ratePerKg'],
      'crate' => data['ratePerCrate'],
      _ => 0,
    };
    final quantity = switch (kind) {
      'attendance' => _number(data['dayFraction']),
      'weight' => grams / 1000.0,
      // A crate entry represents the next single crate. Older versions let
      // callers type an ordinal (1, then 2), which incorrectly summed to 3.
      'crate' => 1.0,
      _ => 0.0,
    };
    final note = '${data['note'] ?? ''}';
    final title = kind == 'work'
        ? data['workName'] ?? ''
        : (kind == 'payment' || kind == 'advance') && note.isNotEmpty
        ? note
        : _entryTitle(kind);
    return {
      'id': doc.id,
      'worker_id': data['workerId'] ?? '',
      'subject_id': data['subjectId'] ?? '',
      'kind': kind,
      'date': data['date'] ?? '',
      'title': title,
      'note': data['note'] ?? '',
      'quantity': quantity,
      'unit_rate': _fromPaise(unitRatePaise),
      'amount': _fromPaise(
        kind == 'crate' ? data['ratePerCrate'] : data['amount'],
      ),
      'bag_weights': jsonEncode(
        bagGrams.map((value) => value / 1000.0).toList(),
      ),
      'created_at': _dateString(data['createdAt']),
      'updated_at': _dateString(data['updatedAt']),
      'deleted': data['deleted'] == true ? 1 : 0,
      'hasPendingWrites': doc.metadata.hasPendingWrites,
      'fromCache': doc.metadata.isFromCache,
    };
  }

  Map<String, dynamic> _encodeSubject(Map<String, Object?> row) => {
    'name': row['name'] ?? '',
    'wageMode': row['wage_mode'] ?? 'daily',
    'dailyRate': _toPaise(row['daily_rate']),
    'kgRate': _toPaise(row['kg_rate']),
    'crateRate': _toPaise(row['crate_rate']),
    'createdAt': _toTimestamp(row['created_at']),
    'updatedAt': Timestamp.now(),
    'deleted': row['deleted'] == true || _number(row['deleted']) != 0,
  };

  Map<String, dynamic> _encodeWorker(Map<String, Object?> row) => {
    'subjectId': row['subject_id'] ?? '',
    'name': row['name'] ?? '',
    'phone': row['phone'] ?? '',
    'wageMode': row['wage_mode'] ?? 'daily',
    'lastDayRate': _toPaise(row['last_day_rate'] ?? row['daily_rate']),
    'lastKgRate': _toPaise(row['last_kg_rate']),
    'lastCrateRate': _toPaise(row['last_crate_rate']),
    'createdAt': _toTimestamp(row['created_at']),
    'updatedAt': Timestamp.now(),
    'deleted': row['deleted'] == true || _number(row['deleted']) != 0,
  };

  Map<String, dynamic> _encodeEntry(Map<String, Object?> row) {
    final kind = '${row['kind']}';
    final type = switch (kind) {
      'attendance' => 'dihadi',
      'weight' || 'cotton' => 'kg',
      'work' => 'kaam',
      'advance' => 'peshgi',
      'crate' => 'crate',
      'payment' => 'payment',
      _ => kind,
    };
    final bagWeights = _decodeBagWeights(row['bag_weights']);
    final bagGrams = bagWeights.map(_kgToGrams).toList();
    final totalGrams = kind == 'weight' || kind == 'cotton'
        ? (bagGrams.isNotEmpty
              ? bagGrams.fold<int>(0, (total, value) => total + value)
              : _kgToGrams(_number(row['quantity'])))
        : 0;
    final ratePaise = _toPaise(row['unit_rate']);
    final note = kind == 'payment' || kind == 'advance'
        ? (row['note'] ?? row['title'] ?? '')
        : (row['note'] ?? '');
    return {
      'workerId': row['worker_id'] ?? '',
      'subjectId': row['subject_id'] ?? '',
      'date': row['date'] ?? '',
      'type': type,
      'amount': type == 'crate' ? ratePaise : _toPaise(row['amount']),
      'note': note,
      'createdAt': _toTimestamp(row['created_at']),
      'updatedAt': Timestamp.now(),
      'deleted': row['deleted'] == true || _number(row['deleted']) != 0,
      if (type == 'dihadi') ...{
        'dayFraction': _number(row['quantity']),
        'ratePerDay': ratePaise,
      },
      if (type == 'kaam') 'workName': row['title'] ?? '',
      if (type == 'kg') ...{
        'grams': totalGrams,
        'bagGrams': bagGrams,
        'ratePerKg': ratePaise,
      },
      if (type == 'crate') ...{'crateCount': 1, 'ratePerCrate': ratePaise},
    };
  }

  List<Map<String, Object?>> _visible(
    List<Map<String, Object?>> rows,
    bool includeDeleted,
  ) => rows
      .where((row) => includeDeleted || _number(row['deleted']) == 0)
      .map((row) => Map<String, Object?>.from(row))
      .toList();

  static int _toPaise(Object? rupees) => (_number(rupees) * 100).round();
  static double _fromPaise(Object? paise) => _number(paise) / 100;
  static int _kgToGrams(double kg) => (kg * 1000).round();
  static double _number(Object? value) =>
      value is num ? value.toDouble() : double.tryParse('$value') ?? 0;

  static List<double> _decodeBagWeights(Object? raw) {
    try {
      final decoded = jsonDecode('$raw');
      if (decoded is List) {
        return decoded
            .map(
              (value) => value is num
                  ? value.toDouble()
                  : double.tryParse('$value') ?? 0,
            )
            .toList();
      }
    } catch (_) {}
    return [];
  }

  static Timestamp _toTimestamp(Object? value) {
    if (value is Timestamp) return value;
    if (value is DateTime) return Timestamp.fromDate(value.toUtc());
    final parsed = DateTime.tryParse('$value');
    return Timestamp.fromDate((parsed ?? DateTime.now()).toUtc());
  }

  static String _dateString(Object? value) {
    if (value is Timestamp) return value.toDate().toUtc().toIso8601String();
    if (value is DateTime) return value.toUtc().toIso8601String();
    return DateTime.tryParse('$value')?.toUtc().toIso8601String() ?? '';
  }

  static String _entryTitle(String kind) => switch (kind) {
    'attendance' => 'रोज',
    'weight' => 'किलोप्रमाणे नोंद',
    'crate' => 'कॅरेटप्रमाणे नोंद',
    'advance' => 'उचल',
    'payment' => 'पैसे दिले',
    _ => '',
  };
}
