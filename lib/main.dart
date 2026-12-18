import 'dart:convert';
import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:share_plus/share_plus.dart';
import 'package:uuid/uuid.dart';

import 'data/cloud_sync.dart';
import 'data/firestore_store.dart';
import 'data/legacy_migration.dart';

const _ink = Color(0xFF20362B);
const _green = Color(0xFF2F6B4F);
const _paper = Color(0xFFF4F7F2);
const _mint = Color(0xFFE8F2EA);
const _line = Color(0xFFE4EAE3);
const _gold = Color(0xFFE6B85C);
const _uuid = Uuid();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await CloudSync.instance.initialize();
  runApp(const HishobApp());
}

class HishobApp extends StatelessWidget {
  const HishobApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'हिशोब',
    debugShowCheckedModeBanner: false,
    locale: const Locale('mr'),
    supportedLocales: const [Locale('mr'), Locale('en')],
    localizationsDelegates: const [
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    theme: ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: _paper,
      colorScheme: ColorScheme.fromSeed(seedColor: _green, surface: _paper),
      appBarTheme: const AppBarTheme(
        backgroundColor: _paper,
        foregroundColor: _ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: TextStyle(
          color: _ink,
          fontSize: 19,
          fontWeight: FontWeight.w800,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFFF8FAF7),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: _line),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: _line),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: _green, width: 1.6),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
        labelStyle: const TextStyle(
          color: Color(0xFF657268),
          fontWeight: FontWeight.w500,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: _green,
          foregroundColor: Colors.white,
          minimumSize: const Size(48, 50),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: _green,
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: const Color(0xFFFCFDFB),
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
        titleTextStyle: const TextStyle(
          color: _ink,
          fontSize: 22,
          fontWeight: FontWeight.w800,
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: _paper,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        dragHandleColor: Color(0xFFB5C0B7),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: _ink,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: _green,
        foregroundColor: Colors.white,
        elevation: 4,
        shape: StadiumBorder(),
      ),
    ),
    home: const AuthGate(),
  );
}

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final cloud = CloudSync.instance;
    if (!cloud.configured) {
      return FirebaseSetupPage(message: cloud.status);
    }
    return StreamBuilder<User?>(
      stream: cloud.authStateChanges,
      initialData: cloud.user,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting &&
            snapshot.data == null) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator(color: _green)),
          );
        }
        final user = snapshot.data ?? cloud.user;
        if (user == null) return const GoogleSignInPage();
        return LedgerHome(key: ValueKey(user.uid));
      },
    );
  }
}

class FirebaseSetupPage extends StatelessWidget {
  const FirebaseSetupPage({super.key, required this.message});
  final String message;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('हिशोब सेटअप')),
    body: Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 76,
                height: 76,
                decoration: BoxDecoration(
                  color: _mint,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: const Icon(
                  Icons.cloud_off_rounded,
                  color: _green,
                  size: 38,
                ),
              ),
              const SizedBox(height: 18),
              const Text(
                'Firebase project जोड़ना बाकी है',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  color: _ink,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                message,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.black54),
              ),
              const SizedBox(height: 18),
              const Text(
                'Firebase Console में Google sign-in चालू करें, Android के लिए google-services.json और Web के लिए Firebase config जोड़ें। पूरा तरीका README में है।',
                textAlign: TextAlign.center,
                style: TextStyle(color: _ink, height: 1.45),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class GoogleSignInPage extends StatefulWidget {
  const GoogleSignInPage({super.key});
  @override
  State<GoogleSignInPage> createState() => _GoogleSignInPageState();
}

class _GoogleSignInPageState extends State<GoogleSignInPage> {
  bool _working = false;
  String? _error;

  Future<void> _signIn() async {
    setState(() {
      _working = true;
      _error = null;
    });
    try {
      await CloudSync.instance.signInWithGoogle();
    } catch (error) {
      if (mounted) _error = _friendlyAuthError(error);
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 84,
                height: 84,
                decoration: BoxDecoration(
                  color: _green,
                  borderRadius: BorderRadius.circular(26),
                ),
                child: const Icon(
                  Icons.agriculture_rounded,
                  color: Colors.white,
                  size: 42,
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'हिशोब',
                style: TextStyle(
                  fontSize: 27,
                  fontWeight: FontWeight.w900,
                  color: _ink,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'अपने Google account से साइन इन करें।',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.black54),
              ),
              const SizedBox(height: 24),
              if (_error != null) ...[
                Text(
                  _error!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.red),
                ),
                const SizedBox(height: 14),
              ],
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _working ? null : _signIn,
                  icon: _working
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.login_rounded),
                  label: Text(
                    _working ? 'साइन इन हो रहा है…' : 'Google से साइन इन करें',
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class LedgerHome extends StatefulWidget {
  const LedgerHome({super.key});
  @override
  State<LedgerHome> createState() => _LedgerHomeState();
}

class _LedgerHomeState extends State<LedgerHome> with WidgetsBindingObserver {
  bool _showSubjectDetails = false;
  bool _showPayday = false;
  List<Map<String, Object?>> _subjects = [];
  String? _subjectId;
  List<Map<String, Object?>> _workers = [];
  List<Map<String, Object?>> _allWorkers = [];
  List<Map<String, Object?>> _entries = [];
  List<Map<String, Object?>> _allEntries = [];
  int _pendingEntryCount = 0;
  int _pendingWritesCount = 0;
  bool _loading = true;
  String? _loadError;
  StreamSubscription<List<ConnectivityResult>>? _connectivity;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final userId = CloudSync.instance.user!.uid;
    unawaited(
      FirestoreLedgerStore.instance
          .start(
            userId,
            onChanged: _reload,
            onError: (error) {
              if (mounted) setState(() => _loadError = '$error');
            },
          )
          .then((_) => _reload())
          .catchError((Object error) {
            if (mounted) setState(() => _loadError = '$error');
          }),
    );
    _connectivity = Connectivity().onConnectivityChanged.listen((results) {
      if (results.any((r) => r != ConnectivityResult.none)) _sync();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _connectivity?.cancel();
    FirestoreLedgerStore.instance.stop();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _reload();
      _sync();
    }
  }

  Future<void> _reload() async {
    final store = FirestoreLedgerStore.instance;
    final subjects = store.subjects();
    final subjectId = subjects.any((s) => s['id'] == _subjectId)
        ? _subjectId
        : subjects.firstOrNull?['id'] as String?;
    final workers = subjectId == null
        ? <Map<String, Object?>>[]
        : store.workers(subjectId: subjectId);
    final allWorkers = store.workers(includeDeleted: true);
    final allEntries = store.entries(includeDeleted: true);
    final entries = subjectId == null
        ? <Map<String, Object?>>[]
        : store.entries(subjectId: subjectId);
    if (!mounted) return;
    setState(() {
      _workers = workers;
      _subjects = subjects;
      _subjectId = subjectId;
      _allWorkers = allWorkers;
      _entries = entries
          .where((entry) => _number(entry['deleted']) == 0)
          .toList();
      _allEntries = allEntries
          .where((entry) => _number(entry['deleted']) == 0)
          .toList();
      _pendingEntryCount = store.pendingEntriesCount;
      _pendingWritesCount = store.pendingWritesCount;
      _loadError = null;
      _loading = false;
    });
  }

  Future<void> _sync() async {
    await _reload();
  }

  Future<void> _saveWorker(Map<String, Object?> worker) async {
    await FirestoreLedgerStore.instance.saveWorker(worker);
    await _reload();
  }

  Future<void> _saveEntry(Map<String, Object?> entry) async {
    await FirestoreLedgerStore.instance.saveEntry(entry);
    if (!mounted) return;
    final updatedAll = [
      ..._allEntries.where((item) => item['id'] != entry['id']),
      Map<String, Object?>.from(entry),
    ];
    setState(() {
      _allEntries = updatedAll;
      _entries = updatedAll
          .where(
            (item) =>
                item['subject_id'] == _subjectId &&
                _number(item['deleted']) == 0,
          )
          .toList();
    });
  }

  Future<void> _addOneCrate(Map<String, Object?> worker) async {
    final localNow = DateTime.now();
    final now = localNow.toUtc();
    final rate = _number(worker['last_crate_rate']) > 0
        ? _number(worker['last_crate_rate'])
        : _number(_activeSubject?['crate_rate']);
    await _saveEntry({
      'id': _uuid.v4(),
      'worker_id': worker['id'],
      'subject_id': worker['subject_id'] ?? _subjectId ?? '',
      'kind': 'crate',
      'date':
          '${localNow.year.toString().padLeft(4, '0')}-${localNow.month.toString().padLeft(2, '0')}-${localNow.day.toString().padLeft(2, '0')}',
      'title': 'कॅरेटप्रमाणे नोंद',
      'quantity': 1,
      'unit_rate': rate,
      'amount': (rate * 100).round() / 100,
      'bag_weights': '[]',
      'note': '',
      'created_at': now.toIso8601String(),
      'updated_at': now.toIso8601String(),
      'deleted': 0,
    });
  }

  double _balance(String workerId, {List<Map<String, Object?>>? entries}) {
    final source = entries ?? _entries;
    var total = 0.0;
    for (final e in source.where((e) => e['worker_id'] == workerId)) {
      total += _isEarned('${e['kind']}')
          ? _number(e['amount'])
          : -_number(e['amount']);
    }
    return total;
  }

  Future<void> _addWorker() async {
    if (_subjectId == null) {
      await _addSubject();
      return;
    }
    final result = await showDialog<Map<String, Object?>>(
      context: context,
      builder: (_) => WorkerDialog(
        subjectId: _subjectId!,
        wageMode: '${_activeSubject?['wage_mode'] ?? 'daily'}',
        subjectDailyRate: _number(_activeSubject?['daily_rate']),
        subjectKgRate: _number(_activeSubject?['kg_rate']),
      ),
    );
    if (result != null) await _saveWorker(result);
  }

  Future<void> _addSubject() async {
    final controller = TextEditingController();
    final rateController = TextEditingController();
    final dailyRateController = TextEditingController();
    final crateRateController = TextEditingController();
    var wageMode = 'daily';
    String? formError;
    final result = await showDialog<Map<String, Object?>>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, updateDialog) => AlertDialog(
          title: const Text('नवा विषय / काम'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: controller,
                autofocus: true,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'विषयाचे नाव',
                  hintText: 'उदा. माल भराई २०२६',
                ),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: wageMode,
                decoration: const InputDecoration(labelText: 'मजुरीचा प्रकार'),
                items: const [
                  DropdownMenuItem(value: 'daily', child: Text('रोज')),
                  DropdownMenuItem(value: 'weight', child: Text('किलोप्रमाणे')),
                  DropdownMenuItem(value: 'crate', child: Text('कॅरेटप्रमाणे')),
                ],
                onChanged: (value) => updateDialog(() {
                  wageMode = value ?? 'daily';
                  formError = null;
                }),
              ),
              if (wageMode == 'daily') ...[
                const SizedBox(height: 12),
                TextField(
                  controller: dailyRateController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  inputFormatters: [_numberInput],
                  decoration: const InputDecoration(
                    labelText: 'रोजचा दर (₹/दिवस)',
                    hintText: 'दर टाका',
                  ),
                ),
              ],
              if (wageMode == 'weight') ...[
                const SizedBox(height: 12),
                TextField(
                  controller: rateController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  inputFormatters: [_numberInput],
                  decoration: const InputDecoration(
                    labelText: 'दर (₹/किलो)',
                    hintText: 'दर टाका',
                  ),
                ),
              ],
              if (wageMode == 'crate') ...[
                const SizedBox(height: 12),
                TextField(
                  controller: crateRateController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  inputFormatters: [_numberInput],
                  decoration: const InputDecoration(
                    labelText: 'दर (₹/कॅरेट)',
                    hintText: 'दर टाका',
                  ),
                ),
              ],
              if (formError != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    formError!,
                    style: const TextStyle(color: Colors.red),
                  ),
                ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('रद्द करा'),
            ),
            FilledButton(
              onPressed: () {
                if (controller.text.trim().isEmpty) {
                  updateDialog(() => formError = 'विषयाचे नाव टाका.');
                  return;
                }
                if (wageMode == 'weight' && _parse(rateController.text) <= 0) {
                  updateDialog(() => formError = 'किलोचा दर टाका.');
                  return;
                }
                if (wageMode == 'daily' &&
                    _parse(dailyRateController.text) <= 0) {
                  updateDialog(() => formError = 'रोजचा दर टाका.');
                  return;
                }
                if (wageMode == 'crate' &&
                    _parse(crateRateController.text) <= 0) {
                  updateDialog(() => formError = 'कॅरेटचा दर टाका.');
                  return;
                }
                Navigator.pop(context, {
                  'name': controller.text.trim(),
                  'wage_mode': wageMode,
                  'daily_rate': wageMode == 'daily'
                      ? _parse(dailyRateController.text)
                      : 0.0,
                  'kg_rate': wageMode == 'weight'
                      ? _parse(rateController.text)
                      : 0.0,
                  'crate_rate': wageMode == 'crate'
                      ? _parse(crateRateController.text)
                      : 0.0,
                });
              },
              child: const Text('जोडा'),
            ),
          ],
        ),
      ),
    );
    await Future<void>.delayed(const Duration(milliseconds: 350));
    controller.dispose();
    rateController.dispose();
    dailyRateController.dispose();
    crateRateController.dispose();
    if (result == null) return;
    final now = DateTime.now().toUtc().toIso8601String();
    final subject = {
      'id': _uuid.v4(),
      'name': result['name']!,
      'wage_mode': result['wage_mode']!,
      'daily_rate': result['daily_rate'],
      'kg_rate': result['kg_rate'],
      'crate_rate': result['crate_rate'],
      'created_at': now,
      'updated_at': now,
      'deleted': 0,
    };
    try {
      await FirestoreLedgerStore.instance.saveSubject(subject);
    } catch (error) {
      debugPrint('Subject save failed: $error');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('विषय जतन झाला नाही. पुन्हा प्रयत्न करा.'),
          ),
        );
      }
      return;
    }
    if (!mounted) return;
    setState(() {
      _subjectId = '${subject['id']}';
      _showSubjectDetails = true;
    });
    await _reload();
    _sync();
  }

  Future<void> _editSubject(Map<String, Object?> subject) async {
    final nameController = TextEditingController(
      text: '${subject['name'] ?? ''}',
    );
    final wageMode = '${subject['wage_mode'] ?? 'daily'}';
    final rateController = TextEditingController(
      text: _formatWeight(switch (wageMode) {
        'weight' || 'cotton' => _number(subject['kg_rate']),
        'crate' => _number(subject['crate_rate']),
        _ => _number(subject['daily_rate']),
      }),
    );
    String? formError;
    final result = await showDialog<Map<String, Object?>>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, updateDialog) => AlertDialog(
          title: const Text('विषय बदला'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameController,
                autofocus: true,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(labelText: 'विषयाचे नाव'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: rateController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: [_numberInput],
                decoration: InputDecoration(
                  labelText: switch (wageMode) {
                    'weight' || 'cotton' => 'दर (₹/किलो)',
                    'crate' => 'दर (₹/कॅरेट)',
                    _ => 'रोजचा दर (₹/दिवस)',
                  },
                ),
              ),
              if (formError != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    formError!,
                    style: const TextStyle(color: Colors.red),
                  ),
                ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('रद्द करा'),
            ),
            FilledButton(
              onPressed: () {
                if (nameController.text.trim().isEmpty) {
                  updateDialog(() => formError = 'विषयाचे नाव टाका.');
                  return;
                }
                if (_parse(rateController.text) <= 0) {
                  updateDialog(() => formError = 'योग्य दर टाका.');
                  return;
                }
                final updated = <String, Object?>{
                  ...subject,
                  'name': nameController.text.trim(),
                  'updated_at': DateTime.now().toUtc().toIso8601String(),
                };
                switch (wageMode) {
                  case 'weight':
                  case 'cotton':
                    updated['kg_rate'] = _parse(rateController.text);
                  case 'crate':
                    updated['crate_rate'] = _parse(rateController.text);
                  default:
                    updated['daily_rate'] = _parse(rateController.text);
                }
                Navigator.pop(context, updated);
              },
              child: const Text('जतन करा'),
            ),
          ],
        ),
      ),
    );
    await Future<void>.delayed(const Duration(milliseconds: 350));
    nameController.dispose();
    rateController.dispose();
    if (result == null || !mounted) return;
    try {
      await FirestoreLedgerStore.instance.saveSubject(result);
      await _reload();
      _sync();
    } catch (error) {
      debugPrint('Subject update failed: $error');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('विषय बदलला नाही. पुन्हा प्रयत्न करा.')),
        );
      }
    }
  }

  Future<void> _workerActions(Map<String, Object?> worker) async {
    final result = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.add_circle_outline),
              title: const Text('नवी नोंद करा'),
              onTap: () => Navigator.pop(context, 'entry'),
            ),
            ListTile(
              leading: const Icon(Icons.edit_outlined),
              title: const Text('कामगाराची माहिती बदला'),
              onTap: () => Navigator.pop(context, 'edit'),
            ),
            ListTile(
              leading: const Icon(Icons.delete_outline, color: Colors.red),
              title: const Text('कामगार काढून टाका'),
              onTap: () => Navigator.pop(context, 'delete'),
            ),
          ],
        ),
      ),
    );
    if (!mounted) return;
    if (result == 'entry') {
      await _editEntry(worker: worker);
    } else if (result == 'edit' && mounted) {
      final edited = await showDialog<Map<String, Object?>>(
        context: context,
        builder: (_) => WorkerDialog(
          subjectId: '${worker['subject_id']}',
          wageMode:
              '${_activeSubject?['wage_mode'] ?? worker['wage_mode'] ?? 'daily'}',
          subjectDailyRate: _number(_activeSubject?['daily_rate']),
          subjectKgRate: _number(_activeSubject?['kg_rate']),
          worker: worker,
        ),
      );
      if (edited != null) await _saveWorker(edited);
    } else if (result == 'delete' && mounted) {
      final yes = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('कामगार काढून टाकायचा?'),
          content: const Text(
            'जुन्या नोंदी सुरक्षित राहतील; यापुढे यादीत नाव दिसणार नाही.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('नको'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('काढा'),
            ),
          ],
        ),
      );
      if (yes == true) {
        await FirestoreLedgerStore.instance.deleteWorker(worker);
        await _reload();
        _sync();
      }
    }
  }

  Future<void> _openWorkerLedger(
    Map<String, Object?> worker, {
    bool allowAddEntries = true,
  }) async {
    while (mounted) {
      final workerEntries =
          _entries.where((e) => e['worker_id'] == worker['id']).toList()
            ..sort((a, b) {
              final dateOrder = '${a['date']}'.compareTo('${b['date']}');
              return dateOrder != 0
                  ? dateOrder
                  : '${a['created_at']}'.compareTo('${b['created_at']}');
            });
      final result = await Navigator.of(context).push<String>(
        MaterialPageRoute(
          builder: (_) => WorkerLedgerPage(
            worker: worker,
            entries: workerEntries,
            balance: _balance('${worker['id']}'),
            allowAddEntries: allowAddEntries,
          ),
        ),
      );
      if (!mounted || result == null) return;
      if (result == 'crate_plus_one' && allowAddEntries) {
        await _addOneCrate(worker);
        if (!mounted) return;
      } else if (result == 'add' && allowAddEntries) {
        await _editEntry(worker: worker);
        if (!mounted) return;
      } else if (result.startsWith('edit:')) {
        final id = result.substring(5);
        final entry = _entries.where((e) => e['id'] == id).firstOrNull;
        if (entry != null) await _editEntry(entry: entry);
        if (!mounted) return;
      } else if (result.startsWith('delete:')) {
        final id = result.substring(7);
        final entry = _entries.where((e) => e['id'] == id).firstOrNull;
        if (entry != null) await _deleteEntry(entry);
        if (!mounted) return;
      }
    }
  }

  Future<void> _editEntry({
    Map<String, Object?>? entry,
    Map<String, Object?>? worker,
  }) async {
    if (_workers.isEmpty && worker == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('आधी कामगाराचे नाव जोडा.')));
      return;
    }
    final availableWorkers = [..._workers];
    final requestedWorkerId = entry?['worker_id'] ?? worker?['id'];
    if (requestedWorkerId != null &&
        !availableWorkers.any((w) => w['id'] == requestedWorkerId)) {
      final archived = _allWorkers
          .where((w) => w['id'] == requestedWorkerId)
          .firstOrNull;
      if (archived != null) availableWorkers.add(archived);
    }
    final result = await Navigator.of(context).push<Map<String, Object?>>(
      MaterialPageRoute(
        builder: (_) => EntryEditorPage(
          workers: availableWorkers,
          initialWorker: worker,
          entry: entry,
          subjectDailyRate: _number(_activeSubject?['daily_rate']),
          subjectKgRate: _number(_activeSubject?['kg_rate']),
          subjectCrateRate: _number(_activeSubject?['crate_rate']),
          paymentLimits: {
            for (final availableWorker in availableWorkers)
              '${availableWorker['id']}': _balance('${availableWorker['id']}'),
          },
        ),
      ),
    );
    if (result != null) await _saveEntry(result);
  }

  Future<void> _deleteEntry(Map<String, Object?> entry) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('ही नोंद काढून टाकायची?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('नको'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('काढा'),
          ),
        ],
      ),
    );
    if (yes == true) {
      await FirestoreLedgerStore.instance.deleteEntry(entry);
      await _reload();
      _sync();
    }
  }

  Future<void> _recordWorkerPayment(
    Map<String, Object?> worker, {
    required bool throughSomeone,
  }) async {
    final payment = await showDialog<Map<String, Object?>>(
      context: context,
      builder: (_) => WorkerPaymentDialog(
        workerName: '${worker['name']}',
        due: _balance('${worker['id']}'),
        throughSomeone: throughSomeone,
      ),
    );
    if (payment == null) return;
    final amount = _number(payment['amount']);
    final throughName = '${payment['person'] ?? ''}';
    final now = DateTime.now();
    final timestamp = now.toUtc().toIso8601String();
    final workerName = '${worker['name']}';
    final title = throughSomeone
        ? '$workerName यांचे पैसे $throughName यांच्या मार्फत दिले'
        : '$workerName यांना पैसे दिले';
    await _saveEntry({
      'id': _uuid.v4(),
      'worker_id': worker['id'],
      'kind': 'payment',
      'date':
          '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}',
      'title': title,
      'quantity': 0.0,
      'unit_rate': 0.0,
      'amount': amount,
      'bag_weights': '[]',
      'note': '',
      'created_at': timestamp,
      'updated_at': timestamp,
      'deleted': 0,
    });
  }

  Future<void> _showWorkerPaymentOptions(Map<String, Object?> worker) async {
    final choice = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.person_outline, color: _green),
              title: const Text('या कामगाराला पैसे दिले'),
              subtitle: Text('${worker['name']} यांना थेट पैसे नोंदवा'),
              onTap: () => Navigator.pop(sheetContext, 'direct'),
            ),
            ListTile(
              leading: const Icon(Icons.people_outline, color: _green),
              title: const Text('दुसऱ्याच्या मार्फत पैसे दिले'),
              subtitle: const Text('मध्यस्थाचे नाव नोंदवा'),
              onTap: () => Navigator.pop(sheetContext, 'through'),
            ),
          ],
        ),
      ),
    );
    if (choice != null && mounted) {
      await _recordWorkerPayment(worker, throughSomeone: choice == 'through');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: _showSubjectDetails || _showPayday
            ? IconButton(
                tooltip: 'विषयांकडे परत',
                onPressed: () => setState(() {
                  _showSubjectDetails = false;
                  _showPayday = false;
                }),
                icon: const Icon(Icons.arrow_back),
              )
            : null,
        title: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF397653), Color(0xFF234B38)],
                ),
                borderRadius: BorderRadius.circular(14),
                boxShadow: [
                  BoxShadow(
                    color: _green.withValues(alpha: .16),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: const Icon(
                Icons.agriculture_rounded,
                color: Colors.white,
                size: 20,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                _showPayday
                    ? 'पैसे देण्याचा दिवस'
                    : _showSubjectDetails
                    ? '${_activeSubject?['name'] ?? 'विषय'}'
                    : 'विषय',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'बॅकअप',
            onPressed: _showSync,
            icon: Icon(
              CloudSync.instance.user == null
                  ? Icons.cloud_off_outlined
                  : Icons.cloud_done_outlined,
            ),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: Column(
        children: [
          if (_pendingWritesCount > 0 || _loadError != null)
            Material(
              color: _loadError != null
                  ? const Color(0xFFFFE9E5)
                  : const Color(0xFFFFF2D8),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 10,
                ),
                child: Row(
                  children: [
                    Icon(
                      _loadError != null
                          ? Icons.cloud_off_rounded
                          : Icons.cloud_upload_outlined,
                      color: _loadError != null ? Colors.red.shade700 : _green,
                      size: 19,
                    ),
                    const SizedBox(width: 9),
                    Expanded(
                      child: Text(
                        _loadError ??
                            (_pendingEntryCount > 0
                                ? '$_pendingEntryCount नोंदी ऑनलाइन जाणे बाकी आहेत'
                                : '$_pendingWritesCount records ऑनलाइन जाणे बाकी आहेत'),
                        style: TextStyle(
                          color: _loadError != null
                              ? Colors.red.shade800
                              : _ink,
                          fontSize: 13,
                        ),
                      ),
                    ),
                    if (_loadError == null)
                      TextButton(onPressed: _sync, child: const Text('सिंक')),
                  ],
                ),
              ),
            ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator(color: _green))
                : AnimatedSwitcher(
                    duration: const Duration(milliseconds: 280),
                    switchInCurve: Curves.easeOutCubic,
                    switchOutCurve: Curves.easeInCubic,
                    transitionBuilder: (child, animation) => FadeTransition(
                      opacity: animation,
                      child: SlideTransition(
                        position: Tween<Offset>(
                          begin: const Offset(0, .025),
                          end: Offset.zero,
                        ).animate(animation),
                        child: child,
                      ),
                    ),
                    child: KeyedSubtree(
                      key: ValueKey(
                        _showPayday
                            ? 'payday'
                            : _showSubjectDetails
                            ? 'subject-workers'
                            : 'subjects',
                      ),
                      child: _showPayday
                          ? _paydayPage()
                          : _showSubjectDetails
                          ? _subjectWorkersPage()
                          : _subjectPage(),
                    ),
                  ),
          ),
        ],
      ),
      floatingActionButton: _showPayday
          ? null
          : _showSubjectDetails
          ? FloatingActionButton.extended(
              onPressed: _addWorker,
              icon: const Icon(Icons.person_add_alt_1),
              label: Text(
                _workers.isEmpty ? 'कामगार जोडा' : 'आणखी कामगार जोडा',
              ),
            )
          : FloatingActionButton.extended(
              onPressed: _addSubject,
              icon: const Icon(Icons.create_new_folder_outlined),
              label: const Text('विषय जोडा'),
            ),
    );
  }

  Map<String, Object?>? get _activeSubject =>
      _subjects.where((s) => s['id'] == _subjectId).firstOrNull;

  Widget _subjectPage() => ListView(
    physics: const BouncingScrollPhysics(
      parent: AlwaysScrollableScrollPhysics(),
    ),
    padding: const EdgeInsets.fromLTRB(18, 12, 18, 112),
    children: [
      Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF234B38), Color(0xFF347553)],
          ),
          borderRadius: BorderRadius.circular(28),
          boxShadow: [
            BoxShadow(
              color: _green.withValues(alpha: .18),
              blurRadius: 22,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Stack(
          children: [
            Positioned(
              right: -24,
              top: -35,
              child: Container(
                width: 150,
                height: 150,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: .055),
                ),
              ),
            ),
            Positioned(
              right: 35,
              bottom: -65,
              child: Container(
                width: 130,
                height: 130,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: .045),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 22, 18, 22),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: .13),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: const Text(
                            'शेतीच्या कामाचा हिशोब',
                            style: TextStyle(
                              color: Color(0xFFDCEBDD),
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        const Text(
                          'प्रत्येक कामाचा\nवेगळा हिशोब',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 24,
                            height: 1.15,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'विषय निवडा किंवा नवीन विषय जोडा.',
                          style: TextStyle(color: Colors.white70, fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    width: 58,
                    height: 58,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: .12),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: .12),
                      ),
                    ),
                    child: const Icon(
                      Icons.agriculture_outlined,
                      color: Color(0xFFE5F2E5),
                      size: 30,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 24),
      Row(
        children: [
          const Expanded(
            child: Text(
              'तुमचे विषय',
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w900,
                color: _ink,
              ),
            ),
          ),
          if (_subjects.isNotEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
              decoration: BoxDecoration(
                color: _mint,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                '${_subjects.length} विषय',
                style: const TextStyle(
                  color: _green,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
        ],
      ),
      const SizedBox(height: 11),
      if (_subjects.isEmpty)
        _emptyCard(
          'पहिला विषय जोडा',
          'उदा. माल भराई, टोमॅटो तोडणी किंवा तुमच्या कामाचे नाव.',
          Icons.create_new_folder_outlined,
          _addSubject,
        )
      else
        ..._subjects.map((subject) {
          final people = _allWorkers
              .where(
                (w) =>
                    w['subject_id'] == subject['id'] &&
                    _number(w['deleted']) == 0,
              )
              .toList();
          final allWorkersPaid =
              people.isNotEmpty &&
              people.every((person) {
                final personEntries = _allEntries
                    .where((entry) => entry['worker_id'] == person['id'])
                    .toList();
                final earned = personEntries
                    .where((entry) => _isEarned('${entry['kind']}'))
                    .fold<double>(
                      0,
                      (sum, entry) => sum + _number(entry['amount']),
                    );
                final paid = personEntries
                    .where((entry) => entry['kind'] == 'payment')
                    .fold<double>(
                      0,
                      (sum, entry) => sum + _number(entry['amount']),
                    );
                final balance = personEntries.fold<double>(
                  0,
                  (sum, entry) =>
                      sum +
                      (_isEarned('${entry['kind']}')
                          ? _number(entry['amount'])
                          : -_number(entry['amount'])),
                );
                return earned > 0 && paid > 0 && balance <= 0;
              });
          final wageModeLabel = _modeName('${subject['wage_mode'] ?? 'daily'}');
          final rateLabel = subject['wage_mode'] == 'weight'
              ? '₹${_formatWeight(_number(subject['kg_rate']))}/kg'
              : subject['wage_mode'] == 'crate'
              ? '₹${_formatWeight(_number(subject['crate_rate']))}/कॅरेट'
              : '₹${_formatWeight(_number(subject['daily_rate']))}/दिवस';
          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: _line),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF1E3528).withValues(alpha: .045),
                  blurRadius: 14,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: Material(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(22),
              child: InkWell(
                borderRadius: BorderRadius.circular(22),
                onTap: () async {
                  setState(() {
                    _subjectId = '${subject['id']}';
                    _showSubjectDetails = true;
                  });
                  await _reload();
                },
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(15, 15, 8, 15),
                  child: Row(
                    children: [
                      Container(
                        width: 50,
                        height: 50,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFFE8F2EA), Color(0xFFDDEBDD)],
                          ),
                          borderRadius: BorderRadius.circular(17),
                        ),
                        child: const Icon(
                          Icons.folder_open_rounded,
                          color: _green,
                          size: 25,
                        ),
                      ),
                      const SizedBox(width: 13),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${subject['name']}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.w900,
                                color: _ink,
                                fontSize: 16,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Row(
                              children: [
                                const Icon(
                                  Icons.schedule_rounded,
                                  size: 13,
                                  color: Colors.black45,
                                ),
                                const SizedBox(width: 4),
                                Expanded(
                                  child: Text(
                                    'तयार: ${_timestampLabel(subject['created_at'])}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Colors.black54,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 7,
                              runSpacing: 6,
                              children: [
                                _softTag(
                                  Icons.groups_2_outlined,
                                  '${people.length} कामगार',
                                ),
                                _softTag(
                                  Icons.payments_outlined,
                                  wageModeLabel,
                                ),
                                _softTag(Icons.sell_outlined, rateLabel),
                              ],
                            ),
                          ],
                        ),
                      ),
                      PopupMenuButton<String>(
                        tooltip: 'विषय बदला',
                        onSelected: (value) async {
                          if (value == 'edit') await _editSubject(subject);
                        },
                        itemBuilder: (_) => const [
                          PopupMenuItem(
                            value: 'edit',
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.edit_outlined, size: 19),
                                SizedBox(width: 10),
                                Text('विषय बदला'),
                              ],
                            ),
                          ),
                        ],
                      ),
                      IconButton.filledTonal(
                        tooltip: allWorkersPaid
                            ? 'सगळ्यांचे पैसे दिले'
                            : 'पैसे देण्याचा दिवस',
                        style: IconButton.styleFrom(
                          backgroundColor: allWorkersPaid ? _green : _mint,
                          foregroundColor: allWorkersPaid
                              ? Colors.white
                              : _green,
                          minimumSize: const Size(42, 42),
                        ),
                        onPressed: () async {
                          setState(() {
                            _subjectId = '${subject['id']}';
                            _showSubjectDetails = false;
                            _showPayday = true;
                          });
                          await _reload();
                        },
                        icon: Icon(
                          allWorkersPaid
                              ? Icons.check_circle_rounded
                              : Icons.currency_rupee_rounded,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        }),
    ],
  );

  Widget _softTag(IconData icon, String label) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
    decoration: BoxDecoration(
      color: const Color(0xFFF3F6F2),
      borderRadius: BorderRadius.circular(18),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13, color: _green),
        const SizedBox(width: 5),
        Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            color: _ink,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    ),
  );

  Widget _paydayPage() {
    final isWeightSubject = _activeSubject?['wage_mode'] == 'weight';
    final isCrateSubject = _activeSubject?['wage_mode'] == 'crate';
    final totalWeight = <String, double>{'bags': 0, 'kg': 0, 'amount': 0};
    var totalCrates = 0.0;
    var totalEarned = 0.0;
    var totalDue = 0.0;
    for (final worker in _workers) {
      final workerEntries = _entries
          .where((entry) => entry['worker_id'] == worker['id'])
          .toList();
      final weightTotals = _weightTotals(
        workerEntries.where(
          (entry) => entry['kind'] == 'weight' || entry['kind'] == 'cotton',
        ),
      );
      totalWeight['bags'] = totalWeight['bags']! + weightTotals['bags']!;
      totalWeight['kg'] = totalWeight['kg']! + weightTotals['kg']!;
      totalWeight['amount'] = totalWeight['amount']! + weightTotals['amount']!;
      totalCrates += workerEntries
          .where((entry) => entry['kind'] == 'crate')
          .fold<double>(0, (sum, entry) => sum + _number(entry['quantity']));
      totalEarned += workerEntries
          .where((entry) => _isEarned('${entry['kind']}'))
          .fold<double>(0, (sum, entry) => sum + _number(entry['amount']));
      final balance = _balance('${worker['id']}');
      if (balance > 0) totalDue += balance;
    }
    return RefreshIndicator(
      onRefresh: () async {
        await _reload();
        await _sync();
      },
      child: ListView(
        physics: const BouncingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        ),
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 112),
        children: [
          Text(
            '${_activeSubject?['name'] ?? 'विषय'} · ${_workers.length} कामगार',
            style: const TextStyle(color: Colors.black54),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF1E3D2D), Color(0xFF397653)],
              ),
              borderRadius: BorderRadius.circular(26),
              boxShadow: [
                BoxShadow(
                  color: _green.withValues(alpha: .2),
                  blurRadius: 22,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        isWeightSubject
                            ? 'एकूण वजन नोंदी: ${totalWeight['bags']!.toInt()} · ${_formatWeight(totalWeight['kg']!)} kg'
                            : isCrateSubject
                            ? 'एकूण कॅरेट: ${_formatWeight(totalCrates)}'
                            : 'या विषयाची मजुरी',
                        style: const TextStyle(
                          color: Color(0xFFDCEBDD),
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: .13),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.account_balance_wallet_outlined,
                        color: Colors.white,
                        size: 19,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 13),
                Text(
                  _rupees(totalEarned),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 34,
                    height: 1,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -.5,
                  ),
                ),
                const SizedBox(height: 7),
                const Text(
                  'एकूण मजुरी',
                  style: TextStyle(color: Colors.white70, fontSize: 13),
                ),
                const SizedBox(height: 17),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 13,
                    vertical: 11,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: .12),
                    borderRadius: BorderRadius.circular(15),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: .1),
                    ),
                  ),
                  child: totalDue <= 0 && totalEarned > 0
                      ? const Row(
                          children: [
                            Icon(
                              Icons.check_circle,
                              color: Color(0xFFA7E3B4),
                              size: 20,
                            ),
                            SizedBox(width: 8),
                            Text(
                              'सगळ्यांचे पैसे दिले',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                                fontSize: 15,
                              ),
                            ),
                          ],
                        )
                      : Row(
                          children: [
                            const Icon(
                              Icons.payments_outlined,
                              color: _gold,
                              size: 19,
                            ),
                            const SizedBox(width: 8),
                            const Expanded(
                              child: Text(
                                'आता द्यायची बाकी',
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                            Text(
                              _rupees(totalDue),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ],
                        ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'कामगारनिहाय हिशोब',
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w900,
                    color: _ink,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: _mint,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '${_workers.length} कामगार',
                  style: const TextStyle(
                    color: _green,
                    fontWeight: FontWeight.w800,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 11),
          if (_workers.isEmpty)
            _emptyCard(
              'या विषयात कामगार नाहीत',
              'कामगार जोडल्यावर त्यांचा पैसे देण्याचा हिशोब इथे दिसेल.',
              Icons.groups_outlined,
              _addWorker,
            )
          else
            ..._workers.map((worker) {
              final workerEntries = _entries
                  .where((entry) => entry['worker_id'] == worker['id'])
                  .toList();
              final weights = _weightTotals(
                workerEntries.where(
                  (entry) =>
                      entry['kind'] == 'weight' || entry['kind'] == 'cotton',
                ),
              );
              final earned = workerEntries
                  .where((entry) => _isEarned('${entry['kind']}'))
                  .fold<double>(
                    0,
                    (sum, entry) => sum + _number(entry['amount']),
                  );
              final due = _balance('${worker['id']}');
              final paymentEntries = workerEntries
                  .where((entry) => entry['kind'] == 'payment')
                  .toList();
              final paid = paymentEntries.fold<double>(
                0,
                (sum, entry) => sum + _number(entry['amount']),
              );
              DateTime? lastPaymentAt;
              for (final paymentEntry in paymentEntries) {
                final paymentAt = DateTime.tryParse(
                  '${paymentEntry['created_at'] ?? ''}',
                );
                if (paymentAt != null &&
                    (lastPaymentAt == null ||
                        paymentAt.isAfter(lastPaymentAt))) {
                  lastPaymentAt = paymentAt;
                }
              }
              final attendance = workerEntries
                  .where((entry) => entry['kind'] == 'attendance')
                  .fold<double>(
                    0,
                    (sum, entry) => sum + _number(entry['quantity']),
                  );
              final crates = workerEntries
                  .where((entry) => entry['kind'] == 'crate')
                  .fold<double>(
                    0,
                    (sum, entry) => sum + _number(entry['quantity']),
                  );
              return Container(
                margin: const EdgeInsets.only(bottom: 11),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(21),
                  border: Border.all(color: _line),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF20362B).withValues(alpha: .045),
                      blurRadius: 14,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: Material(
                  color: Colors.transparent,
                  borderRadius: BorderRadius.circular(21),
                  child: ListTile(
                    onTap: () =>
                        _openWorkerLedger(worker, allowAddEntries: false),
                    leading: Container(
                      width: 45,
                      height: 45,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFFEAF3EA), Color(0xFFDCEBDD)],
                        ),
                        borderRadius: BorderRadius.circular(15),
                      ),
                      child: Text(
                        _initial('${worker['name']}'),
                        style: const TextStyle(
                          color: _green,
                          fontWeight: FontWeight.w900,
                          fontSize: 16,
                        ),
                      ),
                    ),
                    title: Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${worker['name']}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              color: _ink,
                            ),
                          ),
                        ),
                        IconButton.filledTonal(
                          tooltip: 'या कामगाराला पैसे द्या',
                          style: IconButton.styleFrom(
                            backgroundColor: _mint,
                            foregroundColor: _green,
                            minimumSize: const Size(40, 40),
                          ),
                          onPressed: () => _showWorkerPaymentOptions(worker),
                          icon: const Icon(Icons.currency_rupee_rounded),
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints.tightFor(
                            width: 40,
                            height: 40,
                          ),
                        ),
                      ],
                    ),
                    subtitle: Text(
                      [
                        isWeightSubject
                            ? 'वजन नोंदी: ${weights['bags']!.toInt()} · एकूण वजन: ${_formatWeight(weights['kg']!)} kg\nएकूण मजुरी: ${_rupees(weights['amount']!)}'
                            : isCrateSubject
                            ? 'कॅरेट: ${_formatWeight(crates)} · एकूण मजुरी: ${_rupees(workerEntries.where((entry) => entry['kind'] == 'crate').fold<double>(0, (sum, entry) => sum + _number(entry['amount'])))}'
                            : 'कामाचे दिवस: ${_formatWeight(attendance)} · एकूण मजुरी: ${_rupees(earned)}',
                        if (lastPaymentAt != null)
                          'पैसे दिले: ${_timestampLabel(lastPaymentAt)}',
                      ].join('\n'),
                    ),
                    isThreeLine: true,
                    trailing: earned > 0 && due <= 0 && paid > 0
                        ? Column(
                            mainAxisSize: MainAxisSize.min,
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              const Icon(
                                Icons.check_circle,
                                color: _green,
                                size: 20,
                              ),
                              Text(
                                'दिले ${_rupees(paid)}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  color: _green,
                                  fontSize: 12,
                                  height: 1.1,
                                ),
                              ),
                              const Text(
                                'पूर्ण दिले',
                                style: TextStyle(
                                  fontSize: 10,
                                  height: 1.1,
                                  color: Colors.black54,
                                ),
                              ),
                            ],
                          )
                        : Column(
                            mainAxisSize: MainAxisSize.min,
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              if (due > 0)
                                Text(
                                  _rupees(due),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w900,
                                    color: _green,
                                    fontSize: 16,
                                    height: 1.1,
                                  ),
                                )
                              else
                                const Text(
                                  '—',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w900,
                                    color: Colors.black45,
                                    fontSize: 16,
                                    height: 1.1,
                                  ),
                                ),
                              Text(
                                due > 0 ? 'देय बाकी' : 'बाकी नाही',
                                style: const TextStyle(
                                  fontSize: 10,
                                  height: 1.1,
                                  color: Colors.black54,
                                ),
                              ),
                            ],
                          ),
                  ),
                ),
              );
            }),
          const SizedBox(height: 8),
          const Text(
            'नावावर टिचकी दिल्यास त्याच्या किलोच्या नोंदी बदलू शकता. रुपये चिन्हावर टिचकी देऊन पैसे देण्याची नोंद करा.',
            style: TextStyle(color: Colors.black54, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _subjectWorkersPage() => RefreshIndicator(
    onRefresh: () async {
      await _reload();
      await _sync();
    },
    child: ListView(
      physics: const BouncingScrollPhysics(
        parent: AlwaysScrollableScrollPhysics(),
      ),
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 112),
      children: [
        Container(
          padding: const EdgeInsets.all(17),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(23),
            border: Border.all(color: _line),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF20362B).withValues(alpha: .04),
                blurRadius: 13,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 47,
                height: 47,
                decoration: BoxDecoration(
                  color: _mint,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(
                  Icons.groups_2_rounded,
                  color: _green,
                  size: 25,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'कामगारांचा हिशोब',
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        color: _ink,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${_modeName('${_activeSubject?['wage_mode'] ?? 'daily'}')} · ${_workers.length} कामगार',
                      style: const TextStyle(
                        color: Colors.black54,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.swipe_rounded,
                color: Color(0xFFA5B1A7),
                size: 20,
              ),
            ],
          ),
        ),
        const SizedBox(height: 17),
        if (_workers.isEmpty)
          _emptyCard(
            'पहिला कामगार जोडा',
            'या विषयात कामगारांची नावे जोडा आणि त्यांचा हिशोब सुरू करा.',
            Icons.person_add_alt_1,
            _addWorker,
          )
        else
          ..._workers.map((worker) => _workerCard(worker)),
        const SizedBox(height: 8),
        _syncHint(),
      ],
    ),
  );

  Widget _workerCard(Map<String, Object?> worker) {
    final balance = _balance('${worker['id']}');
    final isWeightWorker =
        worker['wage_mode'] == 'weight' || worker['wage_mode'] == 'cotton';
    final isCrateWorker = worker['wage_mode'] == 'crate';
    final workerEntries = _entries
        .where((e) => e['worker_id'] == worker['id'])
        .toList();
    final weightTotals = _weightTotals(
      workerEntries.where(
        (e) => e['kind'] == 'weight' || e['kind'] == 'cotton',
      ),
    );
    final crates = workerEntries
        .where((e) => e['kind'] == 'crate')
        .fold<double>(0, (sum, e) => sum + _number(e['quantity']));
    final cratePay = workerEntries
        .where((e) => e['kind'] == 'crate')
        .fold<double>(0, (sum, e) => sum + _number(e['amount']));
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: _line),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF20362B).withValues(alpha: .045),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(22),
        child: InkWell(
          onTap: () => _openWorkerLedger(worker),
          borderRadius: BorderRadius.circular(22),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(15, 14, 8, 14),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xFFEAF3EA), Color(0xFFD8E9DB)],
                    ),
                    borderRadius: BorderRadius.circular(17),
                  ),
                  child: Text(
                    _initial('${worker['name']}'),
                    style: const TextStyle(
                      color: _green,
                      fontWeight: FontWeight.w900,
                      fontSize: 17,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${worker['name']}',
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          color: _ink,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        isWeightWorker
                            ? 'वजन नोंदी: ${weightTotals['bags']!.toInt()} · एकूण ${_formatWeight(weightTotals['kg']!)} kg\nएकूण मजुरी: ${_rupees(weightTotals['amount']!)}'
                            : isCrateWorker
                            ? 'कॅरेट: ${_formatWeight(crates)} · एकूण मजुरी: ${_rupees(cratePay)}'
                            : _modeName('${worker['wage_mode']}'),
                        style: TextStyle(
                          fontSize: isWeightWorker || isCrateWorker ? 14 : 12,
                          color: Colors.black54,
                          fontWeight: isWeightWorker || isCrateWorker
                              ? FontWeight.w600
                              : FontWeight.normal,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 11,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: balance > 0 ? _mint : const Color(0xFFF3F5F2),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        _rupees(balance),
                        style: TextStyle(
                          fontWeight: FontWeight.w900,
                          color: balance > 0 ? _green : Colors.black54,
                          fontSize: 15,
                        ),
                      ),
                      const Text(
                        'बाकी',
                        style: TextStyle(fontSize: 10, color: Colors.black45),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'पर्याय',
                  onPressed: () => _workerActions(worker),
                  icon: const Icon(
                    Icons.more_vert_rounded,
                    color: Color(0xFF77847A),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _emptyCard(
    String title,
    String subtitle,
    IconData icon,
    VoidCallback onTap,
  ) => Container(
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(25),
      border: Border.all(color: _line),
      boxShadow: [
        BoxShadow(
          color: const Color(0xFF20362B).withValues(alpha: .045),
          blurRadius: 16,
          offset: const Offset(0, 6),
        ),
      ],
    ),
    child: Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(25),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(25),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 27, 24, 24),
          child: Column(
            children: [
              Container(
                width: 66,
                height: 66,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFFEAF3EA), Color(0xFFDCEBDD)],
                  ),
                  borderRadius: BorderRadius.circular(22),
                ),
                child: Icon(icon, size: 31, color: _green),
              ),
              const SizedBox(height: 15),
              Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 17,
                  color: _ink,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                subtitle,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Color(0xFF69766D),
                  height: 1.4,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 17),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: _mint,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'सुरू करा',
                      style: TextStyle(
                        color: _green,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    SizedBox(width: 6),
                    Icon(Icons.arrow_forward_rounded, size: 17, color: _green),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );

  Widget _syncHint() {
    final sync = CloudSync.instance;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: _line),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Container(
            width: 37,
            height: 37,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: _mint,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              sync.user == null
                  ? Icons.phone_android_rounded
                  : Icons.cloud_done_outlined,
              color: _green,
              size: 20,
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Text(
              _pendingWritesCount > 0
                  ? '$_pendingWritesCount नोंदी ऑनलाइन जाणे बाकी आहे. इंटरनेट मिळाल्यावर आपोआप सिंक होतील.'
                  : sync.status,
              style: const TextStyle(fontSize: 12, color: _ink, height: 1.35),
            ),
          ),
          if (_pendingWritesCount > 0)
            IconButton(
              onPressed: _sync,
              icon: const Icon(Icons.sync_rounded, color: _green),
            ),
        ],
      ),
    );
  }

  Future<void> _showSync() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => BackupExportPage(
          subjects: FirestoreLedgerStore.instance.subjects(
            includeDeleted: true,
          ),
          workers: FirestoreLedgerStore.instance.workers(includeDeleted: true),
          entries: FirestoreLedgerStore.instance.entries(includeDeleted: true),
          onSynced: _sync,
        ),
      ),
    );
    if (mounted) setState(() {});
  }
}

class WorkerPaymentDialog extends StatefulWidget {
  const WorkerPaymentDialog({
    super.key,
    required this.workerName,
    required this.due,
    required this.throughSomeone,
  });

  final String workerName;
  final double due;
  final bool throughSomeone;

  @override
  State<WorkerPaymentDialog> createState() => _WorkerPaymentDialogState();
}

class _WorkerPaymentDialogState extends State<WorkerPaymentDialog> {
  late final TextEditingController _amount;
  late final TextEditingController _person;
  String? _error;

  @override
  void initState() {
    super.initState();
    _amount = TextEditingController(
      text: widget.due > 0 ? _formatWeight(widget.due) : '',
    );
    _person = TextEditingController();
  }

  @override
  void dispose() {
    _amount.dispose();
    _person.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(
      widget.throughSomeone ? 'दुसऱ्यामार्फत पैसे दिले' : 'कामगाराला पैसे दिले',
    ),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: Text(
            '${widget.workerName} · बाकी ${_rupees(widget.due)}',
            style: const TextStyle(color: _green, fontWeight: FontWeight.w700),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _amount,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [_numberInput],
          decoration: const InputDecoration(
            labelText: 'दिलेली रक्कम (₹)',
            prefixText: '₹ ',
          ),
        ),
        if (widget.throughSomeone) ...[
          const SizedBox(height: 10),
          TextField(
            controller: _person,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              labelText: 'कोणाच्या मार्फत दिले? *',
              hintText: 'नाव लिहा',
            ),
          ),
        ],
        if (_error != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(_error!, style: const TextStyle(color: Colors.red)),
          ),
      ],
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('रद्द करा'),
      ),
      FilledButton(onPressed: _save, child: const Text('पैसे दिले जतन करा')),
    ],
  );

  void _save() {
    final amount = _parse(_amount.text);
    if (amount <= 0) {
      setState(() => _error = 'दिलेली रक्कम टाका.');
      return;
    }
    if (amount > widget.due + 0.000001) {
      setState(
        () => _error =
            'बाकी रक्कमेपेक्षा जास्त देता येणार नाही (${_rupees(widget.due)}).',
      );
      return;
    }
    if (widget.throughSomeone && _person.text.trim().isEmpty) {
      setState(() => _error = 'ज्यांच्या मार्फत दिले त्यांचे नाव टाका.');
      return;
    }
    Navigator.pop(context, {
      'amount': _parse(_amount.text),
      'person': _person.text.trim(),
    });
  }
}

class WorkerLedgerPage extends StatelessWidget {
  const WorkerLedgerPage({
    super.key,
    required this.worker,
    required this.entries,
    required this.balance,
    this.allowAddEntries = true,
  });
  final Map<String, Object?> worker;
  final List<Map<String, Object?>> entries;
  final double balance;
  final bool allowAddEntries;

  @override
  Widget build(BuildContext context) {
    final isWeightWorker =
        worker['wage_mode'] == 'weight' || worker['wage_mode'] == 'cotton';
    final isCrateWorker = worker['wage_mode'] == 'crate';
    final weightEntries = entries
        .where(
          (entry) => entry['kind'] == 'weight' || entry['kind'] == 'cotton',
        )
        .toList();
    final totals = _weightTotals(weightEntries);
    final crateEntries = entries
        .where((entry) => entry['kind'] == 'crate')
        .toList();
    final crateCount = crateEntries.length.toDouble();
    final cratePay = crateEntries.fold<double>(
      0,
      (sum, entry) => sum + _number(entry['amount']),
    );
    final bagStarts = <String, int>{};
    var nextBagNumber = 1;
    for (final entry in entries) {
      if (entry['kind'] == 'weight' || entry['kind'] == 'cotton') {
        bagStarts['${entry['id']}'] = nextBagNumber;
        nextBagNumber += _entryBagWeights(entry).length;
      }
    }
    final cratesInOrder = List<Map<String, Object?>>.from(crateEntries)
      ..sort((a, b) {
        final dateOrder = '${a['date']}'.compareTo('${b['date']}');
        if (dateOrder != 0) return dateOrder;
        final createdOrder = '${a['created_at']}'.compareTo(
          '${b['created_at']}',
        );
        if (createdOrder != 0) return createdOrder;
        return '${a['id']}'.compareTo('${b['id']}');
      });
    final crateNumbers = <String, int>{
      for (var index = 0; index < cratesInOrder.length; index++)
        '${cratesInOrder[index]['id']}': index + 1,
    };
    return Scaffold(
      backgroundColor: _paper,
      appBar: AppBar(title: const Text('कामगाराचा हिशोब')),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 2, 14, 14),
              child: Row(
                children: [
                  CircleAvatar(
                    backgroundColor: const Color(0xFFE7EEE7),
                    foregroundColor: _green,
                    child: Text(_initial('${worker['name']}')),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${worker['name']}',
                          style: const TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.w800,
                            color: _ink,
                          ),
                        ),
                        Text(
                          'एकूण बाकी: ${_rupees(balance)}',
                          style: const TextStyle(
                            color: _green,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            if (isWeightWorker || isCrateWorker)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE8EEE7),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    runSpacing: 8,
                    children: isWeightWorker
                        ? [
                            _ledgerTotal(
                              'वजन नोंदी',
                              '${totals['bags']!.toInt()}',
                            ),
                            _ledgerTotal(
                              'एकूण किलो',
                              '${_formatWeight(totals['kg']!)} kg',
                              prominent: true,
                            ),
                            _ledgerTotal(
                              'एकूण मजुरी',
                              _rupees(totals['amount']!),
                            ),
                          ]
                        : [
                            _ledgerTotal(
                              'एकूण कॅरेट',
                              _formatWeight(crateCount),
                              prominent: true,
                            ),
                            _ledgerTotal('एकूण मजुरी', _rupees(cratePay)),
                          ],
                  ),
                ),
              ),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 20),
              child: Text(
                'या कामगाराच्या नोंदी',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 16,
                  color: _ink,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: entries.isEmpty
                  ? const Center(
                      child: Text(
                        'अजून नोंद नाही.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.black54),
                      ),
                    )
                  : ListView.builder(
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(14, 4, 14, 12),
                      itemCount: entries.length,
                      itemBuilder: (context, index) {
                        final entry = entries[index];
                        final isWeight =
                            entry['kind'] == 'weight' ||
                            entry['kind'] == 'cotton';
                        final isCrate = entry['kind'] == 'crate';
                        final earned = _isEarned('${entry['kind']}');
                        final bags = _entryBagWeights(entry);
                        final firstBagNumber = bagStarts['${entry['id']}'] ?? 1;
                        final date = DateTime.tryParse('${entry['date']}');
                        final paymentAt = DateTime.tryParse(
                          '${entry['created_at'] ?? ''}',
                        );
                        return Card(
                          elevation: 0,
                          color: Colors.white,
                          margin: const EdgeInsets.only(bottom: 9),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(16),
                            onTap: () =>
                                Navigator.pop(context, 'edit:${entry['id']}'),
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  if (isWeight && bags.isNotEmpty)
                                    Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Expanded(
                                          child: Wrap(
                                            alignment: WrapAlignment.start,
                                            spacing: 6,
                                            runSpacing: 6,
                                            children: [
                                              for (
                                                var i = 0;
                                                i < bags.length;
                                                i++
                                              )
                                                Chip(
                                                  visualDensity:
                                                      VisualDensity.compact,
                                                  side: BorderSide.none,
                                                  backgroundColor: const Color(
                                                    0xFFE8EEE7,
                                                  ),
                                                  padding:
                                                      const EdgeInsets.symmetric(
                                                        horizontal: 10,
                                                        vertical: 5,
                                                      ),
                                                  label: Text.rich(
                                                    TextSpan(
                                                      children: [
                                                        TextSpan(
                                                          text:
                                                              '${firstBagNumber + i}  ·  ',
                                                          style:
                                                              const TextStyle(
                                                                fontSize: 14,
                                                                color: _ink,
                                                                fontWeight:
                                                                    FontWeight
                                                                        .w700,
                                                              ),
                                                        ),
                                                        TextSpan(
                                                          text:
                                                              '${_formatWeight(bags[i])} kg',
                                                          style:
                                                              const TextStyle(
                                                                fontSize: 18,
                                                                color: _ink,
                                                                fontWeight:
                                                                    FontWeight
                                                                        .w900,
                                                              ),
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                                ),
                                            ],
                                          ),
                                        ),
                                        _entryMenu(context, entry),
                                      ],
                                    )
                                  else
                                    Row(
                                      children: [
                                        Icon(
                                          _entryIcon('${entry['kind']}'),
                                          color: earned
                                              ? _green
                                              : Colors.deepOrange.shade700,
                                          size: 19,
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Text(
                                            '${entry['title']}',
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w800,
                                              color: _ink,
                                            ),
                                          ),
                                        ),
                                        if (!isWeight && !isCrate)
                                          Text(
                                            '${earned ? '+' : '−'}${_rupees(_number(entry['amount']))}',
                                            style: TextStyle(
                                              fontWeight: FontWeight.w800,
                                              color: earned
                                                  ? _green
                                                  : Colors.deepOrange.shade700,
                                            ),
                                          ),
                                        _entryMenu(context, entry),
                                      ],
                                    ),
                                  if (!isWeight || bags.isEmpty)
                                    Padding(
                                      padding: const EdgeInsets.only(left: 27),
                                      child: Text(
                                        entry['kind'] == 'payment' &&
                                                paymentAt != null
                                            ? _timestampLabel(paymentAt)
                                            : date == null
                                            ? '${entry['date']}'
                                            : _longDate(date),
                                        style: const TextStyle(
                                          color: Colors.black54,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ),
                                  if (isCrate)
                                    Padding(
                                      padding: const EdgeInsets.only(
                                        left: 27,
                                        top: 8,
                                      ),
                                      child: Text(
                                        'कॅरेट क्रमांक: ${crateNumbers['${entry['id']}'] ?? 1}',
                                        style: const TextStyle(
                                          color: _green,
                                          fontSize: 17,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ),
                                  Padding(
                                    padding: const EdgeInsets.only(
                                      left: 27,
                                      top: 7,
                                    ),
                                    child: Row(
                                      children: [
                                        Icon(
                                          entry['hasPendingWrites'] == true
                                              ? Icons.cloud_upload_outlined
                                              : Icons.cloud_done_outlined,
                                          size: 14,
                                          color:
                                              entry['hasPendingWrites'] == true
                                              ? Colors.deepOrange
                                              : _green,
                                        ),
                                        const SizedBox(width: 5),
                                        Text(
                                          entry['hasPendingWrites'] == true
                                              ? 'बाकी आहे'
                                              : 'सिंक हो गया',
                                          style: TextStyle(
                                            fontSize: 11,
                                            color:
                                                entry['hasPendingWrites'] ==
                                                    true
                                                ? Colors.deepOrange
                                                : Colors.black45,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
            ),
            if (allowAddEntries)
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 6, 18, 12),
                child: SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: FilledButton.icon(
                    onPressed: () => Navigator.pop(
                      context,
                      isCrateWorker ? 'crate_plus_one' : 'add',
                    ),
                    icon: Icon(isCrateWorker ? Icons.add_rounded : Icons.add),
                    label: Text(
                      isCrateWorker ? '+1 कॅरेट जोडा' : 'या कामगाराची नोंद करा',
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _entryMenu(BuildContext context, Map<String, Object?> entry) =>
      PopupMenuButton<String>(
        onSelected: (action) =>
            Navigator.pop(context, '$action:${entry['id']}'),
        itemBuilder: (_) => const [
          PopupMenuItem(value: 'edit', child: Text('बदला')),
          PopupMenuItem(value: 'delete', child: Text('काढून टाका')),
        ],
      );

  Widget _ledgerTotal(String label, String value, {bool prominent = false}) =>
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(color: Colors.black54, fontSize: 11),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: TextStyle(
              color: _green,
              fontWeight: FontWeight.w800,
              fontSize: prominent ? 18 : 14,
            ),
          ),
        ],
      );
}

class WorkerDialog extends StatefulWidget {
  const WorkerDialog({
    super.key,
    required this.subjectId,
    required this.wageMode,
    required this.subjectDailyRate,
    required this.subjectKgRate,
    this.worker,
  });
  final String subjectId;
  final String wageMode;
  final double subjectDailyRate;
  final double subjectKgRate;
  final Map<String, Object?>? worker;
  @override
  State<WorkerDialog> createState() => _WorkerDialogState();
}

class EntryEditorPage extends StatelessWidget {
  const EntryEditorPage({
    super.key,
    required this.workers,
    required this.subjectDailyRate,
    required this.subjectKgRate,
    required this.subjectCrateRate,
    required this.paymentLimits,
    this.initialWorker,
    this.entry,
  });

  final List<Map<String, Object?>> workers;
  final double subjectDailyRate;
  final double subjectKgRate;
  final double subjectCrateRate;
  final Map<String, double> paymentLimits;
  final Map<String, Object?>? initialWorker;
  final Map<String, Object?>? entry;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: _paper,
    appBar: AppBar(title: Text(entry == null ? 'नवी नोंद' : 'नोंद बदला')),
    body: EntrySheet(
      workers: workers,
      subjectDailyRate: subjectDailyRate,
      subjectKgRate: subjectKgRate,
      subjectCrateRate: subjectCrateRate,
      paymentLimits: paymentLimits,
      initialWorker: initialWorker,
      entry: entry,
    ),
  );
}

class _WorkerDialogState extends State<WorkerDialog> {
  late final TextEditingController _name;

  @override
  void initState() {
    super.initState();
    final w = widget.worker;
    _name = TextEditingController(text: '${w?['name'] ?? ''}');
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.worker == null ? 'कामगाराचे नाव' : 'कामगाराची माहिती'),
    content: SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _name,
            autofocus: true,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(labelText: 'नाव *'),
          ),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('रद्द करा'),
      ),
      FilledButton(
        onPressed: () {
          if (_name.text.trim().isEmpty) return;
          final now = DateTime.now().toUtc().toIso8601String();
          Navigator.pop(context, {
            'id': widget.worker?['id'] ?? _uuid.v4(),
            'subject_id': widget.worker?['subject_id'] ?? widget.subjectId,
            'name': _name.text.trim(),
            'phone': widget.worker?['phone'] ?? '',
            'wage_mode': widget.wageMode,
            'daily_rate': widget.subjectDailyRate,
            'last_kg_rate': widget.subjectKgRate,
            'created_at': widget.worker?['created_at'] ?? now,
            'updated_at': now,
            'deleted': 0,
          });
        },
        child: const Text('जतन करा'),
      ),
    ],
  );
}

class EntrySheet extends StatefulWidget {
  const EntrySheet({
    super.key,
    required this.workers,
    required this.subjectDailyRate,
    required this.subjectKgRate,
    required this.subjectCrateRate,
    this.paymentLimits = const {},
    this.initialWorker,
    this.entry,
  });
  final List<Map<String, Object?>> workers;
  final double subjectDailyRate;
  final double subjectKgRate;
  final double subjectCrateRate;
  final Map<String, double> paymentLimits;
  final Map<String, Object?>? initialWorker;
  final Map<String, Object?>? entry;
  @override
  State<EntrySheet> createState() => _EntrySheetState();
}

class _EntrySheetState extends State<EntrySheet> {
  late String _workerId;
  late String _kind;
  late DateTime _date;
  late String _attendance;
  late final List<TextEditingController> _bags;
  late final TextEditingController _rate;
  late final TextEditingController _amount;
  late final TextEditingController _title;

  Map<String, Object?>? get _worker =>
      widget.workers.where((w) => w['id'] == _workerId).firstOrNull;
  List<double> get _bagValues => _bags
      .map((c) => (_parse(c.text) * 1000).round() / 1000)
      .where((v) => v > 0)
      .toList();
  double get _weightTotal =>
      _bagValues.fold<double>(0, (sum, weight) => sum + weight);
  double get _crateTotal => 1;
  double get _earnedAmount {
    final ratePaise = (_parse(_rate.text) * 100).round();
    if (_kind == 'weight') {
      final grams = (_weightTotal * 1000).round();
      return ((grams * ratePaise / 1000).round()) / 100;
    }
    if (_kind == 'crate') return (_crateTotal * ratePaise).round() / 100;
    if (_kind == 'attendance') {
      return (ratePaise * (_attendance == 'half' ? .5 : 1)).round() / 100;
    }
    return (_parse(_amount.text) * 100).round() / 100;
  }

  @override
  void initState() {
    super.initState();
    final e = widget.entry;
    _workerId =
        '${e?['worker_id'] ?? widget.initialWorker?['id'] ?? widget.workers.first['id']}';
    _kind = '${e?['kind'] ?? _defaultKind(_worker)}';
    _date = DateTime.tryParse('${e?['date'] ?? ''}') ?? DateTime.now();
    _attendance = _number(e?['quantity']) == .5 ? 'half' : 'full';
    List<double> oldBags = _bagWeights(e?['bag_weights']);
    if (oldBags.isEmpty &&
        (e?['kind'] == 'weight' || e?['kind'] == 'cotton') &&
        _number(e?['quantity']) > 0) {
      oldBags = [_number(e?['quantity'])];
    }
    _bags = oldBags.isEmpty
        ? [TextEditingController()]
        : oldBags
              .map(
                (weight) => TextEditingController(text: _formatWeight(weight)),
              )
              .toList();
    _rate = TextEditingController(
      text: e == null ? '${_rateForKind(_kind)}' : '${e['unit_rate']}',
    );
    _amount = TextEditingController(text: e == null ? '' : '${e['amount']}');
    _title = TextEditingController(text: e == null ? '' : '${e['title']}');
    for (final c in [..._bags, _rate, _amount]) {
      c.addListener(_changed);
    }
  }

  @override
  void dispose() {
    for (final c in _bags) {
      c.dispose();
    }
    _rate.dispose();
    _amount.dispose();
    _title.dispose();
    super.dispose();
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  double _rateForKind(String kind) {
    if (kind == 'weight') {
      return _number(_worker?['last_kg_rate']) > 0
          ? _number(_worker?['last_kg_rate'])
          : widget.subjectKgRate;
    }
    if (kind == 'crate') {
      return _number(_worker?['last_crate_rate']) > 0
          ? _number(_worker?['last_crate_rate'])
          : widget.subjectCrateRate;
    }
    final lastDayRate = _number(_worker?['daily_rate']);
    return lastDayRate > 0 ? lastDayRate : widget.subjectDailyRate;
  }

  void _changeKind(String kind) {
    setState(() {
      _kind = kind;
      if (kind == 'weight' && _bags.isEmpty) {
        _bags.add(TextEditingController()..addListener(_changed));
      }
      _rate.text = '${_rateForKind(kind)}';
      if (kind == 'work' || kind == 'advance' || kind == 'payment') {
        _amount.clear();
      }
    });
  }

  void _addBag() =>
      setState(() => _bags.add(TextEditingController()..addListener(_changed)));
  void _removeBag(int index) {
    if (_bags.length <= 1) return;
    final removed = _bags.removeAt(index);
    removed.dispose();
    setState(() {});
  }

  Future<void> _pickDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2015),
      lastDate: DateTime(2100),
      locale: const Locale('mr'),
    );
    if (date != null) setState(() => _date = date);
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.entry != null;
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          18,
          4,
          18,
          MediaQuery.viewInsetsOf(context).bottom + 16,
        ),
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                initialValue: _workerId,
                decoration: const InputDecoration(labelText: 'कामगार'),
                items: widget.workers
                    .map(
                      (w) => DropdownMenuItem(
                        value: '${w['id']}',
                        child: Text('${w['name']}'),
                      ),
                    )
                    .toList(),
                onChanged: isEdit
                    ? null
                    : (v) => setState(() {
                        _workerId = v!;
                        _kind = _defaultKind(_worker);
                        _rate.text = '${_rateForKind(_kind)}';
                      }),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  if (_worker?['wage_mode'] == 'daily')
                    _kindChip('attendance', 'रोज', Icons.wb_sunny_outlined),
                  if (_worker?['wage_mode'] == 'weight' ||
                      _worker?['wage_mode'] == 'cotton')
                    _kindChip('weight', 'किलोप्रमाणे', Icons.scale_outlined),
                  if (_worker?['wage_mode'] == 'crate')
                    _kindChip(
                      'crate',
                      'कॅरेटप्रमाणे',
                      Icons.inventory_2_outlined,
                    ),
                  _kindChip('advance', 'उचल', Icons.payments_outlined),
                  _kindChip('payment', 'पैसे दिले', Icons.currency_rupee),
                ],
              ),
              const SizedBox(height: 14),
              OutlinedButton.icon(
                onPressed: _pickDate,
                icon: const Icon(Icons.calendar_month),
                label: Text(_longDate(_date)),
              ),
              const SizedBox(height: 12),
              if (_kind == 'attendance') ...[
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: 'full', label: Text('पूर्ण दिवस')),
                    ButtonSegment(value: 'half', label: Text('अर्धा दिवस')),
                  ],
                  selected: {_attendance},
                  onSelectionChanged: (v) =>
                      setState(() => _attendance = v.first),
                ),
                const SizedBox(height: 12),
                Text(
                  'या विषयाचा रोजचा दर: ₹${_formatWeight(_number(_rate.text))}/दिवस',
                  style: const TextStyle(
                    color: _green,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ] else if (_kind == 'weight') ...[
                ..._bags.asMap().entries.map(
                  (bag) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      children: [
                        Container(
                          width: 34,
                          height: 34,
                          alignment: Alignment.center,
                          margin: const EdgeInsets.only(right: 10),
                          decoration: const BoxDecoration(
                            color: _green,
                            shape: BoxShape.circle,
                          ),
                          child: Text(
                            '${bag.key + 1}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        Expanded(
                          child: TextField(
                            controller: bag.value,
                            autofocus: bag.key == 0,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            inputFormatters: [_numberInput],
                            decoration: const InputDecoration(
                              labelText: 'वजन',
                              suffixText: 'किलो',
                            ),
                          ),
                        ),
                        if (_bags.length > 1)
                          IconButton(
                            tooltip: 'वजन नोंद काढा',
                            onPressed: () => _removeBag(bag.key),
                            icon: const Icon(Icons.remove_circle_outline),
                          ),
                      ],
                    ),
                  ),
                ),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: _addBag,
                    icon: const Icon(Icons.add),
                    label: const Text('आणखी वजन नोंद जोडा'),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'या विषयाचा दर: ₹${_formatWeight(_number(_rate.text))}/किलो',
                  style: const TextStyle(
                    color: _green,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ] else if (_kind == 'crate') ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: _mint,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Text(
                    'एक नोंद = 1 कॅरेट। हर कॅरेट अलग नोंद में आएगा।',
                    style: TextStyle(color: _ink, fontWeight: FontWeight.w700),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'दर: ₹${_formatWeight(_number(_rate.text))}/कॅरेट',
                  style: const TextStyle(
                    color: _green,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ] else if (_kind == 'work') ...[
                TextField(
                  controller: _title,
                  decoration: const InputDecoration(labelText: 'कामाचे नाव'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _amount,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  inputFormatters: [_numberInput],
                  decoration: const InputDecoration(
                    labelText: 'मजुरी (₹)',
                    prefixText: '₹ ',
                  ),
                ),
              ] else ...[
                TextField(
                  controller: _amount,
                  autofocus: true,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  inputFormatters: [_numberInput],
                  decoration: const InputDecoration(
                    labelText: 'रक्कम (₹)',
                    prefixText: '₹ ',
                  ),
                ),
              ],
              if (_kind == 'attendance' ||
                  _kind == 'weight' ||
                  _kind == 'crate') ...[
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE8EEE7),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(
                    _kind == 'weight'
                        ? '${_bagValues.map(_formatWeight).join(' + ')} = ${_formatWeight(_weightTotal)} किलो × ₹${_rate.text.isEmpty ? '0' : _rate.text} = ${_rupees(_earnedAmount)}'
                        : _kind == 'crate'
                        ? '${_formatWeight(_crateTotal)} कॅरेट × ₹${_rate.text.isEmpty ? '0' : _rate.text} = ${_rupees(_earnedAmount)}'
                        : 'आजची मजुरी: ${_rupees(_earnedAmount)}',
                    style: const TextStyle(
                      color: _ink,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: FilledButton.icon(
                  onPressed: _save,
                  icon: const Icon(Icons.check),
                  label: Text(isEdit ? 'बदल जतन करा' : 'नोंद जतन करा'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _kindChip(String kind, String title, IconData icon) => ChoiceChip(
    label: Text(title),
    avatar: Icon(icon, size: 17, color: _green),
    selected: _kind == kind,
    selectedColor: _mint,
    backgroundColor: Colors.white,
    side: BorderSide(color: _kind == kind ? const Color(0xFFB8D0BD) : _line),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    labelStyle: const TextStyle(color: _ink, fontWeight: FontWeight.w700),
    onSelected: widget.entry == null ? (_) => _changeKind(kind) : null,
  );

  void _save() {
    final needsAmount =
        _kind == 'work' || _kind == 'advance' || _kind == 'payment';
    if ((_kind == 'weight' &&
            (_bagValues.length != _bags.length || _weightTotal <= 0)) ||
        (_kind == 'crate' && _crateTotal <= 0) ||
        (_kind == 'work' && _title.text.trim().isEmpty) ||
        (needsAmount && _parse(_amount.text) <= 0)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('कृपया नाव, वजन किंवा रक्कम तपासा.')),
      );
      return;
    }
    if (_kind == 'payment') {
      final currentDue = widget.paymentLimits[_workerId] ?? 0;
      final replacingPayment =
          widget.entry?['kind'] == 'payment' &&
              widget.entry?['worker_id'] == _workerId
          ? _number(widget.entry?['amount'])
          : 0.0;
      final maximum = currentDue + replacingPayment;
      if (_parse(_amount.text) > maximum + 0.000001) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'बाकी रक्कमेपेक्षा जास्त देता येणार नाही (${_rupees(maximum)}).',
            ),
          ),
        );
        return;
      }
    }
    final now = DateTime.now().toUtc().toIso8601String();
    final kindTitle = _kind == 'work'
        ? _title.text.trim()
        : _kind == 'advance'
        ? 'उचल'
        : _kind == 'payment' && widget.entry != null
        ? '${widget.entry!['title']}'
        : _kind == 'payment'
        ? 'पैसे दिले'
        : _kind == 'weight'
        ? 'किलोप्रमाणे नोंद'
        : _kind == 'crate'
        ? 'कॅरेटप्रमाणे नोंद'
        : 'रोज';
    final amount = needsAmount
        ? (_parse(_amount.text) * 100).round() / 100
        : _earnedAmount;
    Navigator.pop(context, {
      'id': widget.entry?['id'] ?? _uuid.v4(),
      'worker_id': _workerId,
      'subject_id': _worker?['subject_id'] ?? '',
      'kind': _kind,
      'date':
          '${_date.year.toString().padLeft(4, '0')}-${_date.month.toString().padLeft(2, '0')}-${_date.day.toString().padLeft(2, '0')}',
      'title': kindTitle,
      'quantity': _kind == 'attendance'
          ? (_attendance == 'half' ? .5 : 1.0)
          : _kind == 'weight'
          ? _weightTotal
          : _kind == 'crate'
          ? _crateTotal
          : 0.0,
      'unit_rate':
          _kind == 'weight' || _kind == 'attendance' || _kind == 'crate'
          ? _parse(_rate.text)
          : 0.0,
      'amount': amount,
      'bag_weights': _kind == 'weight' ? jsonEncode(_bagValues) : '[]',
      'note': widget.entry?['note'] ?? '',
      'created_at': widget.entry?['created_at'] ?? now,
      'updated_at': now,
      'deleted': 0,
    });
  }
}

class BackupExportPage extends StatefulWidget {
  const BackupExportPage({
    super.key,
    required this.subjects,
    required this.workers,
    required this.entries,
    required this.onSynced,
  });
  final List<Map<String, Object?>> subjects;
  final List<Map<String, Object?>> workers;
  final List<Map<String, Object?>> entries;
  final Future<void> Function() onSynced;

  @override
  State<BackupExportPage> createState() => _BackupExportPageState();
}

class _BackupExportPageState extends State<BackupExportPage> {
  bool _working = false;
  bool _legacyLoading = true;
  bool _legacyBackupCreated = false;
  LegacyLedgerSnapshot? _legacy;
  String? _message;

  @override
  void initState() {
    super.initState();
    _inspectLegacy();
  }

  Future<void> _inspectLegacy() async {
    try {
      final snapshot = await LegacyLedgerMigration().inspect();
      if (mounted) {
        setState(() {
          _legacy = snapshot;
          _legacyLoading = false;
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _legacyLoading = false;
          _message = 'पुराना data पढ़ा नहीं जा सका: $error';
        });
      }
    }
  }

  Future<void> _backupLegacy() async {
    final snapshot = _legacy;
    if (snapshot == null) return;
    setState(() {
      _working = true;
      _message = null;
    });
    try {
      final date = DateTime.now();
      final name =
          'hishob_legacy_backup_${date.year}${date.month.toString().padLeft(2, '0')}${date.day.toString().padLeft(2, '0')}.csv';
      final result = await SharePlus.instance.share(
        ShareParams(
          files: [
            XFile.fromData(
              Uint8List.fromList(utf8.encode(legacyCsv(snapshot))),
              mimeType: 'text/csv',
              name: name,
            ),
          ],
          fileNameOverrides: [name],
          subject: 'पुराना हिशोब backup',
        ),
      );
      if (mounted) {
        setState(() {
          _legacyBackupCreated = result.status != ShareResultStatus.dismissed;
          _message = _legacyBackupCreated
              ? 'Backup export कर दिया। अब पुराने records Firestore में import कर सकते हैं.'
              : 'Backup share sheet बंद किया। Import से पहले backup file export करें.';
        });
      }
    } catch (error) {
      if (mounted) setState(() => _message = 'पुराना backup नहीं बना: $error');
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  Future<void> _importLegacy() async {
    final snapshot = _legacy;
    if (snapshot == null || !_legacyBackupCreated) return;
    setState(() {
      _working = true;
      _message = null;
    });
    try {
      final count = await FirestoreLedgerStore.instance
          .importLegacyRows(
            subjects: snapshot.subjects,
            workers: snapshot.workers,
            entries: snapshot.entriesForImport,
          )
          .timeout(const Duration(minutes: 2));
      await FirestoreLedgerStore.instance.waitForPendingWrites().timeout(
        const Duration(minutes: 2),
      );
      final verified = await FirestoreLedgerStore.instance
          .verifyLegacyEntries(snapshot.entriesForImport)
          .timeout(const Duration(minutes: 2));
      await widget.onSynced();
      if (mounted) {
        setState(
          () => _message = verified
              ? '$count पुराने records Firestore में डाले और verify किए। पुराने SQLite records सुरक्षित रखे हैं।'
              : 'Import हुआ, लेकिन पुराने entries के totals/fields match नहीं हुए। पुराना database सुरक्षित है; अभी उसे न हटाएँ.',
        );
      }
    } catch (error) {
      if (mounted) setState(() => _message = 'Import पूरा नहीं हुआ: $error');
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  Future<void> _export() async {
    setState(() {
      _working = true;
      _message = null;
    });
    try {
      final subjectNames = {
        for (final s in widget.subjects) '${s['id']}': '${s['name'] ?? ''}',
      };
      final workerNames = {
        for (final w in widget.workers) '${w['id']}': '${w['name'] ?? ''}',
      };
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
          'सिंक स्थिति',
          'हटाया',
        ],
      ];
      final entries = widget.entries;
      for (final subject in widget.subjects) {
        final rate = switch ('${subject['wage_mode']}') {
          'weight' || 'cotton' => _number(subject['kg_rate']),
          'crate' => _number(subject['crate_rate']),
          _ => _number(subject['daily_rate']),
        };
        rows.add([
          subject['name'] ?? '',
          '',
          subject['created_at'] ?? '',
          'विषय',
          _modeName('${subject['wage_mode'] ?? 'daily'}'),
          _rupees(rate),
          '',
          '',
          subject['hasPendingWrites'] == true ? 'बाकी आहे' : 'सिंक हो गया',
          _number(subject['deleted']) != 0,
        ]);
      }
      final workersWithEntries = entries
          .map((e) => '${e['worker_id']}')
          .toSet();
      for (final worker in widget.workers) {
        if (workersWithEntries.contains('${worker['id']}')) continue;
        rows.add([
          subjectNames['${worker['subject_id']}'] ?? '',
          worker['name'] ?? '',
          worker['created_at'] ?? '',
          'कामगार',
          '',
          '',
          '',
          '',
          worker['hasPendingWrites'] == true ? 'बाकी आहे' : 'सिंक हो गया',
          _number(worker['deleted']) != 0,
        ]);
      }
      for (final entry in entries) {
        final kind = '${entry['kind']}';
        final bags = _entryBagWeights(entry);
        final quantity = switch (kind) {
          'weight' || 'cotton' =>
            bags.isNotEmpty
                ? bags.map(_formatWeight).join(' + ')
                : '${_formatWeight(_number(entry['quantity']))} kg',
          'crate' => '${_formatWeight(_number(entry['quantity']))} कॅरेट',
          'attendance' => '${_formatWeight(_number(entry['quantity']))} दिवस',
          _ => '${entry['title'] ?? ''}',
        };
        rows.add([
          subjectNames['${entry['subject_id']}'] ?? '',
          workerNames['${entry['worker_id']}'] ?? '',
          '${entry['date'] ?? ''}',
          _entryTypeName(kind),
          quantity,
          _rupees(_number(entry['unit_rate'])),
          _rupees(_number(entry['amount'])),
          entry['note'] ?? entry['title'] ?? '',
          entry['hasPendingWrites'] == true ? 'बाकी आहे' : 'सिंक झाले',
          _number(entry['deleted']) != 0,
        ]);
      }
      final csv =
          '\uFEFF${rows.map((row) => row.map(_csvCell).join(',')).join('\r\n')}\r\n';
      final now = DateTime.now();
      final fileName =
          'hishob_export_${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}.csv';
      await SharePlus.instance.share(
        ShareParams(
          files: [
            XFile.fromData(
              Uint8List.fromList(utf8.encode(csv)),
              mimeType: 'text/csv',
              name: fileName,
            ),
          ],
          fileNameOverrides: [fileName],
          subject: 'हिशोब बॅकअप',
          text: 'हिशोब app चा CSV backup',
        ),
      );
    } catch (error) {
      if (mounted) setState(() => _message = 'Export नहीं हुआ: $error');
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  String _csvCell(Object? value) {
    final text = '$value'.replaceAll('"', '""');
    return '"$text"';
  }

  Future<void> _syncNow() async {
    setState(() {
      _working = true;
      _message = null;
    });
    try {
      await CloudSync.instance.waitForPendingWrites().timeout(
        const Duration(seconds: 20),
      );
      await widget.onSynced();
      if (mounted) setState(() => _message = 'सिंक पूरा हुआ।');
    } catch (error) {
      if (mounted) setState(() => _message = 'सिंक पूरा नहीं हुआ: $error');
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  Future<void> _signOut() async {
    if (FirestoreLedgerStore.instance.pendingWritesCount > 0) {
      setState(() => _message = 'पहले बाकी नोंदी ऑनलाइन सिंक होने दें।');
      return;
    }
    setState(() {
      _working = true;
      _message = null;
    });
    try {
      await CloudSync.instance.signOut();
      if (mounted) Navigator.of(context).pop();
    } catch (error) {
      if (mounted) setState(() => _message = '$error');
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final sync = CloudSync.instance;
    return Scaffold(
      appBar: AppBar(title: const Text('बॅकअप आणि सिंक')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: _mint,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.cloud_done_outlined, color: _green),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        sync.status,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          color: _ink,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  sync.user?.email ?? sync.user?.uid ?? '',
                  style: const TextStyle(color: Colors.black54),
                ),
                const SizedBox(height: 6),
                Text(
                  FirestoreLedgerStore.instance.pendingWritesCount > 0
                      ? '${FirestoreLedgerStore.instance.pendingWritesCount} entries online जाना बाकी हैं'
                      : 'सभी नोंदी online sync हैं',
                  style: const TextStyle(color: _green),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          FilledButton.icon(
            onPressed: _working || !sync.configured ? null : _syncNow,
            icon: const Icon(Icons.sync_rounded),
            label: const Text('अब सिंक करें'),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: _working ? null : _export,
            icon: const Icon(Icons.file_download_outlined),
            label: const Text('पूरा हिसाब CSV में Export करें'),
          ),
          const SizedBox(height: 8),
          const Text(
            'CSV को फोन में save करें या Google Drive में भेजें। इसमें विषय, कामगार, तारीख, क्वांटिटी और रकम शामिल हैं।',
            style: TextStyle(color: Colors.black54, height: 1.4),
          ),
          if (_message != null) ...[
            const SizedBox(height: 14),
            Text(_message!, style: const TextStyle(color: _green)),
          ],
          const SizedBox(height: 24),
          const Text(
            'पुरानी फोन/ब्राउज़र नोंदी',
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 17,
              color: _ink,
            ),
          ),
          const SizedBox(height: 7),
          if (_legacyLoading)
            const LinearProgressIndicator(color: _green)
          else if (_legacy == null || _legacy!.rowCount == 0)
            const Text(
              'कोई पुरानी SQLite नोंद नहीं मिली।',
              style: TextStyle(color: Colors.black54),
            )
          else ...[
            Text(
              '${_legacy!.subjects.length} विषय · ${_legacy!.workers.length} कामगार · ${_legacy!.entries.length} नोंदी\nपुरानी कमाई ${_rupees(_legacy!.originalEarned)} · नए हिसाब में ${_rupees(_legacy!.earned)}\nदिले ${_rupees(_legacy!.paid)} · बाकी ${_rupees(_legacy!.balance)}',
              style: const TextStyle(color: Colors.black54, height: 1.5),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: _working ? null : _backupLegacy,
              icon: const Icon(Icons.save_alt_rounded),
              label: const Text('पुराने data की backup copy Export करें'),
            ),
            FilledButton.icon(
              onPressed: _working || !_legacyBackupCreated
                  ? null
                  : _importLegacy,
              icon: const Icon(Icons.cloud_upload_outlined),
              label: const Text('Backup के बाद Firestore में import करें'),
            ),
          ],
          const SizedBox(height: 20),
          TextButton.icon(
            onPressed: _working ? null : _signOut,
            icon: const Icon(Icons.logout_rounded),
            label: const Text('Google account से साइन आउट करें'),
          ),
          if (FirestoreLedgerStore.instance.pendingWritesCount > 0)
            const Text(
              'सिंक बाकी है, इसलिए logout रोका गया है। फोन बंद करने से पहले इंटरनेट चालू रखें।',
              style: TextStyle(color: Colors.deepOrange, fontSize: 12),
            ),
          if (_working)
            const Padding(
              padding: EdgeInsets.all(20),
              child: Center(child: CircularProgressIndicator(color: _green)),
            ),
        ],
      ),
    );
  }
}

final _numberInput = FilteringTextInputFormatter.allow(
  RegExp(r'^\d*\.?\d{0,3}'),
);

double _parse(String value, {double fallback = 0}) =>
    double.tryParse(value.trim()) ?? fallback;
double _number(Object? value, {double fallback = 0}) =>
    value is num ? value.toDouble() : double.tryParse('$value') ?? fallback;
bool _isEarned(String kind) =>
    kind == 'attendance' ||
    kind == 'weight' ||
    kind == 'cotton' ||
    kind == 'crate' ||
    kind == 'work';
String _defaultKind(Map<String, Object?>? worker) =>
    switch ('${worker?['wage_mode'] ?? 'daily'}') {
      'weight' || 'cotton' => 'weight',
      'crate' => 'crate',
      _ => 'attendance',
    };
String _rupees(double value) =>
    '₹${value.toStringAsFixed(value % 1 == 0 ? 0 : 2)}';
String _initial(String name) =>
    name.isEmpty ? '?' : String.fromCharCode(name.runes.first);
String _monthName(int month) => const [
  'जानेवारी',
  'फेब्रुवारी',
  'मार्च',
  'एप्रिल',
  'मे',
  'जून',
  'जुलै',
  'ऑगस्ट',
  'सप्टेंबर',
  'ऑक्टोबर',
  'नोव्हेंबर',
  'डिसेंबर',
][month - 1];
String _longDate(DateTime date) =>
    '${date.day} ${_monthName(date.month)} ${date.year}';
String _timestampLabel(Object? timestamp) {
  final parsed = DateTime.tryParse('$timestamp');
  if (parsed == null) return 'वेळ उपलब्ध नाही';
  final local = parsed.toLocal();
  final hour = local.hour % 12 == 0 ? 12 : local.hour % 12;
  final minute = local.minute.toString().padLeft(2, '0');
  final period = local.hour < 12 ? 'AM' : 'PM';
  return '${_longDate(local)} · $hour:$minute $period';
}

String _modeName(String mode) => switch (mode) {
  'weight' || 'cotton' => 'किलोप्रमाणे',
  'crate' => 'कॅरेटप्रमाणे',
  _ => 'रोज',
};
String _entryTypeName(String kind) => switch (kind) {
  'attendance' => 'रोज',
  'weight' || 'cotton' => 'किलोप्रमाणे',
  'crate' => 'कॅरेटप्रमाणे',
  'work' => 'काम',
  'advance' => 'उचल',
  'payment' => 'पैसे दिले',
  _ => kind,
};
List<double> _entryBagWeights(Map<String, Object?> entry) {
  final bags = _bagWeights(entry['bag_weights']);
  if (bags.isNotEmpty) return bags;
  final quantity = _number(entry['quantity']);
  return quantity > 0 ? [quantity] : const [];
}

Map<String, double> _weightTotals(Iterable<Map<String, Object?>> entries) {
  var bags = 0;
  var kg = 0.0;
  var amount = 0.0;
  for (final entry in entries) {
    final weights = _entryBagWeights(entry);
    bags += weights.length;
    kg += weights.fold<double>(0, (sum, value) => sum + value);
    amount += _number(entry['amount']);
  }
  return {'bags': bags.toDouble(), 'kg': kg, 'amount': amount};
}

List<double> _bagWeights(Object? raw) {
  try {
    final decoded = jsonDecode('$raw');
    if (decoded is List) return decoded.map((value) => _number(value)).toList();
  } catch (_) {}
  return [];
}

String _formatWeight(double value) =>
    value.toStringAsFixed(value % 1 == 0 ? 0 : 2);
IconData _entryIcon(String kind) => switch (kind) {
  'weight' || 'cotton' => Icons.scale_outlined,
  'crate' => Icons.inventory_2_outlined,
  'attendance' => Icons.wb_sunny_outlined,
  'advance' => Icons.payments_outlined,
  'payment' => Icons.currency_rupee,
  _ => Icons.handyman_outlined,
};
String _friendlyAuthError(Object e) {
  if (e is FirebaseAuthException) {
    final detail = e.message?.trim();
    return detail == null || detail.isEmpty
        ? 'Google sign-in error (${e.code}).'
        : 'Google sign-in error (${e.code}): $detail';
  }
  final text = '$e'.toLowerCase();
  if (text.contains('email-already-in-use')) {
    return 'या ईमेलचे खाते आधीच आहे. साइन इन करून पहा.';
  }
  if (text.contains('wrong-password') || text.contains('invalid-credential')) {
    return 'ईमेल किंवा पासवर्ड तपासा.';
  }
  if (text.contains('weak-password')) {
    return 'पासवर्ड किमान ६ अक्षरांचा ठेवा.';
  }
  if (text.contains('network')) {
    return 'इंटरनेट तपासून पुन्हा प्रयत्न करा.';
  }
  return 'साइन इन झाले नाही. तपशील तपासून पुन्हा प्रयत्न करा.';
}
