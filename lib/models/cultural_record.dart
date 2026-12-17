import 'dart:convert';

class CulturalModule {
  final String id;
  final String title;
  final String description;
  final String category;
  final String icon;
  final List<CulturalField> fields;

  const CulturalModule({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    required this.icon,
    required this.fields,
  });

  static const all = [
    CulturalModule(
      id: 'manuscripts',
      title: 'Manuskrip & Naskah Kuno',
      description: 'Naskah, transkripsi, terjemahan, dan kondisi koleksi.',
      category: 'Manuskrip',
      icon: 'history_edu',
      fields: [
        CulturalField('material', 'Bahan naskah'),
        CulturalField('source_language', 'Bahasa sumber'),
        CulturalField('transcription', 'Transkripsi'),
        CulturalField('translation_id', 'Terjemahan Bahasa Indonesia'),
        CulturalField('translation_en', 'Terjemahan Bahasa Inggris'),
        CulturalField('physical_condition', 'Kondisi fisik'),
        CulturalField('repository', 'Tempat penyimpanan'),
        CulturalField('collection_code', 'Nomor koleksi'),
        CulturalField('verification_status', 'Status verifikasi data'),
        CulturalField('source_reference', 'Sumber / referensi'),
      ],
    ),
    CulturalModule(
      id: 'cultural_heritage',
      title: 'Cagar Budaya',
      description: 'Benda, bangunan, struktur, situs, dan kawasan.',
      category: 'Cagar Budaya',
      icon: 'account_balance',
      fields: [
        CulturalField(
          'heritage_class',
          'Klasifikasi (sesuai UU No. 11/2010)',
        ),
        CulturalField('designation_status', 'Status penetapan'),
        CulturalField('decree_number', 'Nomor SK'),
        CulturalField('boundary_geojson', 'Batas kawasan (GeoJSON)'),
        CulturalField('history', 'Sejarah situs'),
        CulturalField('verification_status', 'Status verifikasi data'),
        CulturalField('source_reference', 'Sumber / referensi'),
      ],
    ),
    CulturalModule(
      id: 'intangible_heritage',
      title: 'WBTB',
      description: 'Inventarisasi sepuluh Objek Pemajuan Kebudayaan.',
      category: 'WBTB',
      icon: 'theater_comedy',
      fields: [
        CulturalField('opk_category', 'Kategori OPK'),
        CulturalField('wbtb_status', 'Status penetapan WBTB Indonesia'),
        CulturalField('decree_number', 'Nomor penetapan'),
        CulturalField('practitioners', 'Pelaku / komunitas'),
        CulturalField('transmission', 'Cara pewarisan'),
        CulturalField('verification_status', 'Status verifikasi data'),
        CulturalField('source_reference', 'Sumber / referensi'),
      ],
    ),
    CulturalModule(
      id: 'language_literature',
      title: 'Bahasa, Aksara & Sastra',
      description: 'Glosarium, Aksara Sunda, paribasa, pupuh, dan folklor.',
      category: 'Bahasa & Sastra',
      icon: 'translate',
      fields: [
        CulturalField('entry_type', 'Jenis entri'),
        CulturalField('local_term', 'Kosakata / dialek'),
        CulturalField('meaning_id', 'Makna Bahasa Indonesia'),
        CulturalField('meaning_en', 'Makna Bahasa Inggris'),
        CulturalField('sundanese_script', 'Aksara Sunda'),
        CulturalField('proverb', 'Paribasa'),
        CulturalField('pupuh', 'Pupuh'),
        CulturalField('folklore', 'Cerita rakyat / folklor'),
        CulturalField('verification_status', 'Status verifikasi data'),
        CulturalField('source_reference', 'Sumber / referensi'),
      ],
    ),
    CulturalModule(
      id: 'traditional_games',
      title: 'Permainan & Olahraga',
      description: 'Permainan rakyat, aturan, alat, dan nilai filosofis.',
      category: 'Permainan & Olahraga',
      icon: 'sports_kabaddi',
      fields: [
        CulturalField('how_to_play', 'Tata cara bermain'),
        CulturalField('materials', 'Bahan alat permainan'),
        CulturalField('philosophical_value', 'Nilai filosofis'),
        CulturalField('verification_status', 'Status verifikasi data'),
        CulturalField('source_reference', 'Sumber / referensi'),
      ],
    ),
    CulturalModule(
      id: 'traditional_knowledge',
      title: 'Pengetahuan & Teknologi',
      description: 'Pengetahuan lokal, pertanian, arsitektur, dan kerajinan.',
      category: 'Pengetahuan & Teknologi',
      icon: 'architecture',
      fields: [
        CulturalField('knowledge_type', 'Jenis pengetahuan'),
        CulturalField('process', 'Proses / tahapan'),
        CulturalField('materials', 'Bahan dan peralatan'),
        CulturalField('community_role', 'Peran komunitas'),
        CulturalField('philosophical_value', 'Nilai dan makna'),
        CulturalField('verification_status', 'Status verifikasi data'),
        CulturalField('source_reference', 'Sumber / referensi'),
      ],
    ),
  ];

  static CulturalModule? fromId(String id) {
    for (final module in all) {
      if (module.id == id) return module;
    }
    return null;
  }
}

class CulturalField {
  final String key;
  final String label;

  const CulturalField(this.key, this.label);
}

const _nonTranslatableCulturalFieldKeys = {
  'boundary_geojson',
  'collection_code',
  'decree_number',
  'source_reference',
  'sundanese_script',
  'translation_en',
};

bool isTranslatableCulturalField(String key) =>
    !_nonTranslatableCulturalFieldKeys.contains(key);

class CulturalRecord {
  final int id;
  final String moduleId;
  final String title;
  final String description;
  final String location;
  final double? latitude;
  final double? longitude;
  final List<String> imageUrls;
  final Map<String, String> details;
  final DateTime? updatedAt;

  const CulturalRecord({
    required this.id,
    required this.moduleId,
    required this.title,
    required this.description,
    this.location = '',
    this.latitude,
    this.longitude,
    this.imageUrls = const [],
    this.details = const {},
    this.updatedAt,
  });

  factory CulturalRecord.fromMap(Map<String, Object?> map) {
    final rawDetails = map['details'];
    final details = rawDetails is Map
        ? rawDetails
            .map((key, value) => MapEntry(key.toString(), value.toString()))
        : <String, String>{};
    final rawImages = map['image_urls'];
    final images = rawImages is List
        ? rawImages.map((value) => value.toString()).toList()
        : <String>[];
    return CulturalRecord(
      id: (map['id'] as num).toInt(),
      moduleId: map['module_id'] as String,
      title: map['title'] as String,
      description: (map['description'] as String?) ?? '',
      location: (map['location'] as String?) ?? '',
      latitude: (map['latitude'] as num?)?.toDouble(),
      longitude: (map['longitude'] as num?)?.toDouble(),
      imageUrls: images,
      details: details,
      updatedAt: _parseDate(map['updated_at']),
    );
  }

  factory CulturalRecord.fromLocalMap(Map<String, Object?> map) {
    final row = Map<String, Object?>.from(map);
    row['details'] = jsonDecode(map['details_json'] as String) as Object?;
    row['image_urls'] = jsonDecode(map['image_urls_json'] as String) as Object?;
    return CulturalRecord.fromMap(row);
  }

  Map<String, Object?> toMap() => {
        'id': id,
        'module_id': moduleId,
        'title': title,
        'description': description,
        'location': location,
        'latitude': latitude,
        'longitude': longitude,
        'image_urls': imageUrls,
        'details': details,
        'updated_at': updatedAt?.toUtc().toIso8601String(),
      };

  Map<String, Object?> toLocalMap() => {
        'id': id,
        'module_id': moduleId,
        'title': title,
        'description': description,
        'location': location,
        'latitude': latitude,
        'longitude': longitude,
        'image_urls_json': jsonEncode(imageUrls),
        'details_json': jsonEncode(details),
        'updated_at': updatedAt?.toUtc().toIso8601String(),
      };

  static DateTime? _parseDate(Object? value) {
    if (value is DateTime) return value;
    if (value is String && value.isNotEmpty) return DateTime.tryParse(value);
    return null;
  }
}
