import 'package:sqflite_common/sqflite.dart' as sqflite;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

Future<void> initializePodFlowDatabaseFactory() async {
  sqfliteFfiInit();
  sqflite.databaseFactory = databaseFactoryFfi;
}
