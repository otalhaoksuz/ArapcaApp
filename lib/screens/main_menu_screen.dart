import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/category_model.dart';
import '../providers/game_providers.dart';
import '../widgets/category_card.dart';
import '../widgets/difficult_words_tab.dart';
import 'matching_screen.dart';
import 'profile_screen.dart';

/// Main Menu Dashboard screen featuring dynamic category grid, difficult words tab, and Profile navigation.
class MainMenuScreen extends ConsumerWidget {
  const MainMenuScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final categoriesAsync = ref.watch(categoriesProvider);
    final theme = Theme.of(context);
    final isDarkMode = theme.brightness == Brightness.dark;

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: theme.scaffoldBackgroundColor,
        body: SafeArea(
          child: NestedScrollView(
            headerSliverBuilder: (context, innerBoxIsScrolled) {
              return [
                SliverAppBar(
                  expandedHeight: 160.0,
                  floating: false,
                  pinned: true,
                  backgroundColor: theme.colorScheme.surface,
                  elevation: 0,
                  actions: [
                    IconButton(
                      icon: const Icon(Icons.person_rounded, size: 28),
                      tooltip: 'Profilim & İstatistikler',
                      onPressed: () {
                        ref.invalidate(memorizedCountProvider);
                        ref.invalidate(difficultWordsProvider);
                        Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => const ProfileScreen()),
                        );
                      },
                    ),
                    const SizedBox(width: 8),
                  ],
                  flexibleSpace: FlexibleSpaceBar(
                    centerTitle: false,
                    titlePadding: const EdgeInsets.only(left: 20.0, bottom: 62.0),
                    title: Text(
                      'Arapça Kelime Öğren',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: isDarkMode ? const Color(0xFFF8FAFC) : const Color(0xFF0F172A),
                      ),
                    ),
                  ),
                  bottom: TabBar(
                    indicatorColor: const Color(0xFF38BDF8),
                    indicatorWeight: 3.0,
                    labelColor: const Color(0xFF38BDF8),
                    unselectedLabelColor: isDarkMode ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
                    labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                    tabs: const [
                      Tab(
                        icon: Icon(Icons.dashboard_rounded),
                        text: 'Tüm Kelimeler',
                      ),
                      Tab(
                        icon: Icon(Icons.warning_amber_rounded),
                        text: 'Zorlandıklarımız',
                      ),
                    ],
                  ),
                ),
              ];
            },
            body: TabBarView(
              children: [
                // Tab 1: Category Grid
                categoriesAsync.when(
                  data: (categories) => CustomScrollView(
                    physics: const BouncingScrollPhysics(),
                    slivers: [
                      const SliverToBoxAdapter(child: SizedBox(height: 16)),
                      _buildCategoryGrid(context, ref, categories),
                      const SliverToBoxAdapter(child: SizedBox(height: 24)),
                    ],
                  ),
                  loading: () => const Center(
                    child: CircularProgressIndicator(color: Color(0xFF38BDF8)),
                  ),
                  error: (err, stack) => Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.cloud_off_rounded, color: Color(0xFFEF4444), size: 48),
                        const SizedBox(height: 12),
                        const Text('Veritabanı yüklenemedi'),
                        const SizedBox(height: 16),
                        ElevatedButton(
                          onPressed: () => ref.refresh(categoriesProvider),
                          child: const Text('Yeniden Deneyin'),
                        ),
                      ],
                    ),
                  ),
                ),

                // Tab 2: Difficult Words List
                const DifficultWordsTab(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Builds 2-column SliverGrid of category cards.
  Widget _buildCategoryGrid(BuildContext context, WidgetRef ref, List<CategoryInfo> categories) {
    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0),
      sliver: SliverGrid(
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          mainAxisSpacing: 16.0,
          crossAxisSpacing: 16.0,
          childAspectRatio: 0.85,
        ),
        delegate: SliverChildBuilderDelegate(
          (context, index) {
            final category = categories[index];
            return CategoryCard(
              category: category,
              onTap: () {
                ref.read(gameControllerProvider.notifier).startSession(
                      category: category.filterValue,
                    );

                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (context) => const MatchingScreen(),
                  ),
                );
              },
            );
          },
          childCount: categories.length,
        ),
      ),
    );
  }
}
