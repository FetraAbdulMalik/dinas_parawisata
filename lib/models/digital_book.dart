const digitalBookCategories = ['Produk Hukum', 'Buku Digital', 'Kajian'];

class DigitalBook {
  final int id;
  final String category;
  final String title;
  final String description;
  final String pdfUrl;
  final String fileName;
  final String coverUrl;
  final DateTime? createdAt;

  const DigitalBook({
    required this.id,
    this.category = 'Buku Digital',
    required this.title,
    required this.description,
    required this.pdfUrl,
    required this.fileName,
    this.coverUrl = '',
    this.createdAt,
  });

  factory DigitalBook.fromMap(Map<String, Object?> map) => DigitalBook(
        id: (map['id'] as num).toInt(),
        category: (map['category'] as String?) ?? 'Buku Digital',
        title: map['title'] as String,
        description: map['description'] as String,
        pdfUrl: map['pdf_url'] as String,
        fileName: map['file_name'] as String,
        coverUrl: (map['cover_url'] as String?) ?? '',
        createdAt: _parseDate(map['created_at']),
      );

  Map<String, Object?> toMap() => {
        'id': id,
        'category': category,
        'title': title,
        'description': description,
        'pdf_url': pdfUrl,
        'file_name': fileName,
        'cover_url': coverUrl,
        'created_at': createdAt?.toUtc().toIso8601String(),
      };

  DigitalBook copyWith({
    int? id,
    String? category,
    String? title,
    String? description,
    String? pdfUrl,
    String? fileName,
    String? coverUrl,
    DateTime? createdAt,
  }) =>
      DigitalBook(
        id: id ?? this.id,
        category: category ?? this.category,
        title: title ?? this.title,
        description: description ?? this.description,
        pdfUrl: pdfUrl ?? this.pdfUrl,
        fileName: fileName ?? this.fileName,
        coverUrl: coverUrl ?? this.coverUrl,
        createdAt: createdAt ?? this.createdAt,
      );

  static DateTime? _parseDate(Object? value) {
    if (value is DateTime) return value;
    if (value is String && value.isNotEmpty) return DateTime.tryParse(value);
    return null;
  }
}
