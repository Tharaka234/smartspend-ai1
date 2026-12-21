import 'database_initializer_io.dart'
if (dart.library.js_interop) 'database_initializer_web.dart'
as platform;

Future<void> initializeDatabase() async {
  await platform.initializePlatformDatabase();
}