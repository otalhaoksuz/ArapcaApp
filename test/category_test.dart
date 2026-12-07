import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:arapca_app/database/database_helper.dart';
import 'package:arapca_app/repositories/session_repository.dart';

void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  late DatabaseHelper dbHelper;
  late Database testDb;
  late SessionRepository sessionRepo;

  setUp(() async {
    dbHelper = DatabaseHelper.instance;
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
    sessionRepo = SessionRepository(dbHelper: dbHelper);

    // Seed test data with different categories ("isim", "fiil")
    const sampleJson = '''
    [
      {"id": 1, "arabic": "كِتَابٌ", "turkish": "Kitap", "type": "isim"},
      {"id": 2, "arabic": "قَلَمٌ", "turkish": "Kalem", "type": "isim"},
      {"id": 3, "arabic": "كَتَبَ", "turkish": "Yazdı", "type": "fiil"},
      {"id": 4, "arabic": "قَرَأَ", "turkish": "Okudu", "type": "fiil"},
      {"id": 5, "arabic": "ذَهَبَ", "turkish": "Gitti", "type": "fiil"}
    ]
    ''';

    await dbHelper.seedDatabaseFromJson(jsonContent: sampleJson);
  });

  tearDown(() async {
    await dbHelper.close();
  });

  group('Category Query & Filter Tests', () {
    test('getCategoriesWithCounts returns total and type category counts', () async {
      final categories = await sessionRepo.getCategoriesWithCounts();

      expect(categories.length, equals(3)); // "Tüm Kelimeler", "İsimler", "Fiiller"

      // 1. All Words category
      expect(categories[0].name, equals('Tüm Kelimeler'));
      expect(categories[0].wordCount, equals(5));
      expect(categories[0].filterValue, isNull);

      // 2. "isim" category
      final nounCategory = categories.firstWhere((c) => c.filterValue == 'isim');
      expect(nounCategory.name, equals('İsimler'));
      expect(nounCategory.wordCount, equals(2));

      // 3. "fiil" category
      final verbCategory = categories.firstWhere((c) => c.filterValue == 'fiil');
      expect(verbCategory.name, equals('Fiiller'));
      expect(verbCategory.wordCount, equals(3));
    });

    test('fetchSessionWordItems filters words by category', () async {
      final nounWords = await sessionRepo.fetchSessionWordItems(category: 'isim');
      expect(nounWords.length, equals(2));
      expect(nounWords.every((item) => item.word.type == 'isim'), isTrue);

      final verbWords = await sessionRepo.fetchSessionWordItems(category: 'fiil');
      expect(verbWords.length, equals(3));
      expect(verbWords.every((item) => item.word.type == 'fiil'), isTrue);
    });
  });
}
