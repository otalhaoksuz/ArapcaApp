import 'dart:math';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/game_state.dart';
import '../models/user_progress_model.dart';
import '../models/word_model.dart';
import '../providers/game_providers.dart';
import '../repositories/session_repository.dart';
import '../services/audio_service.dart';

/// StateNotifier / Notifier controlling the Arabic Vocabulary Matching Game Session logic.
class GameController extends Notifier<GameState> {
  late final ISessionRepository _repository;

  GameController({ISessionRepository? repository}) {
    if (repository != null) {
      _repository = repository;
    }
  }

  @override
  GameState build() {
    _repository = ref.watch(sessionRepositoryProvider);
    return GameState.initial();
  }

  /// Starts a new learning session by fetching words from the local database.
  Future<void> startSession({
    String? category,
    int sessionSize = 20,
    int batchSize = 5,
  }) async {
    state = state.copyWith(isLoading: true);

    final sessionItems = await _repository.fetchSessionWordItems(
      count: sessionSize,
      category: category,
    );

    _initializeSessionWithItems(sessionItems, batchSize: batchSize);
  }

  /// Starts a targeted session containing only difficult words.
  Future<void> startDifficultSession({
    int sessionSize = 20,
    int batchSize = 5,
  }) async {
    state = state.copyWith(isLoading: true);

    final sessionItems = await _repository.fetchDifficultSessionWords(count: sessionSize);
    _initializeSessionWithItems(sessionItems, batchSize: batchSize);
  }

  void _initializeSessionWithItems(List<SessionWordItem> sessionItems, {int batchSize = 5}) {
    final words = sessionItems.map((e) => e.word).toList();

    final Map<int, UserProgress> initialProgressMap = {
      for (final item in sessionItems) item.word.id: item.progress
    };

    if (words.isEmpty) {
      state = GameState.initial().copyWith(isSessionComplete: true);
      return;
    }

    final activeBatch = words.take(batchSize).toList();
    final leftShuffled = List<Word>.from(activeBatch)..shuffle(Random());
    final rightShuffled = List<Word>.from(activeBatch)..shuffle(Random());

    state = GameState(
      fullSessionWords: words,
      currentBatch: activeBatch,
      leftTurkishColumn: leftShuffled,
      rightArabicColumn: rightShuffled,
      mistakesInSession: const [],
      matchedWordIds: const {},
      sessionProgressMap: initialProgressMap,
      currentIndex: 0,
      isReviewPhase: false,
      isSessionComplete: false,
      isLoading: false,
    );
  }

  /// Selects a word from the left (Turkish) column.
  void selectTurkish(Word word) {
    if (state.matchedWordIds.contains(word.id)) return;

    state = state.copyWith(selectedTurkish: word);
    _checkAutomaticMatch();
  }

  /// Selects a word from the right (Arabic) column.
  void selectArabic(Word word) {
    if (state.matchedWordIds.contains(word.id)) return;

    state = state.copyWith(selectedArabic: word);
    _checkAutomaticMatch();
  }

  /// Automatically triggers match check if both left and right cards are selected.
  void _checkAutomaticMatch() {
    if (state.selectedTurkish != null && state.selectedArabic != null) {
      checkMatch(state.selectedTurkish!, state.selectedArabic!);
    }
  }

  /// Evaluates whether the selected Turkish word matches the selected Arabic word.
  ///
  /// Returns `true` if matched, `false` otherwise. Updates streaks and user progress.
  bool checkMatch(Word turkishSelection, Word arabicSelection) {
    final isMatch = turkishSelection.id == arabicSelection.id;
    final wordId = turkishSelection.id;

    final currentProgress = state.sessionProgressMap[wordId] ??
        UserProgress(wordId: wordId);

    if (isMatch) {
      // Play correct SFX
      AudioService.instance.playCorrect();

      final updatedMatched = Set<int>.from(state.matchedWordIds)..add(wordId);
      final updatedProgress = currentProgress.copyWith(
        correctCount: currentProgress.correctCount + 1,
        consecutiveCorrect: currentProgress.consecutiveCorrect + 1, // Streak increment
        nextReviewDate: DateTime.now().add(const Duration(days: 1)),
      );

      final updatedProgressMap = Map<int, UserProgress>.from(state.sessionProgressMap)
        ..[wordId] = updatedProgress;

      state = state.copyWith(
        matchedWordIds: updatedMatched,
        sessionProgressMap: updatedProgressMap,
        clearSelections: true,
      );

      return true;
    } else {
      // Play wrong SFX
      AudioService.instance.playWrong();

      final updatedMistakes = List<Word>.from(state.mistakesInSession);
      if (!updatedMistakes.any((w) => w.id == wordId)) {
        updatedMistakes.add(turkishSelection);
      }

      final updatedProgress = currentProgress.copyWith(
        wrongCount: currentProgress.wrongCount + 1,
        consecutiveCorrect: 0, // Reset streak to 0 -> becomes a Difficult Word!
      );

      final updatedProgressMap = Map<int, UserProgress>.from(state.sessionProgressMap)
        ..[wordId] = updatedProgress;

      state = state.copyWith(
        mistakesInSession: updatedMistakes,
        sessionProgressMap: updatedProgressMap,
        clearSelections: true,
      );

      return false;
    }
  }

  /// Advances to the next batch of 5 words or enters the session end/review phase.
  Future<void> nextBatch({int batchSize = 5}) async {
    if (state.isReviewPhase) {
      await finishGame();
      return;
    }

    final nextIndex = state.currentIndex + batchSize;

    if (nextIndex < state.fullSessionWords.length) {
      final activeBatch = state.fullSessionWords.skip(nextIndex).take(batchSize).toList();
      final leftShuffled = List<Word>.from(activeBatch)..shuffle(Random());
      final rightShuffled = List<Word>.from(activeBatch)..shuffle(Random());

      state = state.copyWith(
        currentBatch: activeBatch,
        leftTurkishColumn: leftShuffled,
        rightArabicColumn: rightShuffled,
        currentIndex: nextIndex,
        matchedWordIds: const {},
        clearSelections: true,
      );
    } else {
      await handleSessionEnd(batchSize: batchSize);
    }
  }

  /// Manages session completion logic.
  /// If mistakes exist, builds a final review batch (padded to 5 words if mistakes < 5).
  Future<void> handleSessionEnd({int batchSize = 5}) async {
    if (state.mistakesInSession.isEmpty) {
      await finishGame();
      return;
    }

    final List<Word> reviewBatch = List<Word>.from(state.mistakesInSession);

    if (reviewBatch.length < batchSize) {
      final mistakeIds = reviewBatch.map((w) => w.id).toSet();
      final correctWords = state.fullSessionWords
          .where((w) => !mistakeIds.contains(w.id))
          .toList()
        ..shuffle(Random());

      final needed = batchSize - reviewBatch.length;
      final padding = correctWords.take(needed).toList();
      reviewBatch.addAll(padding);
    } else if (reviewBatch.length > batchSize) {
      reviewBatch.removeRange(batchSize, reviewBatch.length);
    }

    final leftShuffled = List<Word>.from(reviewBatch)..shuffle(Random());
    final rightShuffled = List<Word>.from(reviewBatch)..shuffle(Random());

    state = state.copyWith(
      currentBatch: reviewBatch,
      leftTurkishColumn: leftShuffled,
      rightArabicColumn: rightShuffled,
      matchedWordIds: const {},
      isReviewPhase: true,
      clearSelections: true,
    );
  }

  /// Persists session progress to SQLite via the repository.
  Future<void> finishGame() async {
    state = state.copyWith(isLoading: true);
    final progressList = state.sessionProgressMap.values.toList();
    await _repository.updateProgress(progressList);
    state = state.copyWith(
      isLoading: false,
      isSessionComplete: true,
    );
    ref.invalidate(difficultWordsProvider);
    ref.invalidate(categoriesProvider);
    ref.invalidate(memorizedCountProvider);
  }
}
