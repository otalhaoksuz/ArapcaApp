import 'package:flutter/material.dart';
import '../models/word_model.dart';
import '../services/tts_service.dart';

/// Modal Bottom Sheet displaying in-depth vocabulary details, example sentences, and TTS playback with error handling.
class ExampleBottomSheet extends StatelessWidget {
  final Word word;

  const ExampleBottomSheet({
    required this.word,
    super.key,
  });

  /// Displays the modal bottom sheet for a given [word].
  static void show(BuildContext context, Word word) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => ExampleBottomSheet(word: word),
    );
  }

  /// Helper to trigger Arabic speech with missing TTS language dialog fallback.
  Future<void> _handleSpeak(BuildContext context, String text) async {
    await TtsService.instance.speakWithFallback(context, text);
  }

  @override
  Widget build(BuildContext context) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    final backgroundColor = isDarkMode ? const Color(0xFF0F172A) : Colors.white;
    final textColor = isDarkMode ? const Color(0xFFF8FAFC) : const Color(0xFF0F172A);
    final cardBg = isDarkMode ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9);
    final subtextColor = isDarkMode ? const Color(0xFF94A3B8) : const Color(0xFF64748B);

    return Container(
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28.0)),
        border: Border(
          top: BorderSide(color: isDarkMode ? const Color(0xFF334155) : const Color(0xFFCBD5E1), width: 1.5),
        ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 20.0),
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Drag Handle
            Center(
              child: Container(
                width: 48,
                height: 5,
                decoration: BoxDecoration(
                  color: isDarkMode ? const Color(0xFF475569) : const Color(0xFFCBD5E1),
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
            const SizedBox(height: 20),

            // Arabic Word & Audio Playback Button Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: Text(
                      word.arabic,
                      textDirection: TextDirection.rtl,
                      style: TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.bold,
                        color: textColor,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                IconButton.filledTonal(
                  onPressed: () => _handleSpeak(context, word.arabic),
                  style: IconButton.styleFrom(
                    backgroundColor: cardBg,
                    foregroundColor: const Color(0xFF38BDF8),
                  ),
                  icon: const Icon(Icons.volume_up_rounded, size: 28),
                ),
              ],
            ),

            const SizedBox(height: 8),

            // Turkish Meaning & Meta Chips (Root / Type)
            Row(
              children: [
                Expanded(
                  child: Text(
                    word.turkish,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: subtextColor,
                    ),
                  ),
                ),
                if (word.root != null) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: isDarkMode ? const Color(0xFF1E1B4B) : const Color(0xFFEEF2FF),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: const Color(0xFF6366F1)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Kök: ',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: isDarkMode ? const Color(0xFFC7D2FE) : const Color(0xFF312E81),
                          ),
                        ),
                        Text(
                          word.root!,
                          textDirection: TextDirection.rtl,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.bold,
                            color: isDarkMode ? const Color(0xFFC7D2FE) : const Color(0xFF312E81),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                ],
                if (word.type != null)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: isDarkMode ? const Color(0xFF064E3B) : const Color(0xFFECFDF5),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: const Color(0xFF10B981)),
                    ),
                    child: Text(
                      word.type!,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: isDarkMode ? const Color(0xFFA7F3D0) : const Color(0xFF065F46),
                      ),
                    ),
                  ),
              ],
            ),

            const Padding(
              padding: EdgeInsets.symmetric(vertical: 16.0),
              child: Divider(),
            ),

            // Example Sentence Header
            const Text(
              'Örnek Cümle',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: Color(0xFF38BDF8),
                letterSpacing: 0.5,
              ),
            ),

            const SizedBox(height: 12),

            // Example Sentence Card
            Container(
              padding: const EdgeInsets.all(16.0),
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: BorderRadius.circular(16.0),
                border: Border.all(color: isDarkMode ? const Color(0xFF334155) : const Color(0xFFCBD5E1)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerRight,
                          child: Text(
                            word.exampleAr ?? word.arabic,
                            textDirection: TextDirection.rtl,
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              color: textColor,
                              height: 1.5,
                            ),
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: () => _handleSpeak(context, word.exampleAr ?? word.arabic),
                        icon: const Icon(
                          Icons.play_circle_fill_rounded,
                          color: Color(0xFF38BDF8),
                          size: 32,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    word.exampleTr ?? word.turkish,
                    style: TextStyle(
                      fontSize: 15,
                      color: subtextColor,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}
