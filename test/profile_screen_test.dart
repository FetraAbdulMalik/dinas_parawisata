import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:guriang_garut/models/app_user.dart';
import 'package:guriang_garut/providers/app_state.dart';
import 'package:guriang_garut/screens/profile_screen.dart';

void main() {
  testWidgets('signed-out profile offers sign-in without account actions',
      (tester) async {
    final state = AppState();
    addTearDown(state.dispose);

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: state,
        child: const MaterialApp(
          home: Scaffold(body: ProfileScreen()),
        ),
      ),
    );

    expect(find.text('Profil Saya'), findsOneWidget);
    expect(find.text('Belum masuk'), findsOneWidget);
    await tester.ensureVisible(find.text('Masuk atau daftar'));
    expect(find.text('Masuk atau daftar'), findsOneWidget);
    expect(find.text('Pengaturan privasi'), findsNothing);
  });

  testWidgets('signed-in profile shows name and privacy settings',
      (tester) async {
    final state = AppState()
      ..user = const AppUser(
        id: 1,
        name: 'Pengguna Guriang',
        email: 'user@example.com',
      );
    addTearDown(state.dispose);

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: state,
        child: const MaterialApp(
          home: Scaffold(body: ProfileScreen()),
        ),
      ),
    );

    expect(find.text('Pengguna Guriang'), findsOneWidget);
    await tester.ensureVisible(find.text('Pengaturan privasi'));
    expect(find.text('Pengaturan privasi'), findsOneWidget);
  });
}
