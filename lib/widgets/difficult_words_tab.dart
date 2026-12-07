import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/game_providers.dart';

import '../screens/matching_screen.dart';
import '../services/tts_service.dart';
import '../widgets/example_bottom_sheet.dart';

/// Tab view displaying difficult vocabulary words (wrong_count > 0 AND consecutive_correct < 3).
class DifficultWordsTab extends ConsumerWidget {
  const DifficultWordsTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final difficultAsync = ref.watch(difficultWordsProvider);
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    return difficultAsync.when(
      data: (items) {
        if (items.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(32.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: const Color(0xFF10B981).withValues(alpha: 0.15),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.check_circle_outline_rounded, color: Color(0xFF10B981), size: 64),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'Harika! Zorlandığınız Kelime Yok',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: isDarkMode ? const Color(0xFFF8FAFC) : const Color(0xFF0F172A),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Tüm kelimelerde yüksek başarı sağladınız veya henüz hata yapmadınız.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13,
                      color: isDarkMode ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
                    ),
                  ),
                ],
              ),
            ),
          );
        }

        return ListView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 16.0),
          children: [
            // Start Targeted Practice Banner
            Container(
              padding: const EdgeInsets.all(16.0),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFFDC2626), Color(0xFF991B1B)],
                ),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                children: [
                  const Icon(Icons.psychology_rounded, color: Colors.white, size: 36),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${items.length} Zor Kelime Var',
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
                        ),
                        const SizedBox(height: 2),
                        const Text(
                          'Özel pratik seansı başlatın',
                          style: TextStyle(color: Colors.white70, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: const Color(0xFF991B1B),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    onPressed: () {
                      ref.read(gameControllerProvider.notifier).startDifficultSession();
                      Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const MatchingScreen()),
                      );
                    },
                    child: const Text('Başlat', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // List of Difficult Words
            ...items.map((item) {
              final word = item.word;
              final progress = item.progress;

              return Container(
                margin: const EdgeInsets.only(bottom: 12.0),
                decoration: BoxDecoration(
                  color: isDarkMode ? const Color(0xFF1E293B) : Colors.white,
                  borderRadius: BorderRadius.circular(16.0),
                  border: Border.all(
                    color: isDarkMode ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.05),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  title: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        word.arabic,
                        textDirection: TextDirection.rtl,
                        style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                      ),
                      IconButton(
                        icon: const Icon(Icons.volume_up_rounded, color: Color(0xFF38BDF8)),
                        onPressed: () {
                          TtsService.instance.speakArabic(word.arabic);
                        },
                      ),
                    ],
                  ),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        word.turkish,
                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Chip(
                            padding: EdgeInsets.zero,
                            backgroundColor: const Color(0xFFEF4444).withValues(alpha: 0.15),
                            side: BorderSide.none,
                            label: Text(
                              'Hata: ${progress.wrongCount}',
                              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFFEF4444)),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Chip(
                            padding: EdgeInsets.zero,
                            backgroundColor: const Color(0xFF38BDF8).withValues(alpha: 0.15),
                            side: BorderSide.none,
                            label: Text(
                              'Seri: ${progress.consecutiveCorrect} / 3',
                              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF38BDF8)),
                            ),
                          ),
                          if (word.root != null) ...[
                            const SizedBox(width: 8),
                            Chip(
                              padding: EdgeInsets.zero,
                              backgroundColor: const Color(0xFF6366F1).withValues(alpha: 0.15),
                              side: BorderSide.none,
                              label: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Text(
                                    'Kök: ',
                                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF6366F1)),
                                  ),
                                  Text(
                                    word.root!,
                                    textDirection: TextDirection.rtl,
                                    style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF6366F1)),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                  onTap: () {
                    ExampleBottomSheet.show(context, word);
                  },
                ),
              );
            }),
          ],
        );
      },
      loading: () => const Center(child: CircularProgressIndicator(color: Color(0xFF38BDF8))),
      error: (err, stack) => Center(child: Text('Hata: $err')),
    );
  }
}
