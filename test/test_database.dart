import 'dart:io';

import 'package:easyzakat/data/database/database_helper.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// A database file in a temporary directory, removed again by [dispose]
class TestDatabase {
  final Directory _directory;
  final String path;
  DatabaseHelper? _helper;

  TestDatabase._(this._directory, this.path);

  static DatabaseFactory get factory => databaseFactoryFfiNoIsolate;

  static Future<TestDatabase> create() async {
    sqfliteFfiInit();
    final directory = await Directory.systemTemp.createTemp('easyzakat_test_');
    return TestDatabase._(directory, p.join(directory.path, 'test.db'));
  }

  /// The helper under test. Opening it creates or migrates the file.
  DatabaseHelper get helper =>
      _helper ??= DatabaseHelper.withPath(path, factory: factory);

  Future<void> dispose() async {
    await _helper?.close();
    try {
      await _directory.delete(recursive: true);
    } on FileSystemException {
      // Windows can keep the file locked for a moment; the OS cleans temp up
    }
  }
}
