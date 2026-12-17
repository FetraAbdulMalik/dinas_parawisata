import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guriang_garut/screens/admin_destinations_screen.dart';
import 'package:guriang_garut/screens/admin_digital_books_screen.dart';
import 'package:guriang_garut/screens/admin_news_events_screen.dart';

void main() {
  for (final editor in [
    (
      name: 'destination',
      page: const DestinationEditorScreen(),
      firstField: 'Nama destinasi',
    ),
    (
      name: 'news and event',
      page: const AdminNewsEventEditorScreen(),
      firstField: 'Jenis konten',
    ),
    (
      name: 'Nalar document',
      page: const AdminDigitalBookEditorScreen(),
      firstField: 'Kategori',
    ),
  ]) {
    testWidgets('${editor.name} form starts below the header', (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(MaterialApp(home: editor.page));
      await tester.pumpAndSettle();

      final header = find.descendant(
        of: find.byType(Scaffold).first,
        matching: find.byType(AppBar),
      );
      expect(
        tester.getTopLeft(find.text(editor.firstField).first).dy,
        greaterThanOrEqualTo(tester.getBottomLeft(header).dy),
      );
    });
  }
}
