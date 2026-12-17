import 'package:flutter_test/flutter_test.dart';
import 'package:guriang_garut/models/cultural_record.dart';
import 'package:guriang_garut/models/destination.dart';
import 'package:guriang_garut/utils/cultural_category_icons.dart';

void main() {
  test('nature destination categories are recognized case-insensitively', () {
    for (final category in [
      'Alam',
      ' Gunung ',
      'DANAU',
      'Kawah',
      'Laut',
      'Air Terjun',
      'Lubuk',
    ]) {
      expect(isNatureDestinationCategory(category), isTrue);
    }
  });

  test('non-nature destination categories remain available', () {
    expect(isNatureDestinationCategory('Cagar Budaya'), isFalse);
    expect(isNatureDestinationCategory('Warisan Budaya Tak Benda'), isFalse);
  });

  test('destination categories match the home cultural catalog', () {
    expect(
      culturalDestinationCategories,
      CulturalModule.all.map((module) => module.title).toList(),
    );
    for (final category in culturalDestinationCategories) {
      expect(isCulturalDestinationCategory(category), isTrue);
    }
    expect(canonicalCulturalDestinationCategory('Warisan Budaya Tak Benda'),
        'WBTB');
    expect(canonicalCulturalDestinationCategory('Budaya'), 'Cagar Budaya');
    expect(isCulturalDestinationCategory('Alam'), isFalse);
    expect(isCulturalDestinationCategory('Air Terjun'), isFalse);
  });

  test('admin destination categories use current heritage and OPK labels', () {
    expect(destinationEditorCategories, [
      'Objek Diduga Cagar Budaya',
      'Tradisi Lisan',
      'Manuskrip',
      'Adat Istiadat',
      'Ritus',
      'Pengetahuan Tradisional',
      'Teknologi Tradisional',
      'Seni',
      'Bahasa',
      'Permainan Rakyat',
      'Olahraga Tradisional',
    ]);
    expect(
      canonicalDestinationEditorCategory('Manuskrip & Naskah Kuno'),
      'Manuskrip',
    );
    expect(
      canonicalCulturalDestinationCategory('Teknologi Tradisional'),
      'Pengetahuan & Teknologi',
    );
  });

  test('each cultural destination category has a distinct map icon', () {
    final icons =
        culturalDestinationCategories.map(culturalCategoryIcon).toSet();
    final markers =
        culturalDestinationCategories.map(culturalCategoryMarker).toSet();
    final colors =
        culturalDestinationCategories.map(culturalCategoryColor).toSet();

    expect(icons.length, culturalDestinationCategories.length);
    expect(markers.length, culturalDestinationCategories.length);
    expect(colors.length, culturalDestinationCategories.length);
  });
}
