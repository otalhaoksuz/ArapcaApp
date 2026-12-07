import 'dart:math';
import 'package:confetti/confetti.dart';
import 'package:flutter/material.dart';
import '../models/game_state.dart';

/// End-of-session celebration dialog featuring dual confetti cannons and session accuracy statistics.
class SessionStatsDialog extends StatefulWidget {
  final GameState gameState;
  final VoidCallback onFinish;
  final VoidCallback onPlayAgain;

  const SessionStatsDialog({
    required this.gameState,
    required this.onFinish,
    required this.onPlayAgain,
    super.key,
  });

  /// Displays the celebration stats dialog.
  static void show(
    BuildContext context, {
    required GameState gameState,
    required VoidCallback onFinish,
    required VoidCallback onPlayAgain,
  }) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => SessionStatsDialog(
        gameState: gameState,
        onFinish: onFinish,
        onPlayAgain: onPlayAgain,
      ),
    );
  }

  @override
  State<SessionStatsDialog> createState() => _SessionStatsDialogState();
}

class _SessionStatsDialogState extends State<SessionStatsDialog> {
  late ConfettiController _confettiLeft;
  late ConfettiController _confettiRight;

  @override
  void initState() {
    super.initState();
    _confettiLeft = ConfettiController(duration: const Duration(seconds: 3));
    _confettiRight = ConfettiController(duration: const Duration(seconds: 3));

    // Trigger dual confetti blast on opening
    _confettiLeft.play();
    _confettiRight.play();
  }

  @override
  void dispose() {
    _confettiLeft.dispose();
    _confettiRight.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    final totalWords = widget.gameState.fullSessionWords.length;
    final mistakes = widget.gameState.mistakesInSession.length;
    final successCount = max(0, totalWords - mistakes);
    final successRate = totalWords > 0 ? ((successCount / totalWords) * 100).round() : 100;

    return Stack(
      alignment: Alignment.center,
      children: [
        // Left Confetti Cannon (shooting Right)
        Align(
          alignment: Alignment.centerLeft,
          child: ConfettiWidget(
            confettiController: _confettiLeft,
            blastDirection: 0, // 0 radians = Right
            emissionFrequency: 0.05,
            numberOfParticles: 25,
            maxBlastForce: 25,
            minBlastForce: 10,
            gravity: 0.2,
          ),
        ),

        // Right Confetti Cannon (shooting Left)
        Align(
          alignment: Alignment.centerRight,
          child: ConfettiWidget(
            confettiController: _confettiRight,
            blastDirection: pi, // PI radians = Left
            emissionFrequency: 0.05,
            numberOfParticles: 25,
            maxBlastForce: 25,
            minBlastForce: 10,
            gravity: 0.2,
          ),
        ),

        // Stats Dialog Card
        AlertDialog(
          backgroundColor: isDarkMode ? const Color(0xFF1E293B) : Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24.0)),
          contentPadding: const EdgeInsets.all(24.0),
          title: Column(
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFFF59E0B).withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.emoji_events_rounded, color: Color(0xFFF59E0B), size: 54),
              ),
              const SizedBox(height: 12),
              Text(
                'Tebrikler! Oturum Tamamlandı',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: isDarkMode ? const Color(0xFFF8FAFC) : const Color(0xFF0F172A),
                  fontWeight: FontWeight.bold,
                  fontSize: 20,
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Çalışma oturumunuzun sonuç özeti:',
                style: TextStyle(
                  color: isDarkMode ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 16),

              // Success Rate Banner
              Container(
                padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF38BDF8), Color(0xFF0284C7)],
                  ),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Başarı Oranı',
                      style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
                    ),
                    Text(
                      '%$successRate',
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 24),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // Detailed Stats Row
              Row(
                children: [
                  Expanded(
                    child: _buildStatItem(
                      label: 'Toplam',
                      value: '$totalWords',
                      color: const Color(0xFF38BDF8),
                      isDarkMode: isDarkMode,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _buildStatItem(
                      label: 'Doğru',
                      value: '$successCount',
                      color: const Color(0xFF10B981),
                      isDarkMode: isDarkMode,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _buildStatItem(
                      label: 'Hatalı',
                      value: '$mistakes',
                      color: const Color(0xFFEF4444),
                      isDarkMode: isDarkMode,
                    ),
                  ),
                ],
              ),
            ],
          ),
          actions: [
            OutlinedButton(
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: Color(0xFF38BDF8)),
                foregroundColor: const Color(0xFF38BDF8),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              ),
              onPressed: () {
                Navigator.of(context).pop();
                widget.onPlayAgain();
              },
              child: const Text('Tekrar Oyna', style: TextStyle(fontWeight: FontWeight.bold)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF38BDF8),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              ),
              onPressed: () {
                Navigator.of(context).pop();
                widget.onFinish();
              },
              child: const Text('Tamamla', style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildStatItem({
    required String label,
    required String value,
    required Color color,
    required bool isDarkMode,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        color: isDarkMode ? const Color(0xFF0F172A) : const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Text(value, style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 18)),
          const SizedBox(height: 2),
          Text(label, style: TextStyle(color: isDarkMode ? const Color(0xFF94A3B8) : const Color(0xFF64748B), fontSize: 12)),
        ],
      ),
    );
  }
}
