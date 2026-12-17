import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guriang_garut/models/cultural_record.dart';
import 'package:guriang_garut/models/destination.dart';
import 'package:guriang_garut/models/digital_book.dart';
import 'package:guriang_garut/models/news_event.dart';
import 'package:guriang_garut/providers/app_state.dart';
import 'package:guriang_garut/screens/main_shell.dart';
import 'package:guriang_garut/utils/global_search.dart';
import 'package:provider/provider.dart';

class _GlobalSearchTestAppState extends AppState {
  @override
  List<Destination> get allDestinations => const [
        Destination(
          id: 1,
          name: 'Candi Garut',
          category: 'Cagar Budaya',
          location: 'Garut',
          description: '',
          history: '',
          latitude: null,
          longitude: null,
        ),
      ];

  @override
  List<CulturalRecord> get culturalRecords => const [
        CulturalRecord(
          id: 2,
          moduleId: 'language_literature',
          title: 'Cerita',
          description: 'Garut',
        ),
      ];

  @override
  List<NewsEvent> get newsEvents => const [
        NewsEvent(
          id: 3,
          type: 'Berita',
          title: 'Berita Garut',
          description: '',
        ),
        NewsEvent(
          id: 4,
          type: 'Event',
          title: 'Event Garut',
          description: '',
        ),
      ];

  @override
  List<DigitalBook> get digitalBooks => const [
        DigitalBook(
          id: 5,
          title: 'Buku Garut',
          description: '',
          pdfUrl: 'https://example.test/buku.pdf',
          fileName: 'buku.pdf',
        ),
      ];
}

void main() {
  testWidgets('header search shows results across all content types',
      (tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final state = _GlobalSearchTestAppState();
    addTearDown(state.dispose);
    await tester.pumpWidget(
      ChangeNotifierProvider<AppState>.value(
        value: state,
        child: const MaterialApp(home: MainShell()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Cari'));
    await tester.pumpAndSettle();
    await tester.enterText(
        find.byKey(const ValueKey('global-site-search')), 'garut');
    await tester.pumpAndSettle();

    expect(find.byType(ListTile), findsNWidgets(5));
    expect(find.text('Candi Garut'), findsNWidgets(2));
    expect(find.text('Cerita'), findsOneWidget);
    expect(find.text('Berita Garut'), findsWidgets);
    expect(find.text('Event Garut'), findsWidgets);
    expect(find.text('Buku Garut'), findsOneWidget);
  });

  test('searches destinations, cultural records, news, events, and books', () {
    final results = searchEverything(
      query: 'garut',
      destinations: const [
        Destination(
          id: 1,
          name: 'Candi',
          category: 'Cagar Budaya',
          location: 'Garut',
          description: '',
          history: '',
          latitude: null,
          longitude: null,
        ),
      ],
      culturalRecords: const [
        CulturalRecord(
          id: 2,
          moduleId: 'language_literature',
          title: 'Carita',
          description: '',
          details: {'translation_id': 'Cerita Garut'},
        ),
      ],
      newsEvents: const [
        NewsEvent(
          id: 3,
          type: 'Berita',
          title: 'Kabar budaya',
          description: '',
          location: 'Garut',
        ),
        NewsEvent(
          id: 4,
          type: 'Event',
          title: 'Pentas',
          description: 'Garut',
          isPublished: false,
        ),
      ],
      digitalBooks: const [
        DigitalBook(
          id: 5,
          category: 'Kajian',
          title: 'Sejarah',
          description: '',
          pdfUrl: 'https://example.test/sejarah.pdf',
          fileName: 'Garut.pdf',
        ),
      ],
    );

    expect(
      results.map((result) => result.type),
      containsAll([
        GlobalSearchResultType.destination,
        GlobalSearchResultType.culturalRecord,
        GlobalSearchResultType.news,
        GlobalSearchResultType.digitalBook,
      ]),
    );
    expect(results.any((result) => result.title == 'Pentas'), isFalse);
  });

  test('searches cultural-record fields for destinations with linked records',
      () {
    final results = searchEverything(
      query: 'terjemahan khusus',
      destinations: const [
        Destination(
          id: 1,
          name: 'Candi Cangkuang',
          category: 'Cagar Budaya',
          location: 'Leles',
          description: '',
          history: '',
          latitude: null,
          longitude: null,
        ),
      ],
      culturalRecords: const [
        CulturalRecord(
          id: 2,
          moduleId: 'cultural_heritage',
          title: 'Candi Cangkuang',
          description: '',
          details: {'history': 'Terjemahan khusus'},
        ),
      ],
      newsEvents: const [],
      digitalBooks: const [],
    );

    expect(results, hasLength(1));
    expect(results.single.title, 'Candi Cangkuang');
    expect(results.single.culturalRecord, isNotNull);
  });

  test('returns no results for blank queries and respects result limit', () {
    const destinations = [
      Destination(
        id: 1,
        name: 'Garut one',
        category: 'Cagar Budaya',
        location: 'Garut',
        description: '',
        history: '',
        latitude: null,
        longitude: null,
      ),
      Destination(
        id: 2,
        name: 'Garut two',
        category: 'Cagar Budaya',
        location: 'Garut',
        description: '',
        history: '',
        latitude: null,
        longitude: null,
      ),
    ];

    expect(
      searchEverything(
        query: ' ',
        destinations: destinations,
        culturalRecords: const [],
        newsEvents: const [],
        digitalBooks: const [],
      ),
      isEmpty,
    );
    expect(
      searchEverything(
        query: 'garut',
        destinations: destinations,
        culturalRecords: const [],
        newsEvents: const [],
        digitalBooks: const [],
        limit: 1,
      ),
      hasLength(1),
    );
  });
}
