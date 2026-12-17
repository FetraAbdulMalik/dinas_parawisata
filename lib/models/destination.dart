const natureDestinationCategories = {
  'alam',
  'gunung',
  'danau',
  'kawah',
  'laut',
  'air terjun',
  'lubuk',
};

const culturalDestinationCategories = [
  'Manuskrip & Naskah Kuno',
  'Cagar Budaya',
  'WBTB',
  'Bahasa, Aksara & Sastra',
  'Permainan & Olahraga',
  'Pengetahuan & Teknologi',
];

const opkDestinationCategories = [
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

const destinationEditorCategories = [
  'Objek Diduga Cagar Budaya',
  ...opkDestinationCategories,
];

const culturalHeritageClassifications = [
  'Benda',
  'Bangunan',
  'Struktur',
  'Situs',
  'Kawasan',
];

const opkDesignationStatuses = [
  'OPK',
  'Ditetapkan WBTB',
];

const culturalHeritageDesignationStatuses = [
  'Ditetapkan CB',
  'Peringkat Kabupaten',
  'Peringkat Provinsi',
  'Peringkat Nasional',
  'Belum ditetapkan',
  'Perlu verifikasi',
];

String? normalizeCulturalHeritageDesignationStatus(String? status) =>
    switch (status?.trim()) {
      null || '' => null,
      'Kabupaten' ||
      'Ditetapkan Kabupaten' =>
        'Peringkat Kabupaten',
      'Provinsi' ||
      'Ditetapkan Provinsi' =>
        'Peringkat Provinsi',
      'Nasional' ||
      'Ditetapkan Nasional' =>
        'Peringkat Nasional',
      final value => value,
    };

String opkDesignationStatusLabel(String status) => switch (status) {
      'Kabupaten' ||
      'Ditetapkan Kabupaten' ||
      'Peringkat Kabupaten' ||
      'Provinsi' ||
      'Ditetapkan Provinsi' ||
      'Peringkat Provinsi' ||
      'Nasional' ||
      'Ditetapkan Nasional' ||
      'Peringkat Nasional' ||
      '' =>
        'OPK',
      'Ditetapkan sebagai WBTB Indonesia' => 'Ditetapkan WBTB',
      _ => status,
    };

bool isNatureDestinationCategory(String category) =>
    natureDestinationCategories.contains(category.trim().toLowerCase());

String? canonicalCulturalDestinationCategory(String category) {
  final normalized = category.trim().toLowerCase();
  for (final candidate in culturalDestinationCategories) {
    if (candidate.toLowerCase() == normalized) return candidate;
  }
  return switch (normalized) {
    'budaya' => 'Cagar Budaya',
    'warisan budaya tak benda' => 'WBTB',
    'objek diduga cagar budaya' => 'Cagar Budaya',
    'tradisi lisan' || 'adat istiadat' || 'ritus' || 'seni' => 'WBTB',
    'manuskrip' => 'Manuskrip & Naskah Kuno',
    'pengetahuan tradisional' ||
    'teknologi tradisional' =>
      'Pengetahuan & Teknologi',
    'bahasa' => 'Bahasa, Aksara & Sastra',
    'permainan rakyat' || 'olahraga tradisional' => 'Permainan & Olahraga',
    _ => null,
  };
}

String? canonicalDestinationEditorCategory(String category) {
  final normalized = category.trim().toLowerCase();
  for (final candidate in destinationEditorCategories) {
    if (candidate.toLowerCase() == normalized) return candidate;
  }
  return switch (normalized) {
    'manuskrip & naskah kuno' => 'Manuskrip',
    'cagar budaya' || 'budaya' => 'Objek Diduga Cagar Budaya',
    'wbtb' || 'warisan budaya tak benda' => 'Seni',
    'bahasa, aksara & sastra' => 'Bahasa',
    'permainan & olahraga' => 'Permainan Rakyat',
    'pengetahuan & teknologi' => 'Pengetahuan Tradisional',
    _ => null,
  };
}

bool isCulturalDestinationCategory(String category) =>
    canonicalCulturalDestinationCategory(category) != null;

class Destination {
  final int id;
  final String name;
  final String category;
  final String heritageClass;
  final String designationStatus;
  final String location;
  final String description;
  final String history;
  final double? latitude;
  final double? longitude;
  final String imageUrl;
  final String imageAsset;
  final String audioUrl;
  final String videoUrl;
  final String openingHours;
  final String ticketPrice;
  final String facilities;
  final String contact;
  final String noSkBupati;
  final String verificationStatus;
  final String sourceReference;
  final int viewCount;
  final DateTime? practicalInfoUpdatedAt;

  /// Path atau nama aset audio yang disimpan oleh sumber data.
  final String audioAsset;
  final String videoAsset;

  const Destination({
    required this.id,
    required this.name,
    required this.category,
    this.heritageClass = '',
    this.designationStatus = '',
    required this.location,
    required this.description,
    required this.history,
    required this.latitude,
    required this.longitude,
    this.imageUrl = '',
    this.imageAsset = '',
    this.audioUrl = '',
    this.audioAsset = '',
    this.videoAsset = '',
    this.videoUrl = '',
    this.openingHours = '',
    this.ticketPrice = '',
    this.facilities = '',
    this.contact = '',
    this.noSkBupati = '',
    this.verificationStatus = 'Perlu verifikasi',
    this.sourceReference = '',
    this.viewCount = 0,
    this.practicalInfoUpdatedAt,
  });

  factory Destination.fromMap(Map<String, Object?> m) => Destination(
        id: m['id'] as int,
        name: m['name'] as String,
        category: m['category'] as String,
        heritageClass: (m['heritage_class'] as String?) ?? '',
        designationStatus: (m['designation_status'] as String?) ?? '',
        location: m['location'] as String,
        description: m['description'] as String,
        history: (m['history'] as String?) ?? '',
        latitude: _coordinate(m['latitude'], m['longitude']),
        longitude: _coordinate(m['longitude'], m['latitude']),
        imageUrl: (m['image_url'] as String?) ?? '',
        imageAsset: (m['image_asset'] as String?) ?? '',
        audioUrl: (m['audio_url'] as String?) ?? '',
        audioAsset: (m['audio_asset'] as String?) ?? '',
        videoAsset: (m['video_asset'] as String?) ?? '',
        videoUrl: (m['video_url'] as String?) ?? '',
        openingHours: (m['opening_hours'] as String?) ?? '',
        ticketPrice: (m['ticket_price'] as String?) ?? '',
        facilities: (m['facilities'] as String?) ?? '',
        contact: (m['contact'] as String?) ?? '',
        noSkBupati: (m['no_sk_bupati'] as String?) ?? '',
        verificationStatus:
            (m['verification_status'] as String?) ?? 'Perlu verifikasi',
        sourceReference: (m['source_reference'] as String?) ?? '',
        viewCount: (m['view_count'] as num?)?.toInt() ?? 0,
        practicalInfoUpdatedAt: _dateTime(m['practical_info_updated_at']),
      );

  static DateTime? _dateTime(Object? value) {
    if (value is DateTime) return value;
    if (value is String && value.isNotEmpty) return DateTime.tryParse(value);
    return null;
  }

  static double? _coordinate(Object? value, Object? otherCoordinate) {
    if (value == null) return null;
    final coordinate = (value as num).toDouble();
    final other = otherCoordinate == null ? null : (otherCoordinate as num);
    if (coordinate == 999 && other == 999) return null;
    return coordinate;
  }

  Map<String, Object?> toMap() => {
        'id': id,
        'name': name,
        'category': category,
        'heritage_class': heritageClass,
        'designation_status': designationStatus,
        'location': location,
        'description': description,
        'history': history,
        'latitude': latitude,
        'longitude': longitude,
        'image_url': imageUrl,
        'image_asset': imageAsset,
        'audio_url': audioUrl,
        'audio_asset': audioAsset,
        'video_asset': videoAsset,
        'video_url': videoUrl,
        'opening_hours': openingHours,
        'ticket_price': ticketPrice,
        'facilities': facilities,
        'contact': contact,
        'no_sk_bupati': noSkBupati,
        'verification_status': verificationStatus,
        'source_reference': sourceReference,
        'practical_info_updated_at':
            practicalInfoUpdatedAt?.toUtc().toIso8601String(),
      };

  Map<String, Object?> toLocalMap() => {
        ...toMap(),
        'latitude': latitude ?? 999,
        'longitude': longitude ?? 999,
      };

  Destination copyWith({
    int? id,
    String? name,
    String? category,
    String? heritageClass,
    String? designationStatus,
    String? location,
    String? description,
    String? history,
    double? latitude,
    double? longitude,
    String? imageUrl,
    String? imageAsset,
    String? audioUrl,
    String? audioAsset,
    String? videoAsset,
    String? videoUrl,
    String? openingHours,
    String? ticketPrice,
    String? facilities,
    String? contact,
    String? noSkBupati,
    String? verificationStatus,
    String? sourceReference,
    int? viewCount,
    DateTime? practicalInfoUpdatedAt,
  }) =>
      Destination(
        id: id ?? this.id,
        name: name ?? this.name,
        category: category ?? this.category,
        heritageClass: heritageClass ?? this.heritageClass,
        designationStatus: designationStatus ?? this.designationStatus,
        location: location ?? this.location,
        description: description ?? this.description,
        history: history ?? this.history,
        latitude: latitude ?? this.latitude,
        longitude: longitude ?? this.longitude,
        imageUrl: imageUrl ?? this.imageUrl,
        imageAsset: imageAsset ?? this.imageAsset,
        audioUrl: audioUrl ?? this.audioUrl,
        audioAsset: audioAsset ?? this.audioAsset,
        videoAsset: videoAsset ?? this.videoAsset,
        videoUrl: videoUrl ?? this.videoUrl,
        openingHours: openingHours ?? this.openingHours,
        ticketPrice: ticketPrice ?? this.ticketPrice,
        facilities: facilities ?? this.facilities,
        contact: contact ?? this.contact,
        noSkBupati: noSkBupati ?? this.noSkBupati,
        verificationStatus: verificationStatus ?? this.verificationStatus,
        sourceReference: sourceReference ?? this.sourceReference,
        viewCount: viewCount ?? this.viewCount,
        practicalInfoUpdatedAt:
            practicalInfoUpdatedAt ?? this.practicalInfoUpdatedAt,
      );

  /// Teks yang dibacakan (suara otomatis) bila file audio belum tersedia.
  String get narration =>
      history.isEmpty ? description : '$description $history';
}
