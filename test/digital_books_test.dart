import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guriang_garut/models/digital_book.dart';
import 'package:guriang_garut/providers/app_state.dart';
import 'package:guriang_garut/screens/admin_digital_books_screen.dart';
import 'package:guriang_garut/screens/nalar_category_screen.dart';
import 'package:guriang_garut/utils/pdf_file_validation.dart';
import 'package:provider/provider.dart';

class _DigitalBooksTestAppState extends AppState {
  @override
  List<DigitalBook> get digitalBooks => const [
        DigitalBook(
          id: 1,
          title: 'Buku pengujian',
          description: '',
          pdfUrl: 'https://example.test/buku.pdf',
          fileName: 'buku.pdf',
        ),
      ];

  @override
  Future<void> refreshDigitalBooks() async {}
}

void main() {
  test('digital book round-trips Supabase fields', () {
    final book = DigitalBook(
      id: 4,
      category: 'Kajian',
      title: 'Sejarah Garut',
      description: 'Buku sejarah daerah.',
      pdfUrl: 'https://example.test/sejarah.pdf',
      fileName: 'sejarah-garut.pdf',
      coverUrl: 'https://example.test/sejarah-cover.jpg',
      createdAt: DateTime.utc(2026, 10, 21),
    );

    final restored = DigitalBook.fromMap(book.toMap());
    expect(restored.id, book.id);
    expect(restored.category, book.category);
    expect(restored.title, book.title);
    expect(restored.description, book.description);
    expect(restored.pdfUrl, book.pdfUrl);
    expect(restored.fileName, book.fileName);
    expect(restored.coverUrl, book.coverUrl);
    expect(restored.createdAt, book.createdAt);
  });

  test('PDF validation accepts a header in the first 1024 bytes only', () {
    final validBytes = List<int>.filled(85, 0x20)
      ..setRange(80, 85, '%PDF-'.codeUnits);
    expect(hasPdfSignature(Uint8List.fromList(validBytes)), isTrue);
    expect(hasPdfSignature(Uint8List.fromList('not a PDF'.codeUnits)), isFalse);
  });

  for (final category in const ['Produk Hukum', 'Buku Digital', 'Kajian']) {
    testWidgets('$category page shows its PDF category', (tester) async {
      await tester.pumpWidget(
        ChangeNotifierProvider(
          create: (_) => AppState(),
          child: MaterialApp(
            home: NalarCategoryScreen(category: category),
          ),
        ),
      );

      expect(find.text(category), findsOneWidget);
      expect(find.text('Belum ada dokumen'), findsOneWidget);
      expect(
        find.text('Dokumen PDF kategori ini akan ditampilkan di sini.'),
        findsOneWidget,
      );
    });
  }

  testWidgets('Nalar category tabs appear below the header and are tappable',
      (tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => AppState(),
        child: const MaterialApp(
          home: NalarCategoryScreen(category: 'Overview'),
        ),
      ),
    );

    final headerBottom = tester.getBottomLeft(find.byType(AppBar)).dy;
    final tabsTop = tester.getTopLeft(find.text('Produk Hukum').first).dy;
    expect(tabsTop, greaterThanOrEqualTo(headerBottom));

    await tester.tap(find.text('Produk Hukum').first);
    await tester.pumpAndSettle();
    expect(find.text('Daftar Produk Hukum'), findsOneWidget);
  });

  testWidgets('Nalar header stays visible while scrolling', (tester) async {
    tester.view.physicalSize = const Size(1280, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => AppState(),
        child: const MaterialApp(
          home: NalarCategoryScreen(category: 'Overview'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final appBar = find.byType(AppBar);
    final overviewScroll = find.byWidgetPredicate(
      (widget) =>
          widget is SingleChildScrollView &&
          widget.scrollDirection == Axis.vertical,
    );
    expect(tester.getTopLeft(appBar).dy, 0);

    await tester.drag(overviewScroll, const Offset(0, -500));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(appBar).dy, 0);

    await tester.drag(overviewScroll, const Offset(0, 250));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(appBar).dy, 0);
  });

  testWidgets('admin digital book list starts below the header',
      (tester) async {
    final state = _DigitalBooksTestAppState();
    addTearDown(state.dispose);

    await tester.pumpWidget(
      ChangeNotifierProvider<AppState>.value(
        value: state,
        child: const MaterialApp(home: AdminDigitalBooksScreen()),
      ),
    );
    await tester.pumpAndSettle();

    final adminHeader = find.descendant(
      of: find.byType(AdminDigitalBooksScreen),
      matching: find.byType(AppBar),
    );
    final headerBottom = tester.getBottomLeft(adminHeader).dy;
    final bookTitleTop = tester.getTopLeft(find.text('Buku pengujian')).dy;
    expect(bookTitleTop, greaterThanOrEqualTo(headerBottom));
  });

  testWidgets('admin can start a PDF upload without leaving the books page',
      (tester) async {
    final state = AppState()..isContentAdmin = true;
    addTearDown(state.dispose);

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: state,
        child: const MaterialApp(
          home: NalarCategoryScreen(category: 'Produk Hukum'),
        ),
      ),
    );

    await tester.tap(find.text('Tambah buku PDF'));
    await tester.pumpAndSettle();

    expect(find.text('Unggah buku PDF'), findsOneWidget);
    expect(find.text('Produk Hukum'), findsNWidgets(2));
    expect(find.text('Judul buku'), findsOneWidget);
    expect(find.text('Pilih PDF'), findsOneWidget);
    expect(find.text('Sampul buku (opsional)'), findsOneWidget);
    expect(find.text('Pilih sampul'), findsOneWidget);
  });
}
