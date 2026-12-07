/// Data model representing user learning progress, consecutive streak, and review stats for a word.
class UserProgress {
  final int wordId;
  final int correctCount;
  final int wrongCount;
  final int consecutiveCorrect;
  final DateTime? nextReviewDate;

  const UserProgress({
    required this.wordId,
    this.correctCount = 0,
    this.wrongCount = 0,
    this.consecutiveCorrect = 0,
    this.nextReviewDate,
  });

  /// True if the user has answered this word correctly 3 or more times consecutively.
  bool get isMemorized => consecutiveCorrect >= 3;

  /// True if the user has made errors and has not yet reached a 3-answer correct streak.
  bool get isDifficult => wrongCount > 0 && consecutiveCorrect < 3;

  /// Factory constructor to create [UserProgress] from JSON map.
  factory UserProgress.fromJson(Map<String, dynamic> json) {
    return UserProgress(
      wordId: json['word_id'] as int,
      correctCount: json['correct_count'] as int? ?? 0,
      wrongCount: json['wrong_count'] as int? ?? 0,
      consecutiveCorrect: json['consecutive_correct'] as int? ?? 0,
      nextReviewDate: json['next_review_date'] != null
          ? DateTime.parse(json['next_review_date'] as String)
          : null,
    );
  }

  /// Converts [UserProgress] into a JSON map.
  Map<String, dynamic> toJson() {
    return {
      'word_id': wordId,
      'correct_count': correctCount,
      'wrong_count': wrongCount,
      'consecutive_correct': consecutiveCorrect,
      'next_review_date': nextReviewDate?.toIso8601String(),
    };
  }

  /// Factory constructor to create [UserProgress] from an SQLite row map.
  factory UserProgress.fromMap(Map<String, dynamic> map) {
    return UserProgress(
      wordId: map['word_id'] as int,
      correctCount: map['correct_count'] as int? ?? 0,
      wrongCount: map['wrong_count'] as int? ?? 0,
      consecutiveCorrect: map['consecutive_correct'] as int? ?? 0,
      nextReviewDate: map['next_review_date'] != null
          ? DateTime.parse(map['next_review_date'] as String)
          : null,
    );
  }

  /// Converts [UserProgress] into an SQLite row map representation.
  Map<String, dynamic> toMap() {
    return {
      'word_id': wordId,
      'correct_count': correctCount,
      'wrong_count': wrongCount,
      'consecutive_correct': consecutiveCorrect,
      'next_review_date': nextReviewDate?.toIso8601String(),
    };
  }

  /// Creates a copy of this progress instance with optional updated fields.
  UserProgress copyWith({
    int? wordId,
    int? correctCount,
    int? wrongCount,
    int? consecutiveCorrect,
    DateTime? nextReviewDate,
  }) {
    return UserProgress(
      wordId: wordId ?? this.wordId,
      correctCount: correctCount ?? this.correctCount,
      wrongCount: wrongCount ?? this.wrongCount,
      consecutiveCorrect: consecutiveCorrect ?? this.consecutiveCorrect,
      nextReviewDate: nextReviewDate ?? this.nextReviewDate,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is UserProgress &&
        other.wordId == wordId &&
        other.correctCount == correctCount &&
        other.wrongCount == wrongCount &&
        other.consecutiveCorrect == consecutiveCorrect &&
        other.nextReviewDate == nextReviewDate;
  }

  @override
  int get hashCode {
    return Object.hash(wordId, correctCount, wrongCount, consecutiveCorrect, nextReviewDate);
  }

  @override
  String toString() {
    return 'UserProgress(wordId: $wordId, correct: $correctCount, wrong: $wrongCount, consecutive: $consecutiveCorrect, nextReview: $nextReviewDate)';
  }
}
