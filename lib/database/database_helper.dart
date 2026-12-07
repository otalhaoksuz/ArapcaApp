import 'dart:convert';
import 'package:flutter/services.dart' show rootBundle;
import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';
import '../models/word_model.dart';

/// Thread-safe Singleton helper class managing SQLite database lifecycle, schema migrations, and asset seeding.
class DatabaseHelper {
  static const String _databaseName = 'arabic_vocabulary.db';
  static const int _databaseVersion = 1;

  // Table Names
  static const String tableWords = 'Words';
  static const String tableUserProgress = 'UserProgress';

  // Words Columns
  static const String colId = 'id';
  static const String colArabic = 'arabic';
  static const String colTurkish = 'turkish';
  static const String colRoot = 'root';
  static const String colType = 'type';
  static const String colExampleAr = 'example_ar';
  static const String colExampleTr = 'example_tr';

  // UserProgress Columns
  static const String colWordId = 'word_id';
  static const String colCorrectCount = 'correct_count';
  static const String colWrongCount = 'wrong_count';
  static const String colConsecutiveCorrect = 'consecutive_correct';
  static const String colNextReviewDate = 'next_review_date';

  // Singleton Instance
  static final DatabaseHelper instance = DatabaseHelper._internal();
  static Database? _database;

  DatabaseHelper._internal();

  /// Returns the cached [Database] instance or initializes it if not already opened.
  Future<Database> get database async {
    if (_database != null && _database!.isOpen) {
      return _database!;
    }
    _database = await _initDatabase();
    return _database!;
  }

  /// Initializes the SQLite database file and executes DDL scripts.
  Future<Database> _initDatabase() async {
    final documentsDirectory = await getApplicationDocumentsDirectory();
    final path = join(documentsDirectory.path, _databaseName);

    return await openDatabase(
      path,
      version: _databaseVersion,
      onConfigure: _onConfigure,
      onCreate: _onCreate,
    );
  }

  /// Enables SQLite Foreign Key constraints on configuration.
  Future<void> _onConfigure(Database db) async {
    await db.execute('PRAGMA foreign_keys = ON;');
  }

  /// Creates database schema (Tables: Words and UserProgress).
  Future<void> _onCreate(Database db, int version) async {
    // 1. Create Words Table
    await db.execute('''
      CREATE TABLE $tableWords (
        $colId INTEGER PRIMARY KEY,
        $colArabic TEXT NOT NULL,
        $colTurkish TEXT NOT NULL,
        $colRoot TEXT,
        $colType TEXT,
        $colExampleAr TEXT,
        $colExampleTr TEXT
      )
    ''');

    // 2. Create UserProgress Table with Foreign Key referencing Words(id) & consecutive_correct streak column
    await db.execute('''
      CREATE TABLE $tableUserProgress (
        $colWordId INTEGER PRIMARY KEY,
        $colCorrectCount INTEGER NOT NULL DEFAULT 0,
        $colWrongCount INTEGER NOT NULL DEFAULT 0,
        $colConsecutiveCorrect INTEGER NOT NULL DEFAULT 0,
        $colNextReviewDate TEXT,
        FOREIGN KEY ($colWordId) REFERENCES $tableWords ($colId) ON DELETE CASCADE
      )
    ''');
  }

  /// Reads vocabulary JSON (default `assets/words.json` or provided raw string/asset)
  /// and updates the `Words` table.
  ///
  /// Uses [ConflictAlgorithm.replace] or UPSERT (`ON CONFLICT(id) DO UPDATE SET`) to update
  /// existing words when the JSON is updated without disturbing `UserProgress`.
  Future<int> seedDatabaseFromJson({
    String assetPath = 'assets/words.json',
    String? jsonContent,
  }) async {
    final db = await database;

    final String content = jsonContent ?? await rootBundle.loadString(assetPath);
    final List<dynamic> jsonList = jsonDecode(content) as List<dynamic>;

    final List<Word> words = jsonList
        .map((item) => Word.fromJson(item as Map<String, dynamic>))
        .toList();

    int insertedCount = 0;

    await db.transaction((txn) async {
      final batch = txn.batch();
      for (final word in words) {
        batch.rawInsert('''
          INSERT INTO $tableWords (
            $colId, $colArabic, $colTurkish, $colRoot, $colType, $colExampleAr, $colExampleTr
          ) VALUES (?, ?, ?, ?, ?, ?, ?)
          ON CONFLICT($colId) DO UPDATE SET
            $colArabic = excluded.$colArabic,
            $colTurkish = excluded.$colTurkish,
            $colRoot = excluded.$colRoot,
            $colType = excluded.$colType,
            $colExampleAr = excluded.$colExampleAr,
            $colExampleTr = excluded.$colExampleTr
        ''', [
          word.id,
          word.arabic,
          word.turkish,
          word.root,
          word.type,
          word.exampleAr,
          word.exampleTr,
        ]);
      }
      final results = await batch.commit(noResult: false);
      insertedCount = results.length;
    });

    return insertedCount;
  }

  /// Helper method for testing: allows injecting an in-memory database instance.
  static void setMockDatabase(Database mockDb) {
    _database = mockDb;
  }

  /// Closes database connection.
  Future<void> close() async {
    if (_database != null && _database!.isOpen) {
      await _database!.close();
      _database = null;
    }
  }
}
