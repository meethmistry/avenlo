import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart'
    show databaseFactoryFfi, sqfliteFfiInit;

import 'database_migrations.dart';
import 'schema/database_schema_v1.dart';

/// Single SQLite connection owned by the application.
///
/// Call [init] during bootstrap. Use [AppDatabase.forTesting] with an
/// in-memory database in tests.
class AppDatabase {
  AppDatabase._({DatabaseFactory? factory, String? overridePath})
    : _factory = factory,
      _overridePath = overridePath;

  static final AppDatabase instance = AppDatabase._();

  static const String databaseFileName = 'avenlo.db';

  factory AppDatabase.forTesting({
    required DatabaseFactory factory,
    String path = inMemoryDatabasePath,
  }) => AppDatabase._(factory: factory, overridePath: path);

  final DatabaseFactory? _factory;
  final String? _overridePath;

  Database? _database;
  Future<Database>? _opening;

  bool get isOpen => _database != null && _database!.isOpen;

  Future<Database> get database async {
    final existing = _database;
    if (existing != null && existing.isOpen) return existing;
    _opening ??= _open();
    try {
      final db = await _opening!;
      _database = db;
      return db;
    } catch (_) {
      _opening = null;
      rethrow;
    }
  }

  Future<void> init() async {
    await database;
  }

  Future<Database> _open() async {
    final factory = _factory ?? _resolveFactory();
    final dbPath =
        _overridePath ??
        p.join(await factory.getDatabasesPath(), databaseFileName);

    return factory.openDatabase(
      dbPath,
      options: OpenDatabaseOptions(
        version: databaseSchemaVersion,
        onConfigure: _configure,
        onCreate: DatabaseMigrations.onCreate,
        onUpgrade: DatabaseMigrations.onUpgrade,
        onOpen: (db) async {
          await _configure(db);
          await DatabaseMigrations.onOpen(db);
        },
      ),
    );
  }

  DatabaseFactory _resolveFactory() {
    if (Platform.isWindows || Platform.isLinux) {
      sqfliteFfiInit();
      return databaseFactoryFfi;
    }
    return databaseFactory;
  }

  static Future<void> _configure(Database db) async {
    await db.execute('PRAGMA foreign_keys = ON');
  }

  /// Runs [action] atomically. Nested calls use sqflite's transaction queue.
  Future<T> transaction<T>(Future<T> Function(Transaction txn) action) async {
    final db = await database;
    return db.transaction(action);
  }

  /// Read-only convenience wrapper for queries.
  Future<T> read<T>(Future<T> Function(DatabaseExecutor db) action) async {
    final db = await database;
    return action(db);
  }

  Future<void> close() async {
    final db = _database;
    _database = null;
    _opening = null;
    if (db != null && db.isOpen) {
      await db.close();
    }
  }
}
