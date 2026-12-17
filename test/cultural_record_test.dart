import 'package:flutter_test/flutter_test.dart';
import 'package:guriang_garut/models/cultural_record.dart';

void main() {
  test('exposes the six cultural catalog modules', () {
    expect(CulturalModule.all.map((module) => module.id), [
      'manuscripts',
      'cultural_heritage',
      'intangible_heritage',
      'language_literature',
      'traditional_games',
      'traditional_knowledge',
    ]);
    expect(
      CulturalModule.fromId('intangible_heritage')!
          .fields
          .map((field) => field.label),
      contains('Status penetapan WBTB Indonesia'),
    );
    for (final module in CulturalModule.all) {
      expect(
        module.fields.map((field) => field.key),
        containsAll(['verification_status', 'source_reference']),
      );
    }
  });

  test('round-trips cultural data through the local cache format', () {
    final record = CulturalRecord(
      id: 12,
      moduleId: 'manuscripts',
      title: 'Koleksi naskah',
      description: 'Catatan koleksi',
      location: 'Garut',
      latitude: -7.1,
      longitude: 107.9,
      imageUrls: const ['https://example.test/manuscript.jpg'],
      details: const {
        'material': 'Daluang',
        'physical_condition': 'Baik',
      },
      updatedAt: DateTime.utc(2026, 10, 20),
    );

    final restored = CulturalRecord.fromLocalMap(record.toLocalMap());
    expect(restored.id, record.id);
    expect(restored.moduleId, record.moduleId);
    expect(restored.title, record.title);
    expect(restored.imageUrls, record.imageUrls);
    expect(restored.details, record.details);
    expect(restored.latitude, record.latitude);
    expect(restored.longitude, record.longitude);
  });

  test('keeps identifiers and structured cultural fields untranslated', () {
    expect(isTranslatableCulturalField('source_reference'), isFalse);
    expect(isTranslatableCulturalField('boundary_geojson'), isFalse);
    expect(isTranslatableCulturalField('decree_number'), isFalse);
    expect(isTranslatableCulturalField('history'), isTrue);
  });
}
