import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guriang_garut/models/news_event.dart';
import 'package:guriang_garut/models/destination.dart';
import 'package:guriang_garut/screens/admin_destinations_screen.dart';
import 'package:guriang_garut/screens/admin_news_events_screen.dart';
import 'package:guriang_garut/screens/news_events_screen.dart';
import 'package:provider/provider.dart';
import 'package:guriang_garut/providers/app_state.dart';

class _AdminListsTestAppState extends AppState {
  @override
  List<NewsEvent> get newsEvents => const [
        NewsEvent(
          id: 1,
          type: 'Berita',
          title: 'Berita pengujian',
          description: '',
        ),
      ];

  @override
  List<Destination> get allDestinations => const [
        Destination(
          id: 1,
          name: 'Destinasi pengujian',
          category: 'Seni',
          location: 'Garut',
          description: '',
          history: '',
          latitude: null,
          longitude: null,
        ),
      ];

  @override
  Future<void> refreshNewsEvents({bool includeUnpublished = false}) async {}
}

void main() {
  test('round-trips news and event fields through Supabase map format', () {
    final event = NewsEvent(
      id: 12,
      type: 'Event',
      title: 'Pentas budaya Garut',
      description: 'Pentas seni daerah.',
      location: 'Alun-alun Garut',
      latitude: -7.214,
      longitude: 107.901,
      ticketPrice: 'Rp 25.000',
      imageUrl: 'https://example.test/event.jpg',
      audioUrl: 'https://example.test/event.mp3',
      eventDate: DateTime.utc(2026, 10, 21),
      isPublished: false,
      createdAt: DateTime.utc(2026, 10, 20),
    );

    final restored = NewsEvent.fromMap(event.toMap());
    expect(restored.id, event.id);
    expect(restored.type, event.type);
    expect(restored.title, event.title);
    expect(restored.description, event.description);
    expect(restored.location, event.location);
    expect(restored.latitude, event.latitude);
    expect(restored.longitude, event.longitude);
    expect(restored.ticketPrice, event.ticketPrice);
    expect(restored.imageUrl, event.imageUrl);
    expect(restored.audioUrl, event.audioUrl);
    expect(restored.eventDate, event.eventDate);
    expect(restored.isPublished, event.isPublished);
    expect(restored.createdAt, event.createdAt);
  });

  testWidgets('coordinates are optional and ticket price is event-only',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: AdminNewsEventEditorScreen()),
    );

    expect(find.text('Latitude (opsional)'), findsOneWidget);
    expect(find.text('Longitude (opsional)'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Audio berita/event (MP3)'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Audio berita/event (MP3)'), findsOneWidget);
    expect(find.text('Pilih audio'), findsOneWidget);
    expect(find.text('Harga tiket (opsional)'), findsNothing);

    await tester.drag(find.byType(ListView), const Offset(0, 1200));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Event').last);
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView), const Offset(0, -600));
    await tester.pumpAndSettle();
    expect(find.text('Harga tiket (opsional)'), findsOneWidget);

    await tester.drag(find.byType(ListView), const Offset(0, 600));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Berita').last);
    await tester.pumpAndSettle();
    expect(find.text('Harga tiket (opsional)'), findsNothing);
  });

  testWidgets('event page has its own title and empty state', (tester) async {
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => AppState(),
        child: const MaterialApp(
          home: NewsEventsScreen(type: 'Event'),
        ),
      ),
    );

    expect(find.text('Event Kebudayaan Garut'), findsOneWidget);
    expect(find.text('Cari event...'), findsOneWidget);
    expect(find.text('Belum ada event yang dipublikasikan'), findsOneWidget);
  });

  testWidgets('news page has its own title and empty state', (tester) async {
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => AppState(),
        child: const MaterialApp(
          home: NewsEventsScreen(type: 'Berita'),
        ),
      ),
    );

    expect(find.text('Berita Kebudayaan Garut'), findsOneWidget);
    expect(find.text('Cari berita...'), findsOneWidget);
    expect(find.text('Belum ada berita yang dipublikasikan'), findsOneWidget);
  });

  testWidgets('admin news list starts below the header', (tester) async {
    final state = _AdminListsTestAppState();
    addTearDown(state.dispose);

    await tester.pumpWidget(
      ChangeNotifierProvider<AppState>.value(
        value: state,
        child: const MaterialApp(home: AdminNewsEventsScreen()),
      ),
    );
    await tester.pumpAndSettle();

    final adminHeader = find.descendant(
      of: find.byType(AdminNewsEventsScreen),
      matching: find.byType(AppBar),
    );
    expect(
      tester.getTopLeft(find.text('Berita pengujian')).dy,
      greaterThanOrEqualTo(tester.getBottomLeft(adminHeader).dy),
    );
  });

  testWidgets('admin destination list starts below the header', (tester) async {
    final state = _AdminListsTestAppState();
    addTearDown(state.dispose);

    await tester.pumpWidget(
      ChangeNotifierProvider<AppState>.value(
        value: state,
        child: const MaterialApp(home: AdminDestinationsScreen()),
      ),
    );
    await tester.pumpAndSettle();

    final adminHeader = find.descendant(
      of: find.byType(AdminDestinationsScreen),
      matching: find.byType(AppBar),
    );
    expect(
      tester.getTopLeft(find.text('Destinasi pengujian')).dy,
      greaterThanOrEqualTo(tester.getBottomLeft(adminHeader).dy),
    );
  });

  testWidgets('content admins can add an event from the event page',
      (tester) async {
    final state = AppState()..isContentAdmin = true;
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: state,
        child: const MaterialApp(home: NewsEventsScreen(type: 'Event')),
      ),
    );

    await tester.tap(find.text('Tambah event'));
    await tester.pumpAndSettle();

    expect(find.text('Tambah berita/event'), findsOneWidget);
    expect(find.text('Event'), findsOneWidget);
  });

  testWidgets('event detail shows a full banner and event information',
      (tester) async {
    final event = NewsEvent(
      id: 1,
      type: 'Event',
      title: 'Pentas Seni Garut',
      description: 'Pertunjukan seni tradisional.',
      location: 'Alun-alun Garut',
      ticketPrice: 'Rp 20.000',
      eventDate: DateTime(2026, 9, 1),
      createdAt: DateTime(2026, 8, 15),
      imageUrl: 'https://example.test/pentas.jpg',
    );

    await tester.pumpWidget(
      MaterialApp(home: NewsEventDetailScreen(newsEvent: event)),
    );

    expect(find.text('Pentas Seni Garut'), findsOneWidget);
    expect(find.text('EVENT'), findsOneWidget);
    expect(
      tester.widget<AspectRatio>(find.byType(AspectRatio).first).aspectRatio,
      2.45,
    );
    expect(
      tester.widget<Image>(find.byType(Image).first).fit,
      BoxFit.cover,
    );
    expect(find.text('Dipublikasikan 15/08/2026'), findsOneWidget);
    expect(find.text('01/09/2026'), findsOneWidget);
    expect(find.text('Alun-alun Garut'), findsOneWidget);
    expect(find.text('Harga tiket: Rp 20.000'), findsOneWidget);
    expect(find.text('Pertunjukan seni tradisional.'), findsOneWidget);
  });
}
