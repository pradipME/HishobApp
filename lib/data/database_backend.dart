import 'database_backend_stub.dart'
    if (dart.library.js_interop) 'database_backend_web.dart'
    as platform;

Future<void> configureDatabaseBackend() => platform.configureDatabaseBackend();
