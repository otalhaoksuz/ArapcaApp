import '../models/user_progress_model.dart';
import '../models/word_model.dart';

/// Immutable state model representing the active vocabulary matching game session.
class GameState {
  /// The complete list of 20 words fetched for this session.
  final List<Word> fullSessionWords;

  /// The active batch of 5 words currently being matched on screen.
  final List<Word> currentBatch;

  /// Shuffled list of words displayed in the left (Turkish) column.
  final List<Word> leftTurkishColumn;

  /// Independently shuffled list of words displayed in the right (Arabic) column.
  final List<Word> rightArabicColumn;

  /// Words that were matched incorrectly during the main session.
  final List<Word> mistakesInSession;

  /// IDs of words in [currentBatch] that have been successfully matched.
  final Set<int> matchedWordIds;

  /// Map of wordId -> updated [UserProgress] accumulated throughout this session.
  final Map<int, UserProgress> sessionProgressMap;

  /// Current starting index in [fullSessionWords] for batch progression (e.g. 0, 5, 10, 15).
  final int currentIndex;

  /// Flag indicating whether the user is currently playing the final mistake review batch.
  final bool isReviewPhase;

  /// Flag indicating whether the entire session (including mistake review and saving) is finished.
  final bool isSessionComplete;

  /// Flag indicating loading state during session startup or progress saving.
  final bool isLoading;

  /// Currently selected word from the left (Turkish) column.
  final Word? selectedTurkish;

  /// Currently selected word from the right (Arabic) column.
  final Word? selectedArabic;

  const GameState({
    this.fullSessionWords = const [],
    this.currentBatch = const [],
    this.leftTurkishColumn = const [],
    this.rightArabicColumn = const [],
    this.mistakesInSession = const [],
    this.matchedWordIds = const {},
    this.sessionProgressMap = const {},
    this.currentIndex = 0,
    this.isReviewPhase = false,
    this.isSessionComplete = false,
    this.isLoading = false,
    this.selectedTurkish,
    this.selectedArabic,
  });

  /// Factory constructor for initial empty state.
  factory GameState.initial() => const GameState();

  /// Returns true if all 5 words in the [currentBatch] have been successfully matched.
  bool get isBatchComplete =>
      currentBatch.isNotEmpty && matchedWordIds.length == currentBatch.length;

  /// Creates a copy of [GameState] with optional updated fields.
  GameState copyWith({
    List<Word>? fullSessionWords,
    List<Word>? currentBatch,
    List<Word>? leftTurkishColumn,
    List<Word>? rightArabicColumn,
    List<Word>? mistakesInSession,
    Set<int>? matchedWordIds,
    Map<int, UserProgress>? sessionProgressMap,
    int? currentIndex,
    bool? isReviewPhase,
    bool? isSessionComplete,
    bool? isLoading,
    Word? selectedTurkish,
    Word? selectedArabic,
    bool clearSelections = false,
  }) {
    return GameState(
      fullSessionWords: fullSessionWords ?? this.fullSessionWords,
      currentBatch: currentBatch ?? this.currentBatch,
      leftTurkishColumn: leftTurkishColumn ?? this.leftTurkishColumn,
      rightArabicColumn: rightArabicColumn ?? this.rightArabicColumn,
      mistakesInSession: mistakesInSession ?? this.mistakesInSession,
      matchedWordIds: matchedWordIds ?? this.matchedWordIds,
      sessionProgressMap: sessionProgressMap ?? this.sessionProgressMap,
      currentIndex: currentIndex ?? this.currentIndex,
      isReviewPhase: isReviewPhase ?? this.isReviewPhase,
      isSessionComplete: isSessionComplete ?? this.isSessionComplete,
      isLoading: isLoading ?? this.isLoading,
      selectedTurkish: clearSelections ? null : (selectedTurkish ?? this.selectedTurkish),
      selectedArabic: clearSelections ? null : (selectedArabic ?? this.selectedArabic),
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is GameState &&
        other.fullSessionWords == fullSessionWords &&
        other.currentBatch == currentBatch &&
        other.leftTurkishColumn == leftTurkishColumn &&
        other.rightArabicColumn == rightArabicColumn &&
        other.mistakesInSession == mistakesInSession &&
        other.matchedWordIds == matchedWordIds &&
        other.sessionProgressMap == sessionProgressMap &&
        other.currentIndex == currentIndex &&
        other.isReviewPhase == isReviewPhase &&
        other.isSessionComplete == isSessionComplete &&
        other.isLoading == isLoading &&
        other.selectedTurkish == selectedTurkish &&
        other.selectedArabic == selectedArabic;
  }

  @override
  int get hashCode {
    return Object.hash(
      fullSessionWords,
      currentBatch,
      leftTurkishColumn,
      rightArabicColumn,
      mistakesInSession,
      matchedWordIds,
      sessionProgressMap,
      currentIndex,
      isReviewPhase,
      isSessionComplete,
      isLoading,
      selectedTurkish,
      selectedArabic,
    );
  }

  @override
  String toString() {
    return 'GameState(batchSize: ${currentBatch.length}, matched: ${matchedWordIds.length}, index: $currentIndex, mistakes: ${mistakesInSession.length}, isReview: $isReviewPhase, isComplete: $isSessionComplete)';
  }
}
