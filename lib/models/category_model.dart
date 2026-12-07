import 'package:flutter/material.dart';

/// Model representing a vocabulary category/type and its word count for dashboard selection.
class CategoryInfo {
  final String name;
  final int wordCount;
  final String? filterValue;
  final IconData iconData;
  final List<Color> gradientColors;

  const CategoryInfo({
    required this.name,
    required this.wordCount,
    this.filterValue,
    this.iconData = Icons.style_rounded,
    this.gradientColors = const [Color(0xFF0F172A), Color(0xFF1E293B)],
  });

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is CategoryInfo &&
        other.name == name &&
        other.wordCount == wordCount &&
        other.filterValue == filterValue;
  }

  @override
  int get hashCode => Object.hash(name, wordCount, filterValue);

  @override
  String toString() => 'CategoryInfo(name: $name, wordCount: $wordCount, filterValue: $filterValue)';
}
