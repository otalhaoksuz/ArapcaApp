import 'package:sqflite/sqflite.dart';
import '../database/database_helper.dart';
import '../models/user_progress_model.dart';
import '../models/word_model.dart';

/// Abstract repository interface for managing user progress (Spaced Repetition / Review system).
abstract class IUserProgressRepository {
  Future<UserProgress?> getProgress(int wordId);
  Future<List<UserProgress>> getAllProgress();
  Future<void> saveProgress(UserProgress progress);
  Future<void> recordAnswer({required int wordId, required bool isCorrect, DateTime? nextReviewDate});
  Future<List<Word>> getWordsDueForReview(DateTime now);
}

/// SQLite implementation of [IUserProgressRepository].
class UserProgressRepository implements IUserProgressRepository {
  final DatabaseHelper _dbHelper;

  UserProgressRepository({DatabaseHelper? dbHelper})
      : _dbHelper = dbHelper ?? DatabaseHelper.instance;

  @override
  Future<UserProgress?> getProgress(int wordId) async {
    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      DatabaseHelper.tableUserProgress,
      where: '${DatabaseHelper.colWordId} = ?',
      whereArgs: [wordId],
      limit: 1,
    );

    if (maps.isEmpty) return null;
    return UserProgress.fromMap(maps.first);
  }

  @override
  Future<List<UserProgress>> getAllProgress() async {
    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      DatabaseHelper.tableUserProgress,
    );
    return maps.map((map) => UserProgress.fromMap(map)).toList();
  }

  @override
  Future<void> saveProgress(UserProgress progress) async {
    final db = await _dbHelper.database;
    await db.insert(
      DatabaseHelper.tableUserProgress,
      progress.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<void> recordAnswer({
    required int wordId,
    required bool isCorrect,
    DateTime? nextReviewDate,
  }) async {
    final existing = await getProgress(wordId);

    final currentCorrect = existing?.correctCount ?? 0;
    final currentWrong = existing?.wrongCount ?? 0;

    final updated = UserProgress(
      wordId: wordId,
      correctCount: isCorrect ? currentCorrect + 1 : currentCorrect,
      wrongCount: isCorrect ? currentWrong : currentWrong + 1,
      nextReviewDate: nextReviewDate ?? existing?.nextReviewDate,
    );

    await saveProgress(updated);
  }

  @override
  Future<List<Word>> getWordsDueForReview(DateTime now) async {
    final db = await _dbHelper.database;
    final isoDateStr = now.toIso8601String();

    // Query words that have a next_review_date <= now
    final List<Map<String, dynamic>> maps = await db.rawQuery('''
      SELECT w.* FROM ${DatabaseHelper.tableWords} w
      INNER JOIN ${DatabaseHelper.tableUserProgress} p ON w.${DatabaseHelper.colId} = p.${DatabaseHelper.colWordId}
      WHERE p.${DatabaseHelper.colNextReviewDate} IS NOT NULL 
        AND p.${DatabaseHelper.colNextReviewDate} <= ?
    ''', [isoDateStr]);

    return maps.map((map) => Word.fromMap(map)).toList();
  }
}
