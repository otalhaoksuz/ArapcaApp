import 'package:flutter/material.dart';
import 'package:sqflite/sqflite.dart';
import '../database/database_helper.dart';
import '../models/category_model.dart';
import '../models/user_progress_model.dart';
import '../models/word_model.dart';

/// Data class combining a [Word] and its associated [UserProgress].
class SessionWordItem {
  final Word word;
  final UserProgress progress;

  const SessionWordItem({
    required this.word,
    required this.progress,
  });
}

/// Abstract contract for session data retrieval, category queries, difficult words, and progress persistence.
abstract class ISessionRepository {
  /// Fetches session words (default 20 words) with optional [category] filter.
  Future<List<Word>> fetchSessionWords({int count = 20, String? category});

  /// Fetches session words combined with user progress with optional [category] filter.
  Future<List<SessionWordItem>> fetchSessionWordItems({int count = 20, String? category});

  /// Fetches session words specifically from the user's difficult words list.
  Future<List<SessionWordItem>> fetchDifficultSessionWords({int count = 20});

  /// Returns list of words where wrong_count > 0 and consecutive_correct < 3.
  Future<List<SessionWordItem>> getDifficultWords();

  /// Returns count of memorized words where consecutive_correct >= 3.
  Future<int> getMemorizedWordsCount();

  /// Returns available categories and their word counts for the main menu dashboard.
  Future<List<CategoryInfo>> getCategoriesWithCounts();

  /// Updates or inserts a list of [UserProgress] records in the SQLite database.
  Future<void> updateProgress(List<UserProgress> progressList);
}

/// SQLite implementation of [ISessionRepository].
class SessionRepository implements ISessionRepository {
  final DatabaseHelper _dbHelper;

  SessionRepository({DatabaseHelper? dbHelper})
      : _dbHelper = dbHelper ?? DatabaseHelper.instance;

  @override
  Future<List<Word>> fetchSessionWords({int count = 20, String? category}) async {
    final items = await fetchSessionWordItems(count: count, category: category);
    return items.map((e) => e.word).toList();
  }

  @override
  Future<List<SessionWordItem>> fetchSessionWordItems({
    int count = 20,
    String? category,
  }) async {
    final db = await _dbHelper.database;

    final hasCategory = category != null && category.trim().isNotEmpty;
    final whereClause = hasCategory ? 'WHERE w.${DatabaseHelper.colType} = ?' : '';
    final whereArgs = hasCategory ? [category, count] : [count];

    final List<Map<String, dynamic>> maps = await db.rawQuery('''
      SELECT 
        w.id AS word_id,
        w.arabic,
        w.turkish,
        w.root,
        w.type,
        w.example_ar,
        w.example_tr,
        p.correct_count,
        p.wrong_count,
        p.consecutive_correct,
        p.next_review_date
      FROM ${DatabaseHelper.tableWords} w
      LEFT JOIN ${DatabaseHelper.tableUserProgress} p ON w.${DatabaseHelper.colId} = p.${DatabaseHelper.colWordId}
      $whereClause
      ORDER BY RANDOM()
      LIMIT ?
    ''', whereArgs);

    return _mapRowsToSessionWordItems(maps);
  }

  @override
  Future<List<SessionWordItem>> fetchDifficultSessionWords({int count = 20}) async {
    final difficultItems = await getDifficultWords();
    if (difficultItems.length <= count) return difficultItems;
    final list = List<SessionWordItem>.from(difficultItems)..shuffle();
    return list.take(count).toList();
  }

  @override
  Future<List<SessionWordItem>> getDifficultWords() async {
    final db = await _dbHelper.database;

    final List<Map<String, dynamic>> maps = await db.rawQuery('''
      SELECT 
        w.id AS word_id,
        w.arabic,
        w.turkish,
        w.root,
        w.type,
        w.example_ar,
        w.example_tr,
        p.correct_count,
        p.wrong_count,
        p.consecutive_correct,
        p.next_review_date
      FROM ${DatabaseHelper.tableWords} w
      INNER JOIN ${DatabaseHelper.tableUserProgress} p ON w.${DatabaseHelper.colId} = p.${DatabaseHelper.colWordId}
      WHERE p.wrong_count > 0 AND p.consecutive_correct < 3
      ORDER BY p.wrong_count DESC
    ''');

    return _mapRowsToSessionWordItems(maps);
  }

  @override
  Future<int> getMemorizedWordsCount() async {
    final db = await _dbHelper.database;
    final result = await db.rawQuery('''
      SELECT COUNT(*) FROM ${DatabaseHelper.tableUserProgress}
      WHERE consecutive_correct >= 3
    ''');
    return Sqflite.firstIntValue(result) ?? 0;
  }

  @override
  Future<List<CategoryInfo>> getCategoriesWithCounts() async {
    final db = await _dbHelper.database;

    // 1. Get total words count
    final totalResult = await db.rawQuery('SELECT COUNT(*) as total FROM ${DatabaseHelper.tableWords}');
    final totalCount = Sqflite.firstIntValue(totalResult) ?? 0;

    final categories = <CategoryInfo>[
      const CategoryInfo(
        name: 'Tüm Kelimeler',
        wordCount: 0,
        filterValue: null,
        iconData: Icons.dashboard_rounded,
        gradientColors: [Color(0xFF3B82F6), Color(0xFF1D4ED8)],
      ),
    ];

    // 2. Query distinct types and counts
    final List<Map<String, dynamic>> typeMaps = await db.rawQuery('''
      SELECT type, COUNT(*) as count 
      FROM ${DatabaseHelper.tableWords} 
      WHERE type IS NOT NULL AND type != '' 
      GROUP BY type
    ''');

    final gradients = [
      const [Color(0xFF8B5CF6), Color(0xFF6D28D9)],
      const [Color(0xFF10B981), Color(0xFF047857)],
      const [Color(0xFFF59E0B), Color(0xFFB45309)],
      const [Color(0xFFEC4899), Color(0xFFBE185D)],
      const [Color(0xFF06B6D4), Color(0xFF0E7490)],
    ];

    final icons = [
      Icons.auto_stories_rounded,
      Icons.bolt_rounded,
      Icons.bookmark_rounded,
      Icons.category_rounded,
      Icons.explore_rounded,
    ];

    int index = 0;
    for (final map in typeMaps) {
      final rawType = map['type'] as String;
      final count = map['count'] as int;

      String displayName = rawType;
      if (rawType.toLowerCase() == 'isim') displayName = 'İsimler';
      if (rawType.toLowerCase() == 'fiil') displayName = 'Fiiller';
      if (rawType.toLowerCase() == 'sıfat') displayName = 'Sıfatlar';
      if (rawType.toLowerCase() == 'harf') displayName = 'Harfler & Edatlar';

      categories.add(
        CategoryInfo(
          name: displayName,
          wordCount: count,
          filterValue: rawType,
          iconData: icons[index % icons.length],
          gradientColors: gradients[index % gradients.length],
        ),
      );
      index++;
    }

    return [
      CategoryInfo(
        name: categories[0].name,
        wordCount: totalCount,
        filterValue: categories[0].filterValue,
        iconData: categories[0].iconData,
        gradientColors: categories[0].gradientColors,
      ),
      ...categories.sublist(1),
    ];
  }

  @override
  Future<void> updateProgress(List<UserProgress> progressList) async {
    if (progressList.isEmpty) return;

    final db = await _dbHelper.database;
    await db.transaction((txn) async {
      final batch = txn.batch();
      for (final progress in progressList) {
        batch.insert(
          DatabaseHelper.tableUserProgress,
          progress.toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      await batch.commit(noResult: true);
    });
  }

  List<SessionWordItem> _mapRowsToSessionWordItems(List<Map<String, dynamic>> maps) {
    return maps.map((map) {
      final word = Word(
        id: map['word_id'] as int,
        arabic: map['arabic'] as String,
        turkish: map['turkish'] as String,
        root: map['root'] as String?,
        type: map['type'] as String?,
        exampleAr: map['example_ar'] as String?,
        exampleTr: map['example_tr'] as String?,
      );

      final progress = UserProgress(
        wordId: map['word_id'] as int,
        correctCount: map['correct_count'] as int? ?? 0,
        wrongCount: map['wrong_count'] as int? ?? 0,
        consecutiveCorrect: map['consecutive_correct'] as int? ?? 0,
        nextReviewDate: map['next_review_date'] != null
            ? DateTime.parse(map['next_review_date'] as String)
            : null,
      );

      return SessionWordItem(word: word, progress: progress);
    }).toList();
  }
}
