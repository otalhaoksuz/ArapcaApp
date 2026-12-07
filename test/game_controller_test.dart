import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:arapca_app/database/database_helper.dart';
import 'package:arapca_app/repositories/session_repository.dart';
import 'package:arapca_app/providers/game_providers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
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

    // Seed 10 test words into database
    final testWordsJson = List.generate(
      10,
      (i) => '''
      {
        "id": ${i + 1},
        "arabic": "كلمة_${i + 1}",
        "turkish": "Kelime_${i + 1}",
        "root": "ر-ك-ز",
        "type": "isim"
      }
      ''',
    ).join(',');

    await dbHelper.seedDatabaseFromJson(jsonContent: '[$testWordsJson]');
  });

  tearDown(() async {
    await dbHelper.close();
  });

  ProviderContainer createContainer({
    List<Override> overrides = const [],
  }) {
    final container = ProviderContainer(
      overrides: [
        sessionRepositoryProvider.overrideWithValue(sessionRepo),
        ...overrides,
      ],
    );
    addTearDown(container.dispose);
    return container;
  }

  group('GameController & GameState Logic Tests', () {
    test('startSession initializes session words and shuffles batch columns', () async {
      final container = createContainer();
      final controller = container.read(gameControllerProvider.notifier);

      await controller.startSession(sessionSize: 10, batchSize: 5);

      final state = container.read(gameControllerProvider);
      expect(state.fullSessionWords.length, equals(10));
      expect(state.currentBatch.length, equals(5));
      expect(state.leftTurkishColumn.length, equals(5));
      expect(state.rightArabicColumn.length, equals(5));
      expect(state.currentIndex, equals(0));
      expect(state.isSessionComplete, isFalse);
    });

    test('checkMatch updates correct & wrong count and tracks mistakes', () async {
      final container = createContainer();
      final controller = container.read(gameControllerProvider.notifier);

      await controller.startSession(sessionSize: 10, batchSize: 5);
      final initialBatch = container.read(gameControllerProvider).currentBatch;

      final word1 = initialBatch[0];
      final word2 = initialBatch[1];

      // 1. Check matching pairs (correct match)
      final matchResult = controller.checkMatch(word1, word1);
      expect(matchResult, isTrue);

      var state = container.read(gameControllerProvider);
      expect(state.matchedWordIds, contains(word1.id));
      expect(state.sessionProgressMap[word1.id]?.correctCount, equals(1));

      // 2. Check mismatching pairs (wrong match)
      final mismatchResult = controller.checkMatch(word1, word2);
      expect(mismatchResult, isFalse);

      state = container.read(gameControllerProvider);
      expect(state.mistakesInSession.length, equals(1));
      expect(state.mistakesInSession.first.id, equals(word1.id));
      expect(state.sessionProgressMap[word1.id]?.wrongCount, equals(1));
    });

    test('nextBatch advances batch index and handles end of session', () async {
      final container = createContainer();
      final controller = container.read(gameControllerProvider.notifier);

      await controller.startSession(sessionSize: 10, batchSize: 5);

      // Advance from batch 1 (0..4) to batch 2 (5..9)
      await controller.nextBatch(batchSize: 5);

      var state = container.read(gameControllerProvider);
      expect(state.currentIndex, equals(5));
      expect(state.currentBatch.length, equals(5));

      // Advance from batch 2 to end of session
      await controller.nextBatch(batchSize: 5);

      state = container.read(gameControllerProvider);
      // No mistakes made -> session completes immediately
      expect(state.isSessionComplete, isTrue);
    });

    test('handleSessionEnd pads mistakes to 5 words if mistakes < 5', () async {
      final container = createContainer();
      final controller = container.read(gameControllerProvider.notifier);

      await controller.startSession(sessionSize: 10, batchSize: 5);
      final batch = container.read(gameControllerProvider).currentBatch;

      // Make 2 mistakes
      controller.checkMatch(batch[0], batch[1]); // Mismatch
      controller.checkMatch(batch[2], batch[3]); // Mismatch

      // Advance through all batches to session end
      await controller.nextBatch(batchSize: 5); // To second batch
      await controller.nextBatch(batchSize: 5); // Reaches end -> triggers handleSessionEnd

      final state = container.read(gameControllerProvider);
      expect(state.isReviewPhase, isTrue);
      expect(state.mistakesInSession.length, equals(2));
      // Review batch must be padded to exactly 5 words!
      expect(state.currentBatch.length, equals(5));
      expect(state.leftTurkishColumn.length, equals(5));
      expect(state.rightArabicColumn.length, equals(5));
    });

    test('finishGame persists progress to SQLite', () async {
      final container = createContainer();
      final controller = container.read(gameControllerProvider.notifier);

      await controller.startSession(sessionSize: 10, batchSize: 5);
      final word = container.read(gameControllerProvider).currentBatch.first;

      controller.checkMatch(word, word); // Correct match

      await controller.finishGame();

      // Query database directly to verify persistence
      final storedProgress = await sessionRepo.fetchSessionWordItems(count: 10);
      final updatedItem = storedProgress.firstWhere((item) => item.word.id == word.id);

      expect(updatedItem.progress.correctCount, equals(1));
    });
  });
}
