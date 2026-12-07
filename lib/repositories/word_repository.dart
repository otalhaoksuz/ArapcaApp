import '../database/database_helper.dart';
import '../models/word_model.dart';

/// Abstract repository interface adhering to Dependency Inversion (SOLID).
abstract class IWordRepository {
  Future<List<Word>> getAllWords();
  Future<Word?> getWordById(int id);
  Future<List<Word>> getWordsByRoot(String root);
  Future<List<Word>> getWordsByType(String type);
  Future<List<Word>> searchWords(String query);
}

/// SQLite implementation of [IWordRepository].
class WordRepository implements IWordRepository {
  final DatabaseHelper _dbHelper;

  WordRepository({DatabaseHelper? dbHelper})
      : _dbHelper = dbHelper ?? DatabaseHelper.instance;

  @override
  Future<List<Word>> getAllWords() async {
    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      DatabaseHelper.tableWords,
      orderBy: '${DatabaseHelper.colId} ASC',
    );
    return maps.map((map) => Word.fromMap(map)).toList();
  }

  @override
  Future<Word?> getWordById(int id) async {
    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      DatabaseHelper.tableWords,
      where: '${DatabaseHelper.colId} = ?',
      whereArgs: [id],
      limit: 1,
    );

    if (maps.isEmpty) return null;
    return Word.fromMap(maps.first);
  }

  @override
  Future<List<Word>> getWordsByRoot(String root) async {
    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      DatabaseHelper.tableWords,
      where: '${DatabaseHelper.colRoot} = ?',
      whereArgs: [root],
    );
    return maps.map((map) => Word.fromMap(map)).toList();
  }

  @override
  Future<List<Word>> getWordsByType(String type) async {
    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      DatabaseHelper.tableWords,
      where: '${DatabaseHelper.colType} = ?',
      whereArgs: [type],
    );
    return maps.map((map) => Word.fromMap(map)).toList();
  }

  @override
  Future<List<Word>> searchWords(String query) async {
    if (query.trim().isEmpty) return getAllWords();

    final db = await _dbHelper.database;
    final searchPattern = '%${query.trim()}%';

    final List<Map<String, dynamic>> maps = await db.query(
      DatabaseHelper.tableWords,
      where: '${DatabaseHelper.colArabic} LIKE ? OR ${DatabaseHelper.colTurkish} LIKE ? OR ${DatabaseHelper.colRoot} LIKE ?',
      whereArgs: [searchPattern, searchPattern, searchPattern],
    );

    return maps.map((map) => Word.fromMap(map)).toList();
  }
}
