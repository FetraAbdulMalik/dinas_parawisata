class NewsEvent {
  final int id;
  final String type;
  final String title;
  final String description;
  final String location;
  final double? latitude;
  final double? longitude;
  final String ticketPrice;
  final String imageUrl;
  final String audioUrl;
  final DateTime? eventDate;
  final bool isPublished;
  final int viewCount;
  final DateTime? createdAt;

  const NewsEvent({
    required this.id,
    required this.type,
    required this.title,
    required this.description,
    this.location = '',
    this.latitude,
    this.longitude,
    this.ticketPrice = '',
    this.imageUrl = '',
    this.audioUrl = '',
    this.eventDate,
    this.isPublished = true,
    this.viewCount = 0,
    this.createdAt,
  });

  factory NewsEvent.fromMap(Map<String, Object?> map) => NewsEvent(
        id: (map['id'] as num).toInt(),
        type: map['type'] as String,
        title: map['title'] as String,
        description: map['description'] as String,
        location: (map['location'] as String?) ?? '',
        latitude: (map['latitude'] as num?)?.toDouble(),
        longitude: (map['longitude'] as num?)?.toDouble(),
        ticketPrice: (map['ticket_price'] as String?) ?? '',
        imageUrl: (map['image_url'] as String?) ?? '',
        audioUrl: (map['audio_url'] as String?) ?? '',
        eventDate: _parseDate(map['event_date']),
        isPublished: (map['is_published'] as bool?) ?? true,
        viewCount: (map['view_count'] as num?)?.toInt() ?? 0,
        createdAt: _parseDate(map['created_at']),
      );

  Map<String, Object?> toMap() => {
        'id': id,
        'type': type,
        'title': title,
        'description': description,
        'location': location,
        'latitude': latitude,
        'longitude': longitude,
        'ticket_price': ticketPrice,
        'image_url': imageUrl,
        'audio_url': audioUrl,
        'event_date': eventDate?.toUtc().toIso8601String(),
        'is_published': isPublished,
        'created_at': createdAt?.toUtc().toIso8601String(),
      };

  NewsEvent copyWith({
    int? id,
    String? type,
    String? title,
    String? description,
    String? location,
    double? latitude,
    double? longitude,
    String? ticketPrice,
    String? imageUrl,
    String? audioUrl,
    DateTime? eventDate,
    bool? isPublished,
    int? viewCount,
    DateTime? createdAt,
  }) =>
      NewsEvent(
        id: id ?? this.id,
        type: type ?? this.type,
        title: title ?? this.title,
        description: description ?? this.description,
        location: location ?? this.location,
        latitude: latitude ?? this.latitude,
        longitude: longitude ?? this.longitude,
        ticketPrice: ticketPrice ?? this.ticketPrice,
        imageUrl: imageUrl ?? this.imageUrl,
        audioUrl: audioUrl ?? this.audioUrl,
        eventDate: eventDate ?? this.eventDate,
        isPublished: isPublished ?? this.isPublished,
        viewCount: viewCount ?? this.viewCount,
        createdAt: createdAt ?? this.createdAt,
      );

  static DateTime? _parseDate(Object? value) {
    if (value is DateTime) return value;
    if (value is String && value.isNotEmpty) return DateTime.tryParse(value);
    return null;
  }
}
