import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/game_state.dart';
import '../models/word_model.dart';
import '../providers/game_providers.dart';
import '../services/tts_service.dart';
import '../widgets/connection_painter.dart';
import '../widgets/example_bottom_sheet.dart';
import '../widgets/session_stats_dialog.dart';
import '../widgets/word_card.dart';

/// Main Matching Game Screen rendering interactive Arabic-Turkish columns and CustomPaint connection lines.
class MatchingScreen extends ConsumerStatefulWidget {
  const MatchingScreen({super.key});

  @override
  ConsumerState<MatchingScreen> createState() => _MatchingScreenState();
}

class _MatchingScreenState extends ConsumerState<MatchingScreen> {
  final GlobalKey _stackKey = GlobalKey();

  // Maps storing GlobalKeys for each word card
  final Map<int, GlobalKey> _leftKeys = {};
  final Map<int, GlobalKey> _rightKeys = {};

  // Scale factor state for dynamic gesture-based typography scaling (1.0x to 2.5x)
  double _fontScale = 1.0;
  double _baseScale = 1.0;

  // List of active connection lines rendered by CustomPaint
  List<ConnectionLine> _connectionLines = [];

  // Temporary error state card IDs for red highlight feedback
  int? _errorTurkishId;
  int? _errorArabicId;
  Timer? _errorTimer;

  @override
  void initState() {
    super.initState();
    // Initialize TTS and start game session on first frame
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await TtsService.instance.init();
      ref.read(gameControllerProvider.notifier).startSession();
    });
  }

  @override
  void dispose() {
    _errorTimer?.cancel();
    super.dispose();
  }

  /// Calculates connection line coordinates relative to the root Stack.
  void _calculateLineCoordinates(int wordId) {
    final leftKey = _leftKeys[wordId];
    final rightKey = _rightKeys[wordId];

    if (leftKey == null || rightKey == null) return;

    final stackRenderBox = _stackKey.currentContext?.findRenderObject() as RenderBox?;
    final leftRenderBox = leftKey.currentContext?.findRenderObject() as RenderBox?;
    final rightRenderBox = rightKey.currentContext?.findRenderObject() as RenderBox?;

    if (stackRenderBox == null || leftRenderBox == null || rightRenderBox == null) return;

    final leftPosition = leftRenderBox.localToGlobal(Offset.zero, ancestor: stackRenderBox);
    final rightPosition = rightRenderBox.localToGlobal(Offset.zero, ancestor: stackRenderBox);

    final leftSize = leftRenderBox.size;
    final rightSize = rightRenderBox.size;

    final startOffset = Offset(leftPosition.dx + leftSize.width, leftPosition.dy + (leftSize.height / 2));
    final endOffset = Offset(rightPosition.dx, rightPosition.dy + (rightSize.height / 2));

    final newLine = ConnectionLine(
      wordId: wordId,
      start: startOffset,
      end: endOffset,
    );

    setState(() {
      if (!_connectionLines.any((line) => line.wordId == wordId)) {
        _connectionLines = [..._connectionLines, newLine];
      }
    });
  }

  /// Recalculates all active line coordinates dynamically when font scale changes or layout shifts.
  void _recalculateAllLineCoordinates() {
    if (_connectionLines.isEmpty) return;

    final updatedLines = <ConnectionLine>[];
    for (final line in _connectionLines) {
      final leftKey = _leftKeys[line.wordId];
      final rightKey = _rightKeys[line.wordId];

      if (leftKey == null || rightKey == null) continue;

      final stackRenderBox = _stackKey.currentContext?.findRenderObject() as RenderBox?;
      final leftRenderBox = leftKey.currentContext?.findRenderObject() as RenderBox?;
      final rightRenderBox = rightKey.currentContext?.findRenderObject() as RenderBox?;

      if (stackRenderBox == null || leftRenderBox == null || rightRenderBox == null) continue;

      final leftPosition = leftRenderBox.localToGlobal(Offset.zero, ancestor: stackRenderBox);
      final rightPosition = rightRenderBox.localToGlobal(Offset.zero, ancestor: stackRenderBox);

      final leftSize = leftRenderBox.size;
      final rightSize = rightRenderBox.size;

      final startOffset = Offset(leftPosition.dx + leftSize.width, leftPosition.dy + (leftSize.height / 2));
      final endOffset = Offset(rightPosition.dx, rightPosition.dy + (rightSize.height / 2));

      updatedLines.add(ConnectionLine(
        wordId: line.wordId,
        start: startOffset,
        end: endOffset,
      ));
    }

    setState(() {
      _connectionLines = updatedLines;
    });
  }

  /// Triggers Arabic speech playback safely with missing TTS language dialog fallback.
  Future<void> _speakWord(String text) async {
    await TtsService.instance.speakWithFallback(context, text);
  }

  /// Handles card selection and matching logic.
  void _handleCardTap({required Word word, required bool isLeftColumn}) {
    final controller = ref.read(gameControllerProvider.notifier);
    final stateBefore = ref.read(gameControllerProvider);

    final Word? turkishCandidate = isLeftColumn ? word : stateBefore.selectedTurkish;
    final Word? arabicCandidate = isLeftColumn ? stateBefore.selectedArabic : word;

    final isEvaluatingMatch = turkishCandidate != null && arabicCandidate != null;
    final isMatch = isEvaluatingMatch && (turkishCandidate.id == arabicCandidate.id);
    final matchedWordId = turkishCandidate?.id;

    if (isLeftColumn) {
      controller.selectTurkish(word);
    } else {
      controller.selectArabic(word);
    }

    if (isEvaluatingMatch && matchedWordId != null) {
      if (isMatch) {
        // Speak Arabic word pronunciation safely
        _speakWord(arabicCandidate.arabic);

        // Schedule line coordinate calculation after layout frame update
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _calculateLineCoordinates(matchedWordId);

          // Check if batch is complete
          final currentState = ref.read(gameControllerProvider);
          if (currentState.isBatchComplete) {
            Future.delayed(const Duration(milliseconds: 500), () {
              if (mounted) {
                setState(() {
                  _connectionLines = [];
                });
                ref.read(gameControllerProvider.notifier).nextBatch();
              }
            });
          }
        });
      } else {
        // Wrong match feedback
        HapticFeedback.heavyImpact();

        setState(() {
          _errorTurkishId = turkishCandidate.id;
          _errorArabicId = arabicCandidate.id;
        });

        _errorTimer?.cancel();
        _errorTimer = Timer(const Duration(seconds: 1), () {
          if (mounted) {
            setState(() {
              _errorTurkishId = null;
              _errorArabicId = null;
            });
          }
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(gameControllerProvider);
    final theme = Theme.of(context);
    final isDarkMode = theme.brightness == Brightness.dark;

    // Listen for session completion to display summary dialog
    ref.listen<GameState>(gameControllerProvider, (previous, next) {
      if (next.isSessionComplete && (previous == null || !previous.isSessionComplete)) {
        _showSessionCompleteDialog(context, next);
      }
    });

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: theme.colorScheme.surface,
        elevation: 0,
        centerTitle: true,
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.style_rounded, color: Color(0xFF38BDF8), size: 24),
            const SizedBox(width: 8),
            Text(
              state.isReviewPhase ? 'Tekrar Kelimeleri' : 'Arapça Eşleştirme',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: isDarkMode ? const Color(0xFFF8FAFC) : const Color(0xFF0F172A),
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: Icon(Icons.refresh_rounded, color: isDarkMode ? const Color(0xFF94A3B8) : const Color(0xFF64748B)),
            onPressed: () {
              setState(() {
                _connectionLines = [];
              });
              ref.read(gameControllerProvider.notifier).startSession();
            },
          ),
        ],
      ),
      body: state.isLoading
          ? const Center(
              child: CircularProgressIndicator(color: Color(0xFF38BDF8)),
            )
          : SafeArea(
              child: Column(
                children: [
                  // Progress Bar & Batch Stats Header
                  _buildHeaderStats(context, state),

                  const SizedBox(height: 8),

                  // Dynamic Font Scaling Gesture Area
                  Expanded(
                    child: GestureDetector(
                      onScaleStart: (details) {
                        _baseScale = _fontScale;
                      },
                      onScaleUpdate: (details) {
                        setState(() {
                          _fontScale = (_baseScale * details.scale).clamp(1.0, 2.5);
                        });
                        WidgetsBinding.instance.addPostFrameCallback((_) {
                          _recalculateAllLineCoordinates();
                        });
                      },
                      child: Stack(
                        key: _stackKey,
                        children: [
                          // CustomPaint Layer for Connection Lines
                          Positioned.fill(
                            child: CustomPaint(
                              painter: ConnectionPainter(lines: _connectionLines),
                            ),
                          ),

                          // Two Columns Layer
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 12.0),
                            child: Row(
                              children: [
                                // Left Column: Turkish Words
                                Expanded(
                                  child: _buildTurkishColumn(state),
                                ),

                                const SizedBox(width: 24),

                                // Right Column: Arabic Words
                                Expanded(
                                  child: _buildArabicColumn(state),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Bottom Instruction Bar
                  _buildBottomInstructionBar(context, state),
                ],
              ),
            ),
    );
  }

  /// Header displaying batch progress and mistakes count.
  Widget _buildHeaderStats(BuildContext context, GameState state) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    final batchIndex = (state.currentIndex ~/ 5) + 1;
    final totalBatches = ((state.fullSessionWords.length + 4) ~/ 5);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 12.0),
      decoration: BoxDecoration(
        color: isDarkMode ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9),
        border: Border(bottom: BorderSide(color: isDarkMode ? const Color(0xFF334155) : const Color(0xFFE2E8F0))),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Chip(
            backgroundColor: state.isReviewPhase
                ? (isDarkMode ? const Color(0xFF450A0A) : const Color(0xFFFEF2F2))
                : (isDarkMode ? const Color(0xFF0F172A) : const Color(0xFFE0F2FE)),
            side: BorderSide(color: state.isReviewPhase ? const Color(0xFFEF4444) : const Color(0xFF38BDF8)),
            label: Text(
              state.isReviewPhase ? 'Tekrar Modu' : 'Grup: $batchIndex / $totalBatches',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: state.isReviewPhase
                    ? (isDarkMode ? const Color(0xFFFCA5A5) : const Color(0xFF991B1B))
                    : (isDarkMode ? const Color(0xFF38BDF8) : const Color(0xFF0284C7)),
              ),
            ),
          ),
          Row(
            children: [
              const Icon(Icons.check_circle_rounded, color: Color(0xFF10B981), size: 18),
              const SizedBox(width: 4),
              Text(
                '${state.matchedWordIds.length} / ${state.currentBatch.length}',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: isDarkMode ? const Color(0xFFF8FAFC) : const Color(0xFF0F172A),
                ),
              ),
              if (state.mistakesInSession.isNotEmpty) ...[
                const SizedBox(width: 14),
                const Icon(Icons.cancel_rounded, color: Color(0xFFEF4444), size: 18),
                const SizedBox(width: 4),
                Text(
                  '${state.mistakesInSession.length}',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: isDarkMode ? const Color(0xFFFCA5A5) : const Color(0xFF991B1B),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  /// Builds the left vertical column of Turkish word cards.
  Widget _buildTurkishColumn(GameState state) {
    return ListView.builder(
      physics: const NeverScrollableScrollPhysics(),
      itemCount: state.leftTurkishColumn.length,
      itemBuilder: (context, index) {
        final word = state.leftTurkishColumn[index];
        final key = _leftKeys.putIfAbsent(word.id, () => GlobalKey());
        final isSelected = state.selectedTurkish?.id == word.id;
        final isMatched = state.matchedWordIds.contains(word.id);
        final isError = _errorTurkishId == word.id;

        return WordCard(
          cardKey: key,
          word: word,
          text: word.turkish,
          isArabic: false,
          isSelected: isSelected,
          isMatched: isMatched,
          isError: isError,
          fontScale: _fontScale,
          onTap: () => _handleCardTap(word: word, isLeftColumn: true),
        );
      },
    );
  }

  /// Builds the right vertical column of Arabic word cards.
  Widget _buildArabicColumn(GameState state) {
    return ListView.builder(
      physics: const NeverScrollableScrollPhysics(),
      itemCount: state.rightArabicColumn.length,
      itemBuilder: (context, index) {
        final word = state.rightArabicColumn[index];
        final key = _rightKeys.putIfAbsent(word.id, () => GlobalKey());
        final isSelected = state.selectedArabic?.id == word.id;
        final isMatched = state.matchedWordIds.contains(word.id);
        final isError = _errorArabicId == word.id;

        return WordCard(
          cardKey: key,
          word: word,
          text: word.arabic,
          isArabic: true,
          isSelected: isSelected,
          isMatched: isMatched,
          isError: isError,
          fontScale: _fontScale,
          onTap: () => _handleCardTap(word: word, isLeftColumn: false),
          onDoubleTap: () {
            _speakWord(word.arabic);
            ExampleBottomSheet.show(context, word);
          },
        );
      },
    );
  }

  /// Bottom hint bar explaining double-tap deep learning feature.
  Widget _buildBottomInstructionBar(BuildContext context, GameState state) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12.0, horizontal: 16.0),
      color: isDarkMode ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.touch_app_rounded, color: Color(0xFF38BDF8), size: 18),
          const SizedBox(width: 8),
          Text(
            'Arapça kelimelere ÇİFT DOKUNARAK örnek cümleyi görün',
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w500,
              color: isDarkMode ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
            ),
          ),
        ],
      ),
    );
  }

  /// Displays modal dialog upon session completion.
  void _showSessionCompleteDialog(BuildContext context, GameState state) {
    SessionStatsDialog.show(
      context,
      gameState: state,
      onFinish: () async {
        await ref.read(gameControllerProvider.notifier).finishGame();
        ref.invalidate(memorizedCountProvider);
        ref.invalidate(difficultWordsProvider);
        ref.invalidate(categoriesProvider);
        if (mounted && context.mounted) {
          Navigator.of(context).pop();
        }
      },
      onPlayAgain: () async {
        await ref.read(gameControllerProvider.notifier).finishGame();
        ref.invalidate(memorizedCountProvider);
        ref.invalidate(difficultWordsProvider);
        ref.invalidate(categoriesProvider);
        if (mounted) {
          setState(() {
            _connectionLines = [];
          });
          ref.read(gameControllerProvider.notifier).startSession();
        }
      },
    );
  }
}
