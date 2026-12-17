import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guriang_garut/providers/app_state.dart';
import 'package:guriang_garut/widgets/category_chips.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets('map category chips match the six home culture categories',
      (tester) async {
    tester.view.physicalSize = const Size(2400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final state = AppState();
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: state,
        child: const MaterialApp(
          home: Scaffold(
            body: CategoryChips(culturalCategoriesOnly: true),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    const categories = [
      'Manuskrip & Naskah Kuno',
      'Cagar Budaya',
      'WBTB',
      'Bahasa, Aksara & Sastra',
      'Permainan & Olahraga',
      'Pengetahuan & Teknologi',
    ];
    for (final category in categories) {
      expect(find.text(category), findsOneWidget);
    }
    expect(find.byType(GestureDetector), findsNWidgets(6));
    expect(find.text('Semua Budaya'), findsNothing);
    expect(find.text('Kecamatan'), findsNothing);

    await tester.tap(find.text('WBTB'));
    await tester.pump();
    expect(state.category, 'Budaya');
    expect(state.cultureType, 'WBTB');
    await tester.tap(find.text('WBTB'));
    await tester.pump();
    expect(state.category, 'Budaya');
    expect(state.cultureType, isNull);
  });
}
