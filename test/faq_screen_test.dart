import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guriang_garut/screens/faq_screen.dart';

void main() {
  testWidgets('FAQ displays institution names', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: FaqScreen()),
    );

    expect(find.textContaining('Institut Teknologi Garut'), findsWidgets);
    expect(
        find.textContaining('Dinas Pariwisata Kabupaten Garut'), findsWidgets);
    expect(find.textContaining('Fetra Abdul Malik Barkah'), findsWidgets);
  });

  testWidgets('FAQ content starts below the navigation header', (tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const MaterialApp(home: FaqScreen()),
    );

    final headerBottom = tester.getBottomLeft(find.byType(AppBar)).dy;
    final contentTop = tester
        .getTopLeft(
          find.text('Pusat Bantuan & Edukasi'),
        )
        .dy;
    expect(contentTop, greaterThanOrEqualTo(headerBottom));
  });
}
