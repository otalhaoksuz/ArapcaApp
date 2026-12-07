import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:arapca_app/database/database_helper.dart';
import 'package:arapca_app/models/word_model.dart';
import 'package:arapca_app/models/user_progress_model.dart';
import 'package:arapca_app/repositories/word_repository.dart';
import 'package:arapca_app/repositories/user_progress_repository.dart';

void main() {
  // Initialize ffi implementation for running sqflite in desktop unit tests
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  late DatabaseHelper dbHelper;
  late Database testDb;
  late WordRepository wordRepo;
  late UserProgressRepository progressRepo;

  setUp(() async {
    dbHelper = DatabaseHelper.instance;
    // Open in-memory database for clean isolated testing
    testDb = await openDatabase(
      inMemoryDatabasePath,
      version: 1,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON;');
      },
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE Words (
            id INTEGER PRIMARY KEY,
            arabic TEXT NOT NULL,
            turkish TEXT NOT NULL,
            root TEXT,
            type TEXT,
            example_ar TEXT,
            example_tr TEXT
          )
        ''');

        await db.execute('''
          CREATE TABLE UserProgress (
            word_id INTEGER PRIMARY KEY,
            correct_count INTEGER NOT NULL DEFAULT 0,
            wrong_count INTEGER NOT NULL DEFAULT 0,
            consecutive_correct INTEGER NOT NULL DEFAULT 0,
            next_review_date TEXT,
            FOREIGN KEY (word_id) REFERENCES Words (id) ON DELETE CASCADE
          )
        ''');
      },
    );

    DatabaseHelper.setMockDatabase(testDb);
    wordRepo = WordRepository(dbHelper: dbHelper);
    progressRepo = UserProgressRepository(dbHelper: dbHelper);
  });

  tearDown(() async {
    await dbHelper.close();
  });

  group('Data Models Tests', () {
    test('Word model serialization and copyWith', () {
      const jsonMap = {
        'id': 1,
        'arabic': 'كِتَابٌ',
        'turkish': 'Kitap',
        'root': 'ك-ت-ب',
        'type': 'isim',
        'example_ar': 'قَرَأْتُ كِتَابًا.',
        'example_tr': 'Kitap okudum.',
      };

      final word = Word.fromJson(jsonMap);
      expect(word.id, equals(1));
      expect(word.arabic, equals('كِتَابٌ'));
      expect(word.turkish, equals('Kitap'));
      expect(word.toMap(), equals(jsonMap));

      final copiedWord = word.copyWith(turkish: 'Yeni Kitap');
      expect(copiedWord.id, equals(1));
      expect(copiedWord.turkish, equals('Yeni Kitap'));
    });

    test('UserProgress model serialization and copyWith', () {
      final now = DateTime.now();
      final progress = UserProgress(
        wordId: 1,
        correctCount: 5,
        wrongCount: 1,
        nextReviewDate: now,
      );

      final map = progress.toMap();
      expect(map['word_id'], equals(1));
      expect(map['correct_count'], equals(5));
      expect(map['wrong_count'], equals(1));

      final restored = UserProgress.fromMap(map);
      expect(restored.wordId, equals(1));
      expect(restored.correctCount, equals(5));
      expect(restored.wrongCount, equals(1));
    });
  });

  group('Database Seeding & Conflict Resolution Tests', () {
    test('seedDatabaseFromJson inserts words without affecting UserProgress', () async {
      const sampleJson = '''
      [
        {
          "id": 1,
          "arabic": "كِتَابٌ",
          "turkish": "Kitap",
          "root": "ك-ت-ب",
          "type": "isim",
          "example_ar": "قَرَأْتُ كِتَابًا.",
          "example_tr": "Kitap okudum."
        },
        {
          "id": 2,
          "arabic": "قَلَمٌ",
          "turkish": "Kalem",
          "root": "ق-ل-م",
          "type": "isim",
          "example_ar": "كَتَبْتُ بِالْقَلَمِ.",
          "example_tr": "Kalemle yazdım."
        }
      ]
      ''';

      // 1. Seed initial data
      final count = await dbHelper.seedDatabaseFromJson(jsonContent: sampleJson);
      expect(count, equals(2));

      final words = await wordRepo.getAllWords();
      expect(words.length, equals(2));
      expect(words.first.arabic, equals('كِتَابٌ'));

      // 2. Add user progress for word 1
      await progressRepo.recordAnswer(wordId: 1, isCorrect: true);
      await progressRepo.recordAnswer(wordId: 1, isCorrect: true);
      await progressRepo.recordAnswer(wordId: 1, isCorrect: false);

      final initialProgress = await progressRepo.getProgress(1);
      expect(initialProgress?.correctCount, equals(2));
      expect(initialProgress?.wrongCount, equals(1));

      // 3. Re-seed with updated JSON (e.g., corrected Turkish translation for word 1)
      const updatedJson = '''
      [
        {
          "id": 1,
          "arabic": "كِتَابٌ",
          "turkish": "Kitap (Güncellendi)",
          "root": "ك-ت-ب",
          "type": "isim",
          "example_ar": "قَرَأْتُ كِتَابًا.",
          "example_tr": "Kitap okudum."
        },
        {
          "id": 2,
          "arabic": "قَلَمٌ",
          "turkish": "Kalem",
          "root": "ق-ل-م",
          "type": "isim",
          "example_ar": "كَتَبْتُ بِالْقَلَمِ.",
          "example_tr": "Kalemle yazdım."
        }
      ]
      ''';

      await dbHelper.seedDatabaseFromJson(jsonContent: updatedJson);

      // Verify word definition updated
      final updatedWord = await wordRepo.getWordById(1);
      expect(updatedWord?.turkish, equals('Kitap (Güncellendi)'));

      // Verify UserProgress remained intact and unaffected!
      final preservedProgress = await progressRepo.getProgress(1);
      expect(preservedProgress?.correctCount, equals(2));
      expect(preservedProgress?.wrongCount, equals(1));
    });
  });

  group('Repository Layer Search & Filter Tests', () {
    test('Search words by root and query', () async {
      const sampleJson = '''
      [
        {
          "id": 1,
          "arabic": "كِتَابٌ",
          "turkish": "Kitap",
          "root": "ك-ت-ب",
          "type": "isim",
          "example_ar": "قَرَأْتُ كِتَابًا.",
          "example_tr": "Kitap okudum."
        },
        {
          "id": 2,
          "arabic": "كَتَبَ",
          "turkish": "Yazdı",
          "root": "ك-ت-ب",
          "type": "fiil",
          "example_ar": "كَتَبَ الدَّرْسَ.",
          "example_tr": "Dersi yazdı."
        }
      ]
      ''';

      await dbHelper.seedDatabaseFromJson(jsonContent: sampleJson);

      final rootWords = await wordRepo.getWordsByRoot('ك-ت-ب');
      expect(rootWords.length, equals(2));

      final searchResults = await wordRepo.searchWords('Yazdı');
      expect(searchResults.length, equals(1));
      expect(searchResults.first.id, equals(2));
    });
  });
}
