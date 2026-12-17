import 'package:flutter/material.dart';

import '../models/destination.dart';

IconData culturalCategoryIcon(String category) {
  final canonical = canonicalCulturalDestinationCategory(category);
  return switch (canonical) {
    'Manuskrip & Naskah Kuno' => Icons.menu_book_outlined,
    'Cagar Budaya' => Icons.account_balance_outlined,
    'WBTB' => Icons.theater_comedy_outlined,
    'Bahasa, Aksara & Sastra' => Icons.translate_outlined,
    'Permainan & Olahraga' => Icons.sports_kabaddi_outlined,
    'Pengetahuan & Teknologi' => Icons.architecture_outlined,
    _ => Icons.location_on_outlined,
  };
}

String culturalCategoryMarker(String category) {
  final canonical = canonicalCulturalDestinationCategory(category);
  return switch (canonical) {
    'Manuskrip & Naskah Kuno' => '📜',
    'Cagar Budaya' => '🏛️',
    'WBTB' => '🎭',
    'Bahasa, Aksara & Sastra' => '🔤',
    'Permainan & Olahraga' => '🪁',
    'Pengetahuan & Teknologi' => '⚙️',
    _ => '📍',
  };
}

Color culturalCategoryColor(String category) {
  final canonical = canonicalCulturalDestinationCategory(category);
  return switch (canonical) {
    'Manuskrip & Naskah Kuno' => const Color(0xFF795548),
    'Cagar Budaya' => const Color(0xFF1B5E20),
    'WBTB' => const Color(0xFF7B1FA2),
    'Bahasa, Aksara & Sastra' => const Color(0xFF1565C0),
    'Permainan & Olahraga' => const Color(0xFFE65100),
    'Pengetahuan & Teknologi' => const Color(0xFF00838F),
    _ => const Color(0xFF455A64),
  };
}
