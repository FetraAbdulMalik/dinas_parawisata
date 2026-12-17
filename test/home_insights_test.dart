import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guriang_garut/models/destination.dart';
import 'package:guriang_garut/widgets/home_insights.dart';

void main() {
  testWidgets('cultural distribution map stays fixed and cannot be zoomed',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: DestinationMiniMap(
            destinations: const [
              Destination(
                id: 1,
                name: 'Candi Cangkuang',
                category: 'Cagar Budaya',
                location: 'Leles',
                description: '',
                history: '',
                latitude: -7.1,
                longitude: 107.9,
              ),
            ],
            onTap: (_) {},
          ),
        ),
      ),
    );

    final map = tester.widget<FlutterMap>(find.byType(FlutterMap));
    expect(map.options.interactionOptions.flags, 0);
    expect(map.options.initialZoom, 8.2);
  });
}
