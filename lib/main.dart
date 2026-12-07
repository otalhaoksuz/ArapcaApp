import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'database/database_helper.dart';
import 'screens/main_menu_screen.dart';
import 'services/tts_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize SQLite database and seed initial vocabulary data from assets/words.json
  final dbHelper = DatabaseHelper.instance;
  await dbHelper.database;
  await dbHelper.seedDatabaseFromJson();

  // Pre-initialize TTS engine
  await TtsService.instance.init();

  runApp(const ProviderScope(child: ArabicVocabularyApp()));
}

class ArabicVocabularyApp extends StatelessWidget {
  const ArabicVocabularyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Güzel Kadınlar İçin Arapça Kelime Ezber',
      debugShowCheckedModeBanner: false,

      // Light Theme configuration
      theme: ThemeData.light().copyWith(
        scaffoldBackgroundColor: const Color(0xFFF8FAFC),
        colorScheme: const ColorScheme.light(
          primary: Color(0xFF0284C7),
          secondary: Color(0xFF10B981),
          surface: Color(0xFFFFFFFF),
        ),
      ),

      // Dark Theme configuration
      darkTheme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF0F172A),
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFF38BDF8),
          secondary: Color(0xFF10B981),
          surface: Color(0xFF1E293B),
        ),
      ),

      // System adaptive theme mode
      themeMode: ThemeMode.system,
      home: const MainMenuScreen(),
    );
  }
}
