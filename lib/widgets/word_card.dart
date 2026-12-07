import 'package:flutter/material.dart';
import '../models/word_model.dart';

/// Reusable vocabulary card component with FittedBox overflow protection and Light/Dark theme support.
class WordCard extends StatelessWidget {
  final Word word;
  final String text;
  final bool isArabic;
  final bool isSelected;
  final bool isMatched;
  final bool isError;
  final VoidCallback onTap;
  final VoidCallback? onDoubleTap;
  final GlobalKey cardKey;
  final double fontScale;

  const WordCard({
    required this.cardKey,
    required this.word,
    required this.text,
    required this.isArabic,
    required this.isSelected,
    required this.isMatched,
    required this.isError,
    required this.onTap,
    this.onDoubleTap,
    this.fontScale = 1.0,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    // Theme-adaptive colors for state priority: Error > Matched > Selected > Default
    Color backgroundColor;
    Color borderColor;
    Color textColor;
    List<BoxShadow> boxShadow;

    if (isError) {
      backgroundColor = isDarkMode ? const Color(0xFF450A0A) : const Color(0xFFFEF2F2);
      borderColor = const Color(0xFFEF4444);
      textColor = isDarkMode ? const Color(0xFFFCA5A5) : const Color(0xFF991B1B);
      boxShadow = [
        BoxShadow(
          color: const Color(0xFFEF4444).withValues(alpha: 0.35),
          blurRadius: 10,
          spreadRadius: 1,
        ),
      ];
    } else if (isMatched) {
      backgroundColor = isDarkMode ? const Color(0xFF064E3B) : const Color(0xFFECFDF5);
      borderColor = const Color(0xFF10B981);
      textColor = isDarkMode ? const Color(0xFFA7F3D0) : const Color(0xFF065F46);
      boxShadow = [
        BoxShadow(
          color: const Color(0xFF10B981).withValues(alpha: 0.3),
          blurRadius: 8,
          spreadRadius: 1,
        ),
      ];
    } else if (isSelected) {
      backgroundColor = isDarkMode ? const Color(0xFF1E1B4B) : const Color(0xFFEEF2FF);
      borderColor = const Color(0xFF6366F1);
      textColor = isDarkMode ? const Color(0xFFC7D2FE) : const Color(0xFF312E81);
      boxShadow = [
        BoxShadow(
          color: const Color(0xFF6366F1).withValues(alpha: 0.4),
          blurRadius: 12,
          spreadRadius: 2,
        ),
      ];
    } else {
      backgroundColor = isDarkMode ? const Color(0xFF1E293B) : const Color(0xFFF8FAFC);
      borderColor = isDarkMode ? const Color(0xFF334155) : const Color(0xFFE2E8F0);
      textColor = isDarkMode ? const Color(0xFFF8FAFC) : const Color(0xFF0F172A);
      boxShadow = [
        BoxShadow(
          color: isDarkMode ? Colors.black.withValues(alpha: 0.2) : const Color(0xFF64748B).withValues(alpha: 0.1),
          blurRadius: 4,
          offset: const Offset(0, 2),
        ),
      ];
    }

    return Container(
      key: cardKey,
      margin: const EdgeInsets.symmetric(vertical: 6.0, horizontal: 4.0),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: isMatched ? null : onTap,
          onDoubleTap: isMatched ? null : onDoubleTap,
          borderRadius: BorderRadius.circular(16.0),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeInOut,
            padding: EdgeInsets.symmetric(
              horizontal: 12.0,
              vertical: 14.0 * fontScale,
            ),
            decoration: BoxDecoration(
              color: backgroundColor,
              borderRadius: BorderRadius.circular(16.0),
              border: Border.all(color: borderColor, width: isSelected || isMatched || isError ? 2.5 : 1.2),
              boxShadow: boxShadow,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: isArabic ? Alignment.centerRight : Alignment.centerLeft,
                    child: Text(
                      text,
                      textAlign: TextAlign.center,
                      textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
                      maxLines: 2,
                      style: TextStyle(
                        fontSize: isArabic ? (20.0 * fontScale) : (15.0 * fontScale),
                        fontWeight: isArabic ? FontWeight.bold : FontWeight.w600,
                        color: textColor,
                        height: isArabic ? 1.5 : 1.2,
                      ),
                    ),
                  ),
                ),
                if (isMatched) ...[
                  const SizedBox(width: 6),
                  Icon(
                    Icons.check_circle_rounded,
                    color: const Color(0xFF10B981),
                    size: 18 * fontScale,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
