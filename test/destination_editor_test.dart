import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guriang_garut/models/destination.dart';
import 'package:guriang_garut/screens/admin_destinations_screen.dart';

void main() {
  testWidgets('coordinates are optional while other required fields validate',
      (tester) async {
    tester.view.physicalSize = const Size(800, 2000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const MaterialApp(home: DestinationEditorScreen()),
    );
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Simpan destinasi'));
    await tester.tap(find.text('Simpan destinasi'));
    await tester.pumpAndSettle();

    expect(find.text('Wajib diisi.'), findsNWidgets(4));
    expect(
      find.text('Masukkan koordinat antara -90.0 dan 90.0.'),
      findsNothing,
    );
    expect(
      find.text('Masukkan koordinat antara -180.0 dan 180.0.'),
      findsNothing,
    );
    expect(
      find.text(
          'Koordinat tidak wajib. Jika diisi, isi Latitude dan Longitude.'),
      findsOneWidget,
    );
  });

  test('optional coordinates survive local database serialization', () {
    const destination = Destination(
      id: 1,
      name: 'Tanpa koordinat',
      category: 'Manuskrip & Naskah Kuno',
      location: 'Garut',
      description: '',
      history: '',
      latitude: null,
      longitude: null,
    );

    final restored = Destination.fromMap(destination.toLocalMap());

    expect(restored.latitude, isNull);
    expect(restored.longitude, isNull);
  });

  testWidgets('shows cultural verification controls in destination editor',
      (tester) async {
    tester.view.physicalSize = const Size(800, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const MaterialApp(home: DestinationEditorScreen()),
    );
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Status verifikasi data'));
    expect(find.text('Status verifikasi data'), findsOneWidget);
    expect(find.text('Perlu verifikasi'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Sumber / referensi'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Sumber / referensi'), findsOneWidget);
    expect(
      find.textContaining('sebelum memilih Terverifikasi'),
      findsOneWidget,
    );
  });

  testWidgets('destination editor separates ODCB and OPK object types',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: DestinationEditorScreen()),
    );
    await tester.pumpAndSettle();

    final categoryDropdown = tester.widget<DropdownButton<String>>(
      find.descendant(
        of: find.byType(DropdownButtonFormField<String>).first,
        matching: find.byType(DropdownButton<String>),
      ),
    );
    expect(
      categoryDropdown.items!.map((item) => item.value).toList(),
      ['ODCB', 'OPK'],
    );
  });

  testWidgets('OPK object type has a separate OPK category selector',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: DestinationEditorScreen()),
    );
    await tester.pumpAndSettle();

    final typeField = find.byType(DropdownButtonFormField<String>).first;
    await tester.tap(typeField);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Objek Pemajuan Kebudayaan').last);
    await tester.pumpAndSettle();

    expect(find.text('Kategori OPK'), findsOneWidget);
    expect(find.text('Status penetapan OPK'), findsOneWidget);
    final categoryField = find.byType(DropdownButtonFormField<String>).at(1);
    await tester.tap(categoryField);
    await tester.pumpAndSettle();
    for (final category in opkDestinationCategories) {
      expect(find.text(category), findsAtLeastNWidgets(1));
    }
  });

  testWidgets('cultural heritage category offers five classifications',
      (tester) async {
    tester.view.physicalSize = const Size(800, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const MaterialApp(home: DestinationEditorScreen()),
    );
    await tester.pumpAndSettle();

    final categoryField = find.byType(DropdownButtonFormField<String>).first;
    await tester.tap(categoryField);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Objek Diduga Cagar Budaya').last);
    await tester.pumpAndSettle();

    expect(find.text('Klasifikasi cagar budaya'), findsOneWidget);
    final classField = find.byType(DropdownButtonFormField<String>).at(1);
    await tester.tap(classField);
    await tester.pumpAndSettle();
    for (final classification in culturalHeritageClassifications) {
      expect(find.text(classification), findsOneWidget);
    }
  });

  testWidgets('ODCB category offers its own designation statuses',
      (tester) async {
    tester.view.physicalSize = const Size(800, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const MaterialApp(home: DestinationEditorScreen()),
    );
    await tester.pumpAndSettle();

    final categoryField = find.byType(DropdownButtonFormField<String>).first;
    await tester.tap(categoryField);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Objek Diduga Cagar Budaya').last);
    await tester.pumpAndSettle();

    expect(find.text('Status penetapan cagar budaya'), findsOneWidget);
    expect(find.text('Status penetapan OPK'), findsNothing);
    final statusField = find.byType(DropdownButtonFormField<String>).at(2);
    await tester.tap(statusField);
    await tester.pumpAndSettle();
    for (final status in culturalHeritageDesignationStatuses) {
      expect(find.text(status), findsAtLeastNWidgets(1));
    }
  });

  testWidgets('legacy Cagar Budaya destination edits as ODCB with its status',
      (tester) async {
    const destination = Destination(
      id: 1,
      name: 'Situs uji',
      category: 'Cagar Budaya',
      heritageClass: 'Situs',
      designationStatus: 'Ditetapkan Provinsi',
      location: 'Garut',
      description: 'Deskripsi',
      history: '',
      latitude: null,
      longitude: null,
    );

    await tester.pumpWidget(
      const MaterialApp(
        home: DestinationEditorScreen(destination: destination),
      ),
    );
    await tester.pumpAndSettle();

    final fields = find.byType(DropdownButtonFormField<String>);
    DropdownButton<String> dropdownFor(int index) => tester.widget(
          find.descendant(
            of: fields.at(index),
            matching: find.byType(DropdownButton<String>),
          ),
        );

    expect(dropdownFor(0).value, 'ODCB');
    expect(dropdownFor(2).value, 'Peringkat Provinsi');
  });

  testWidgets('OPK category offers two designation statuses', (tester) async {
    tester.view.physicalSize = const Size(800, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const MaterialApp(home: DestinationEditorScreen()),
    );
    await tester.pumpAndSettle();

    final typeField = find.byType(DropdownButtonFormField<String>).first;
    await tester.tap(typeField);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Objek Pemajuan Kebudayaan').last);
    await tester.pumpAndSettle();

    final categoryField = find.byType(DropdownButtonFormField<String>).at(1);
    await tester.tap(categoryField);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Manuskrip').last);
    await tester.pumpAndSettle();

    expect(find.text('Status penetapan OPK'), findsOneWidget);
    expect(opkDesignationStatuses, ['OPK', 'Ditetapkan WBTB']);
    final statusField = find.byType(DropdownButtonFormField<String>).at(2);
    await tester.tap(statusField);
    await tester.pumpAndSettle();
    for (final status in opkDesignationStatuses) {
      expect(find.text(opkDesignationStatusLabel(status)), findsOneWidget);
    }
  });
}
