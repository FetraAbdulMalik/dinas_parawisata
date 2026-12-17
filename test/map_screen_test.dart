import 'package:flutter_test/flutter_test.dart';
import 'package:guriang_garut/models/cultural_record.dart';
import 'package:guriang_garut/models/destination.dart';
import 'package:guriang_garut/screens/map_screen.dart';

Destination _destination(String category) => Destination(
      id: 1,
      name: 'Warisan Garut',
      category: category,
      location: 'Garut',
      description: '',
      history: '',
      latitude: null,
      longitude: null,
    );

void main() {
  test('maps all OPK destination categories to their map filter category', () {
    const categories = [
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
    ];

    for (final category in categories) {
      expect(
        mapOpkCategoryForDestination(_destination(category), null),
        category,
      );
    }
  });

  test('uses an OPK record category before its destination category', () {
    const record = CulturalRecord(
      id: 1,
      moduleId: 'intangible_heritage',
      title: 'Warisan Garut',
      description: '',
      details: {'opk_category': 'Ritus'},
    );

    expect(
      mapOpkCategoryForDestination(_destination('Seni'), record),
      'Ritus',
    );
  });

  test('maps broad WBTB destinations to their legacy default OPK category', () {
    expect(mapOpkCategoryForDestination(_destination('WBTB'), null), 'Seni');
  });
}
