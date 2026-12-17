import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guriang_garut/widgets/garut_cultural_icons.dart';

void main() {
  testWidgets('shows the five featured cultural icons', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(child: GarutCulturalIcons()),
        ),
      ),
    );

    expect(find.text('5 IKON BUDAYA'), findsOneWidget);
    expect(find.text('DODOL GARUT'), findsOneWidget);
    expect(find.text('KERAJINAN KULIT SUKAREGANG'), findsOneWidget);
    expect(find.text('BATIK GARUTAN'), findsOneWidget);
    expect(find.text('DOMBA GARUT'), findsOneWidget);
    expect(find.text('BURAYOT'), findsOneWidget);
    expect(find.byType(Image), findsNWidgets(5));
    expect(find.byIcon(Icons.shopping_bag_outlined), findsNothing);
    final blueFrames = tester.widgetList<Container>(
      find.byWidgetPredicate(
        (widget) =>
            widget is Container &&
            widget.decoration is BoxDecoration &&
            (widget.decoration! as BoxDecoration).color ==
                const Color(0xFF123B70),
      ),
    );
    expect(blueFrames, hasLength(5));
  });
}
