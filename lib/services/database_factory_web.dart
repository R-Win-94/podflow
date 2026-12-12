import 'package:sqflite_common/sqflite.dart' as sqflite;
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';

Future<void> initializePodFlowDatabaseFactory() async {
  sqflite.databaseFactory = databaseFactoryFfiWeb;
}
