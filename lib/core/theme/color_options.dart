// Colors and icons for wallets and categories.
import 'package:flutter/material.dart';

class ColorOption {
  const ColorOption(this.name, this.key, this.light, this.dark);

  final String name;

  /// Value saved in the database.
  final String key;

  final Color light;
  final Color dark;

  Color of(Brightness b) => b == Brightness.dark ? dark : light;
}

/// One palette for both wallets and categories.
const List<ColorOption> colorOptions = [
  ColorOption('Indigo', '#6254E8', Color(0xFF6254E8), Color(0xFF9B8CFF)),
  ColorOption('Green', '#16A34A', Color(0xFF16A34A), Color(0xFF4ADE80)),
  ColorOption('Amber', '#F59E0B', Color(0xFFD97706), Color(0xFFFBBF24)),
  ColorOption('Red', '#EF4444', Color(0xFFEF4444), Color(0xFFF87171)),
  ColorOption('Sky', '#0EA5E9', Color(0xFF0284C7), Color(0xFF38BDF8)),
  ColorOption('Teal', '#14B8A6', Color(0xFF0D9488), Color(0xFF2DD4BF)),
  ColorOption('Pink', '#EC4899', Color(0xFFEC4899), Color(0xFFF472B6)),
  ColorOption('Slate', '#64748B', Color(0xFF64748B), Color(0xFF94A3B8)),
  ColorOption('Blue', '#3B82F6', Color(0xFF2563EB), Color(0xFF60A5FA)),
  ColorOption('Purple', '#A855F7', Color(0xFF9333EA), Color(0xFFC084FC)),
  ColorOption('Olive', '#84CC16', Color(0xFF4D7C0F), Color(0xFFA3E635)),
  ColorOption('Brown', '#A1714F', Color(0xFF8D5A3B), Color(0xFFD6A37E)),
  ColorOption('Graphite', '#374151', Color(0xFF374151), Color(0xFFD1D5DB)),
  ColorOption('Maroon', '#881337', Color(0xFF881337), Color(0xFFFDA4AF)),
  ColorOption('Orange', '#EA580C', Color(0xFFEA580C), Color(0xFFFB923C)),
  ColorOption('Navy', '#1E3A8A', Color(0xFF1E3A8A), Color(0xFFA5B4FC)),
];

/// Saved hex keys for the shared color picker.
final List<String> colorHexOptions = List<String>.unmodifiable(
  colorOptions.map((option) => option.key),
);

/// Returns [preferred] if it is free, else the first free option.
/// If every option is taken, returns the least used one.
/// [usedByOthers]: keys of the other items in the same module, including
/// inactive ones. Leave out the item being edited and subcategories.
String pickUnused(
  Iterable<String> options,
  Iterable<String?> usedByOthers, {
  String? preferred,
}) {
  final count = {for (final o in options) o: 0};
  for (final k in usedByOthers) {
    if (k != null && count.containsKey(k)) count[k] = count[k]! + 1;
  }
  if (preferred != null && count[preferred] == 0) return preferred;
  return count.keys.reduce((a, b) => count[b]! < count[a]! ? b : a);
}
