import 'package:android_intent_plus/android_intent.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// Modal dialog informing the user when Arabic TTS language pack is missing, with direct Intent to Android TTS settings.
class TtsMissingDialog extends StatelessWidget {
  const TtsMissingDialog({super.key});

  /// Displays the dialog if context is valid and mounted.
  static Future<void> show(BuildContext context) async {
    return showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (context) => const TtsMissingDialog(),
    );
  }

  /// Opens the native Android Text-To-Speech (TTS) settings screen.
  Future<void> _openTtsSettings(BuildContext context) async {
    Navigator.of(context).pop();
    if (defaultTargetPlatform == TargetPlatform.android) {
      try {
        const intent = AndroidIntent(
          action: 'com.android.settings.TTS_SETTINGS',
        );
        await intent.launch();
      } catch (e) {
        debugPrint('Could not open Android TTS settings intent: $e');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24.0)),
      backgroundColor: isDarkMode ? const Color(0xFF1E293B) : Colors.white,
      titlePadding: const EdgeInsets.fromLTRB(24, 24, 24, 12),
      contentPadding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
      actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      title: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFFF59E0B).withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.record_voice_over_rounded,
              color: Color(0xFFF59E0B),
              size: 28,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              'Ses Paketi Gerekli',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: isDarkMode ? const Color(0xFFF8FAFC) : const Color(0xFF0F172A),
              ),
            ),
          ),
        ],
      ),
      content: Text(
        'Arapça telaffuzları duyabilmek için cihazınızın Metin Okuma (TTS) ayarlarından Arapça dil paketini indirmeniz gerekmektedir.',
        style: TextStyle(
          fontSize: 14.5,
          height: 1.45,
          color: isDarkMode ? const Color(0xFF94A3B8) : const Color(0xFF475569),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          style: TextButton.styleFrom(
            foregroundColor: isDarkMode ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
          ),
          child: const Text('İptal', style: TextStyle(fontWeight: FontWeight.w600)),
        ),
        ElevatedButton(
          onPressed: () => _openTtsSettings(context),
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF0284C7),
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
          ),
          child: const Text('Ayarlara Git', style: TextStyle(fontWeight: FontWeight.bold)),
        ),
      ],
    );
  }
}
