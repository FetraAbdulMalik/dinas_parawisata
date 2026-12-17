import '../models/cultural_record.dart';
import '../models/destination.dart';
import '../models/digital_book.dart';
import '../models/news_event.dart';

enum GlobalSearchResultType {
  destination,
  culturalRecord,
  news,
  event,
  digitalBook,
}

class GlobalSearchResult {
  final GlobalSearchResultType type;
  final String title;
  final String subtitle;
  final Destination? destination;
  final CulturalRecord? culturalRecord;
  final NewsEvent? newsEvent;
  final DigitalBook? digitalBook;
  final int _relevance;

  const GlobalSearchResult._({
    required this.type,
    required this.title,
    required this.subtitle,
    this.destination,
    this.culturalRecord,
    this.newsEvent,
    this.digitalBook,
    required int relevance,
  }) : _relevance = relevance;
}

List<GlobalSearchResult> searchEverything({
  required String query,
  required List<Destination> destinations,
  required List<CulturalRecord> culturalRecords,
  required List<NewsEvent> newsEvents,
  required List<DigitalBook> digitalBooks,
  int limit = 12,
}) {
  final normalizedQuery = query.trim().toLowerCase();
  if (normalizedQuery.isEmpty || limit <= 0) return const [];

  final results = <GlobalSearchResult>[];
  final recordsByTitle = <String, CulturalRecord>{
    for (final record in culturalRecords)
      record.title.trim().toLowerCase(): record,
  };
  final matchedDestinationRecords = <CulturalRecord>{};

  for (final destination in destinations) {
    final record = recordsByTitle[destination.name.trim().toLowerCase()];
    final searchableText = [
      destination.name,
      destination.category,
      destination.heritageClass,
      destination.designationStatus,
      destination.location,
      destination.description,
      destination.history,
      destination.openingHours,
      destination.ticketPrice,
      destination.facilities,
      destination.contact,
      destination.noSkBupati,
      destination.verificationStatus,
      destination.sourceReference,
      if (record != null) ...[
        record.description,
        record.location,
        ...record.details.values,
      ],
    ].join(' ').toLowerCase();
    if (!searchableText.contains(normalizedQuery)) continue;

    if (record != null) matchedDestinationRecords.add(record);
    results.add(
      GlobalSearchResult._(
        type: GlobalSearchResultType.destination,
        title: destination.name,
        subtitle: '${destination.category} · ${destination.location}',
        destination: destination,
        culturalRecord: record,
        relevance: _titleRelevance(destination.name, normalizedQuery),
      ),
    );
  }

  for (final record in culturalRecords) {
    if (matchedDestinationRecords.contains(record)) continue;
    final module =
        CulturalModule.all.where((item) => item.id == record.moduleId);
    final moduleTitle = module.isEmpty ? 'Budaya' : module.first.title;
    final searchableText = [
      record.title,
      record.description,
      record.location,
      moduleTitle,
      ...record.details.values,
    ].join(' ').toLowerCase();
    if (!searchableText.contains(normalizedQuery)) continue;

    results.add(
      GlobalSearchResult._(
        type: GlobalSearchResultType.culturalRecord,
        title: record.title,
        subtitle: '$moduleTitle · ${record.location}',
        culturalRecord: record,
        relevance: _titleRelevance(record.title, normalizedQuery),
      ),
    );
  }

  for (final item in newsEvents.where((event) => event.isPublished)) {
    final searchableText = [
      item.title,
      item.type,
      item.description,
      item.location,
    ].join(' ').toLowerCase();
    if (!searchableText.contains(normalizedQuery)) continue;

    results.add(
      GlobalSearchResult._(
        type: item.type == 'Event'
            ? GlobalSearchResultType.event
            : GlobalSearchResultType.news,
        title: item.title,
        subtitle: '${item.type} · ${item.location}',
        newsEvent: item,
        relevance: _titleRelevance(item.title, normalizedQuery),
      ),
    );
  }

  for (final book in digitalBooks) {
    final searchableText = [
      book.title,
      book.category,
      book.description,
      book.fileName,
    ].join(' ').toLowerCase();
    if (!searchableText.contains(normalizedQuery)) continue;

    results.add(
      GlobalSearchResult._(
        type: GlobalSearchResultType.digitalBook,
        title: book.title,
        subtitle: '${book.category} · ${book.fileName}',
        digitalBook: book,
        relevance: _titleRelevance(book.title, normalizedQuery),
      ),
    );
  }

  results
      .sort((first, second) => second._relevance.compareTo(first._relevance));
  return results.take(limit).toList(growable: false);
}

int _titleRelevance(String title, String query) {
  final normalizedTitle = title.trim().toLowerCase();
  if (normalizedTitle == query) return 2;
  if (normalizedTitle.startsWith(query)) return 1;
  return 0;
}
