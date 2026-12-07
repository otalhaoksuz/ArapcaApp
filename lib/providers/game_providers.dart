import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../controllers/game_controller.dart';
import '../models/category_model.dart';
import '../models/game_state.dart';
import '../repositories/session_repository.dart';

/// Provider exposing the [ISessionRepository] instance.
final sessionRepositoryProvider = Provider<ISessionRepository>((ref) {
  return SessionRepository();
});

/// FutureProvider fetching available categories and word counts for the main menu dashboard.
final categoriesProvider = FutureProvider<List<CategoryInfo>>((ref) async {
  final repository = ref.watch(sessionRepositoryProvider);
  return repository.getCategoriesWithCounts();
});

/// FutureProvider fetching count of memorized words (consecutive_correct >= 3).
final memorizedCountProvider = FutureProvider<int>((ref) async {
  final repository = ref.watch(sessionRepositoryProvider);
  return repository.getMemorizedWordsCount();
});

/// FutureProvider fetching list of difficult words (wrong_count > 0 AND consecutive_correct < 3).
final difficultWordsProvider = FutureProvider<List<SessionWordItem>>((ref) async {
  final repository = ref.watch(sessionRepositoryProvider);
  return repository.getDifficultWords();
});

/// NotifierProvider for the [GameController] managing matching game state.
final gameControllerProvider = NotifierProvider<GameController, GameState>(() {
  return GameController();
});
