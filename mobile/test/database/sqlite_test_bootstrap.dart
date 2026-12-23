import 'dart:ffi';
import 'dart:io';

import 'package:sqlite3/sqlite3.dart';

Sqlite3 resolveTestSqlite3() {
  final dllPath = Platform.environment['SQLITE3_DLL_PATH'];
  if (dllPath != null && dllPath.trim().isNotEmpty) {
    DynamicLibrary.open(dllPath.trim());
  }
  return sqlite3;
}

Future<void> ensureSqliteLoadedForTests() => Future<void>.sync(() {
  final instance = resolveTestSqlite3();
  instance.openInMemory().close();
});
