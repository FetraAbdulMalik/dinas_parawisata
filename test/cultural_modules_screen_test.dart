import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guriang_garut/providers/app_state.dart';
import 'package:guriang_garut/screens/arts_screen.dart';
import 'package:guriang_garut/screens/cultural_modules_screen.dart';
import 'package:guriang_garut/screens/main_shell.dart';
import 'package:guriang_garut/screens/news_events_screen.dart';
import 'package:guriang_garut/models/cultural_record.dart';
import 'package:guriang_garut/models/destination.dart';
import 'package:guriang_garut/models/news_event.dart';
import 'package:guriang_garut/theme.dart';
import 'package:guriang_garut/widgets/site_navigation_header.dart';
import 'package:pointer_interceptor/pointer_interceptor.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets('arts screen opens with an intentionally empty page',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: ArtsScreen()),
    );

    expect(find.text('Seni'), findsOneWidget);
    expect(find.byType(Scaffold), findsOneWidget);
    expect(find.byType(ListView), findsNothing);
    expect(find.byType(GridView), findsNothing);
  });

  testWidgets('main shell has no bottom navigation on mobile', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => AppState(),
        child: const MaterialApp(home: MainShell()),
      ),
    );

    final shell = tester.widget<Scaffold>(find.byType(Scaffold).first);
    expect(shell.bottomNavigationBar, isNull);
    expect(find.byTooltip('Pilih bahasa'), findsNothing);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  });

  testWidgets('navigation header hides on downward scroll and returns upward',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => AppState(),
        child: const MaterialApp(home: MainShell()),
      ),
    );
    await tester.pumpAndSettle();

    AnimatedSlide header() =>
        tester.widget(find.byKey(const ValueKey('main-navigation-header')));
    expect(header().offset, Offset.zero);

    await tester.drag(find.byType(ListView).first, const Offset(0, -500));
    await tester.pumpAndSettle();
    expect(header().offset, const Offset(0, -1));

    await tester.drag(find.byType(ListView).first, const Offset(0, 250));
    await tester.pumpAndSettle();
    expect(header().offset, Offset.zero);
  });

  testWidgets('mobile navigation menu opens and selects a page',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => AppState(),
        child: const MaterialApp(home: MainShell()),
      ),
    );

    final menuButton = tester.widget<PopupMenuButton<String>>(
      find.ancestor(
        of: find.byTooltip('Buka navigasi'),
        matching: find.byType(PopupMenuButton<String>),
      ),
    );
    expect(menuButton.style?.backgroundColor?.resolve({}), AppColors.green);
    expect(menuButton.style?.foregroundColor?.resolve({}), Colors.white);
    final searchButton = tester.widget<IconButton>(
      find.ancestor(
        of: find.byTooltip('Cari'),
        matching: find.byType(IconButton),
      ),
    );
    expect(searchButton.style?.backgroundColor?.resolve({}), AppColors.green);
    expect(searchButton.style?.foregroundColor?.resolve({}), Colors.white);

    await tester.tap(find.byTooltip('Buka navigasi'));
    await tester.pumpAndSettle();
    expect(find.text('Profil'), findsWidgets);

    await tester.tap(find.text('Profil').last);
    await tester.pumpAndSettle();

    expect(find.text('Profil Saya'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('Profil Saya')).dy,
      greaterThanOrEqualTo(tester.getBottomLeft(find.byType(AppBar)).dy),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('navigation menu reports when it opens and closes',
      (tester) async {
    final menuStates = <bool>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          appBar: SiteNavigationHeader(
            onNavigationMenuChanged: menuStates.add,
          ),
        ),
      ),
    );

    await tester.tap(find.byTooltip('Buka navigasi'));
    await tester.pumpAndSettle();
    expect(menuStates, [true]);

    await tester.tapAt(const Offset(20, 300));
    await tester.pumpAndSettle();
    expect(menuStates, [true, false]);

    await tester.tap(find.byTooltip('Buka navigasi'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Beranda').last);
    await tester.pumpAndSettle();
    expect(menuStates, [true, false, true, false]);
  });

  testWidgets('desktop header shows the capsule navigation', (tester) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1;
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => AppState(),
        child: const MaterialApp(home: MainShell()),
      ),
    );
    await tester.pump();

    expect(find.text('SILOKA GARUT'), findsOneWidget);
    expect(find.byType(PointerInterceptor), findsOneWidget);
    expect(find.text('Beranda'), findsOneWidget);
    expect(find.text('Peta Budaya'), findsOneWidget);
    expect(
      tester
          .getTopLeft(
            find.text('SILOKA GARUT  ·  PUSAT INFORMASI KEBUDAYAAN'),
          )
          .dy,
      greaterThan(112),
    );
    expect(
      tester.getCenter(find.byTooltip('Cari')).dx,
      greaterThan(tester.getCenter(find.text('Profil')).dx),
    );
    final searchButtonContainer = tester.widget<Container>(
      find
          .ancestor(
            of: find.byTooltip('Cari'),
            matching: find.byType(Container),
          )
          .first,
    );
    expect(
      (searchButtonContainer.decoration! as BoxDecoration).border,
      isNotNull,
    );
    final appBar = tester.widget<AppBar>(find.byType(AppBar).first);
    expect(appBar.backgroundColor, Colors.transparent);
    expect(appBar.forceMaterialTransparency, isTrue);
    final gradientContainer = appBar.flexibleSpace! as Container;
    final gradient = (gradientContainer.decoration! as BoxDecoration).gradient!
        as LinearGradient;
    expect(gradient.colors.first, const Color(0xE612345A));
    expect(gradient.colors.last, const Color(0x0012345A));
    expect(
      tester
          .widget<Scaffold>(find.byType(Scaffold).first)
          .extendBodyBehindAppBar,
      isTrue,
    );
    expect(tester.takeException(), isNull);

    await tester.tap(find.widgetWithIcon(IconButton, Icons.search).first);
    await tester.pumpAndSettle();
    expect(find.byTooltip('Tutup pencarian'), findsOneWidget);
    await tester.tap(find.byTooltip('Tutup pencarian'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Cari'), findsOneWidget);

    await tester.tap(find.widgetWithText(TextButton, 'Profil'));
    await tester.pumpAndSettle();
    final homeButton =
        tester.widget<TextButton>(find.widgetWithText(TextButton, 'Beranda'));
    final profileButton =
        tester.widget<TextButton>(find.widgetWithText(TextButton, 'Profil'));
    expect(
      homeButton.style!.foregroundColor!.resolve({}),
      AppColors.text,
    );
    expect(
      profileButton.style!.foregroundColor!.resolve({}),
      AppColors.green,
    );

    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  });

  testWidgets('navigation header stays on nested pages', (tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => AppState(),
        child: MaterialApp(
          home: const MainShell(),
          routes: {
            '/berita': (_) => const NewsEventsScreen(type: 'Berita'),
          },
        ),
      ),
    );
    await tester.pump();

    await tester.tap(find.widgetWithText(TextButton, 'Berita').first);
    await tester.pumpAndSettle();

    expect(find.byType(SiteNavigationHeader), findsOneWidget);
    expect(find.text('Berita Budaya'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('Berita Kebudayaan Garut')).dy,
      greaterThan(150),
    );
    expect(
      tester
          .widget<Scaffold>(find.byType(Scaffold).first)
          .extendBodyBehindAppBar,
      isTrue,
    );
    expect(tester.takeException(), isNull);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  });

  test('finds a cultural catalog entry for a destination case-insensitively',
      () {
    const destination = Destination(
      id: 11,
      name: 'Badeng',
      category: 'WBTB',
      location: 'Sanding, Garut',
      description: '',
      history: '',
      latitude: -7.1,
      longitude: 108.0,
    );
    const records = [
      CulturalRecord(
        id: 21,
        moduleId: 'intangible_heritage',
        title: 'badeng',
        description: 'Katalog Badeng',
      ),
    ];

    expect(
      culturalRecordForDestination(destination, records)?.id,
      21,
    );
  });

  test('maps manuscript module records into the OPK manuscript category', () {
    const manuscript = CulturalRecord(
      id: 7,
      moduleId: 'manuscripts',
      title: 'Naskah Kuno Garut',
      description: 'Catatan inventaris.',
    );
    const classifiedOpk = CulturalRecord(
      id: 8,
      moduleId: 'intangible_heritage',
      title: 'Tradisi Lisan',
      description: '',
      details: {'opk_category': 'Tradisi Lisan'},
    );

    expect(opkCategoryForRecord(manuscript), 'Manuskrip');
    expect(opkCategoryForRecord(classifiedOpk), 'Tradisi Lisan');
  });

  test('formats OPK designation status separately from heritage status', () {
    expect(
      opkDesignationStatusLabel('OPK'),
      'OPK',
    );
    expect(opkDesignationStatusLabel('Ditetapkan WBTB'), 'Ditetapkan WBTB');
    expect(opkDesignationStatusLabel('Peringkat Provinsi'), 'OPK');
  });

  test('includes destinations in their matching cultural module', () {
    final module = CulturalModule.fromId('manuscripts')!;
    const records = [
      CulturalRecord(
        id: 1,
        moduleId: 'manuscripts',
        title: 'Naskah yang sudah ada',
        description: '',
      ),
    ];
    const destinations = [
      Destination(
        id: 2,
        name: 'Naskah Baru',
        category: 'Manuskrip & Naskah Kuno',
        location: 'Garut',
        description: 'Deskripsi naskah',
        history: 'Sejarah naskah',
        latitude: -7.1,
        longitude: 107.9,
        verificationStatus: 'Terverifikasi',
        sourceReference: 'Inventaris daerah',
        designationStatus: 'Ditetapkan WBTB',
      ),
      Destination(
        id: 3,
        name: 'Naskah yang sudah ada',
        category: 'Manuskrip & Naskah Kuno',
        location: 'Garut',
        description: '',
        history: '',
        latitude: -7.1,
        longitude: 107.9,
        designationStatus: 'OPK',
      ),
      Destination(
        id: 4,
        name: 'Situs Cagar Budaya',
        category: 'Cagar Budaya',
        location: 'Garut',
        description: '',
        history: '',
        latitude: -7.1,
        longitude: 107.9,
      ),
    ];

    final merged = mergeCulturalModuleDestinations(
      module: module,
      records: records,
      destinations: destinations,
    );

    expect(merged.map((record) => record.title), [
      'Naskah yang sudah ada',
      'Naskah Baru',
    ]);
    expect(merged.last.details['verification_status'], 'Terverifikasi');
    expect(merged.last.details['source_reference'], 'Inventaris daerah');
    expect(merged.first.details['designation_status'], 'OPK');
    expect(merged.last.details['designation_status'], 'Ditetapkan WBTB');
  });

  test('counts catalog and legacy cultural entries without duplicates', () {
    final summary = CulturalCatalogSummary.fromSources(
      records: const [
        CulturalRecord(
          id: 1,
          moduleId: 'cultural_heritage',
          title: 'Candi Cangkuang',
          description: '',
          location: 'Leles, Garut',
        ),
        CulturalRecord(
          id: 2,
          moduleId: 'manuscripts',
          title: 'Katalog Manuskrip',
          description: '',
          location: 'Garut',
        ),
      ],
      destinations: const [
        Destination(
          id: 1,
          name: 'Candi Cangkuang',
          category: 'Cagar Budaya',
          location: 'Leles, Garut',
          description: '',
          history: '',
          latitude: -7.1,
          longitude: 107.9,
        ),
        Destination(
          id: 2,
          name: 'Lais',
          category: 'Warisan Budaya Tak Benda',
          location: 'Cibatu, Garut',
          description: '',
          history: '',
          latitude: -7.1,
          longitude: 107.9,
        ),
        Destination(
          id: 3,
          name: 'Surak Ibra',
          category: 'Warisan Budaya Tak Benda',
          location: 'Wanaraja, Garut',
          description: '',
          history: '',
          latitude: -7.1,
          longitude: 107.9,
        ),
      ],
    );

    expect(summary.entryCount, 4);
    expect(summary.categoryCount, 3);
    expect(summary.locationCount, 4);
  });

  testWidgets('shows the culture landing page without empty item counts',
      (tester) async {
    tester.view.physicalSize = const Size(1440, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => AppState(),
        child: const MaterialApp(home: Scaffold(body: CulturalModulesScreen())),
      ),
    );
    await tester.pump();
    expect(find.text('Warisan Budaya\nKabupaten Garut'), findsOneWidget);
    expect(find.text('5 IKON BUDAYA'), findsNothing);
    expect(find.text('DODOL GARUT'), findsNothing);
    expect(find.text('KERAJINAN KULIT SUKAREGANG'), findsNothing);
    expect(find.text('BATIK GARUTAN'), findsNothing);
    expect(find.text('DOMBA GARUT'), findsNothing);
    expect(find.text('BURAYOT'), findsNothing);
    expect(find.text('JELAJAHI KEBUDAYAAN GARUT'), findsOneWidget);
    expect(find.byType(NewsEventCarousel), findsOneWidget);
    expect(find.text('Kecamatan'), findsNothing);
    await tester.scrollUntilVisible(
      find.text('Kesenian'),
      400,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Kesenian'), findsOneWidget);
    expect(find.text('Telusuri Seni'), findsNothing);
    await tester.scrollUntilVisible(
      find.text('Belum ada berita atau event'),
      400,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Belum ada berita atau event'), findsOneWidget);
    expect(find.text('0 item'), findsNothing);
    expect(find.text('6 BIDANG'), findsNothing);
    expect(find.text('Koleksi terverifikasi'), findsNothing);
    expect(find.text('Entri'), findsNothing);
    expect(find.text('Kategori'), findsNothing);
    expect(find.text('Lokasi'), findsNothing);
  });

  testWidgets('news carousel advances automatically like the hero carousel',
      (tester) async {
    const items = [
      NewsEvent(
        id: 1,
        type: 'Berita',
        title: 'Berita pertama',
        description: 'Deskripsi pertama',
        location: '',
      ),
      NewsEvent(
        id: 2,
        type: 'Event',
        title: 'Event kedua',
        description: 'Deskripsi kedua',
        location: '',
      ),
    ];
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SizedBox(
            height: 350,
            child: NewsEventCarousel(newsEvents: items),
          ),
        ),
      ),
    );

    expect(find.text('Berita pertama'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(find.text('Event kedua'), findsOneWidget);
  });

  testWidgets('Nalar category cards open their category page', (tester) async {
    tester.view.physicalSize = const Size(1440, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => AppState(),
        child: const MaterialApp(home: Scaffold(body: CulturalModulesScreen())),
      ),
    );
    await tester.pump();

    await tester.ensureVisible(find.text('Produk Hukum'));
    await tester.tap(find.text('Produk Hukum'));
    await tester.pumpAndSettle();

    expect(find.text('Produk Hukum'), findsOneWidget);
    expect(find.text('Belum ada dokumen'), findsOneWidget);
  });

  testWidgets('catalog separates the two cultural groups into cards',
      (tester) async {
    tester.view.physicalSize = const Size(1440, 1800);
    tester.view.devicePixelRatio = 1;
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => AppState(),
        child: const MaterialApp(home: Scaffold(body: CulturalModulesScreen())),
      ),
    );
    await tester.pump();

    final heritageCard =
        find.byKey(const ValueKey('culture-category-cultural_heritage'));
    final opkCard = find.byKey(const ValueKey('culture-category-opk'));
    expect(heritageCard, findsOneWidget);
    expect(opkCard, findsOneWidget);
    expect(find.text('Pilih kategori kebudayaan'), findsNothing);
    expect(find.byType(NewsEventCarousel), findsOneWidget);
    expect(
      find.byKey(const ValueKey('cultural-explore-more')),
      findsOneWidget,
    );
    expect(find.byType(TextField), findsNothing);

    final heritageImage = tester.widget<Image>(
      find.descendant(of: heritageCard, matching: find.byType(Image)),
    );
    final opkImage = tester.widget<Image>(
      find.descendant(of: opkCard, matching: find.byType(Image)),
    );
    expect((heritageImage.image as AssetImage).assetName,
        'assets/images/candi_cangkuang.jpg');
    expect(
        (opkImage.image as AssetImage).assetName, 'assets/images/badeng.jpg');

    await tester.tap(find.byKey(const ValueKey('cultural-explore-more')));
    await tester.pumpAndSettle();
    expect(find.text('KEBUDAYAAN GARUT'), findsOneWidget);
    expect(find.text('Overview'), findsOneWidget);
    expect(find.text('Objek Diduga Cagar Budaya'), findsWidgets);
    expect(find.text('Objek Pemajuan Kebudayaan'), findsWidgets);
    expect(heritageCard, findsNothing);
    expect(opkCard, findsNothing);

    await tester.tap(find.text('Objek Diduga Cagar Budaya').first);
    await tester.pumpAndSettle();
    expect(find.text('Katalog Objek Diduga Cagar Budaya'), findsOneWidget);
    expect(find.text('Mengenal Cagar Budaya'), findsNothing);
    expect(find.text('Buka katalog'), findsNothing);
    expect(find.byType(TextField), findsOneWidget);
    final statusDropdown = find.byType(DropdownButton<String>).last;
    await tester.scrollUntilVisible(
      statusDropdown,
      250,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(statusDropdown);
    await tester.pumpAndSettle();
    for (final status in const [
      'Ditetapkan CB',
      'Peringkat Kabupaten',
      'Peringkat Provinsi',
      'Peringkat Nasional',
    ]) {
      expect(find.text(status), findsOneWidget);
    }
    await tester.tap(find.text('Ditetapkan CB'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(DropdownButton<String>).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Situs').last);
    await tester.pumpAndSettle();
    expect(find.text('Katalog Objek Diduga Cagar Budaya'), findsOneWidget);
    expect(
      tester
          .widget<DropdownButton<String>>(
            find.byType(DropdownButton<String>).first,
          )
          .value,
      'Situs',
    );

    await tester.tap(find.text('Objek Pemajuan Kebudayaan').first);
    await tester.pumpAndSettle();
    expect(find.text('Katalog Objek Pemajuan Kebudayaan'), findsOneWidget);
    expect(find.byType(TextField), findsOneWidget);
    expect(find.text('Mengenal Objek Pemajuan Kebudayaan'), findsNothing);
    expect(find.byType(DropdownButton<String>), findsNWidgets(2));
    final opkStatusDropdown = find.byType(DropdownButton<String>).last;
    await tester.tap(opkStatusDropdown);
    await tester.pumpAndSettle();
    for (final status in opkDesignationStatuses) {
      expect(find.text(opkDesignationStatusLabel(status)), findsOneWidget);
    }
    await tester
        .tap(find.text(opkDesignationStatusLabel('Ditetapkan WBTB')).last);
    await tester.pumpAndSettle();

    await tester.tap(find.byType(DropdownButton<String>).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Seni').last);
    await tester.pumpAndSettle();
    expect(find.text('Katalog Objek Pemajuan Kebudayaan'), findsOneWidget);
    expect(
      tester
          .widget<DropdownButton<String>>(
            find.byType(DropdownButton<String>).first,
          )
          .value,
      'Seni',
    );

    await tester.tap(find.byType(DropdownButton<String>).first);
    await tester.pumpAndSettle();
    for (final category in const [
      'Tradisi Lisan',
      'Manuskrip',
      'Adat Istiadat',
      'Ritus',
      'Pengetahuan Tradisional',
      'Teknologi Tradisional',
      'Seni',
      'Bahasa',
      'Permainan Rakyat',
      'Olahraga Tradisional',
    ]) {
      expect(find.text(category), findsAtLeastNWidgets(1));
    }
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  });

  testWidgets('home culture card opens its selected catalog directly',
      (tester) async {
    tester.view.physicalSize = const Size(1440, 1800);
    tester.view.devicePixelRatio = 1;
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => AppState(),
        child: const MaterialApp(home: Scaffold(body: CulturalModulesScreen())),
      ),
    );
    await tester.pump();

    await tester.tap(find.byKey(const ValueKey('culture-category-opk')));
    await tester.pumpAndSettle();

    expect(find.text('Katalog Objek Pemajuan Kebudayaan'), findsOneWidget);
    expect(find.byType(TextField), findsOneWidget);
    expect(find.text('Buka katalog'), findsNothing);
    expect(find.text('Mengenal Objek Pemajuan Kebudayaan'), findsNothing);
    expect(find.byType(NewsEventCarousel), findsNothing);

    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  });

  testWidgets('hero carousel offers three cultural images', (tester) async {
    tester.view.physicalSize = const Size(1440, 1000);
    tester.view.devicePixelRatio = 1;
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => AppState(),
        child: const MaterialApp(home: Scaffold(body: CulturalModulesScreen())),
      ),
    );
    await tester.pump();

    final carousel = tester.widget<PageView>(
      find.byKey(const ValueKey('culture-hero-carousel')),
    );
    expect(find.bySemanticsLabel('Tampilkan foto 1'), findsOneWidget);
    expect(find.bySemanticsLabel('Tampilkan foto 2'), findsOneWidget);
    expect(find.bySemanticsLabel('Tampilkan foto 3'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Tampilkan foto 3'));
    await tester.pumpAndSettle();
    expect(carousel.controller!.page, 2);

    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(carousel.controller!.page, 0);

    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  });

  testWidgets('keeps the culture landing page responsive on mobile',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => AppState(),
        child: const MaterialApp(home: Scaffold(body: CulturalModulesScreen())),
      ),
    );
    await tester.pump();

    expect(find.text('Warisan Budaya\nKabupaten Garut'), findsOneWidget);
    expect(tester.takeException(), isNull);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  });

  testWidgets('shows friendly culture sections and a working map action',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    var openedMap = false;
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => AppState(),
        child: MaterialApp(
          home: Scaffold(
            body: CulturalModulesScreen(
              onOpenMap: () => openedMap = true,
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    final page = find.byType(Scrollable).first;
    await tester.scrollUntilVisible(
      find.text('Kesenian'),
      350,
      scrollable: page,
    );
    expect(find.text('Koleksi kesenian sedang disiapkan'), findsOneWidget);
    expect(find.text('Telusuri Seni'), findsNothing);
    expect(find.text('Entri'), findsNothing);
    expect(find.text('Kategori'), findsNothing);
    expect(find.text('Lokasi'), findsNothing);
    await tester.scrollUntilVisible(
      find.text('Fakta budaya akan hadir di sini'),
      350,
      scrollable: page,
    );
    expect(find.text('Fakta budaya akan hadir di sini'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Buka Peta Budaya'),
      350,
      scrollable: page,
    );
    expect(find.text('Buka Peta Budaya'), findsOneWidget);
    await tester.tap(find.text('Buka Peta Budaya'));
    expect(openedMap, isTrue);

    expect(find.text('Baru Ditambahkan'), findsNothing);
    expect(tester.takeException(), isNull);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  });

  testWidgets('marks seeded draft records as unverified', (tester) async {
    const record = CulturalRecord(
      id: 1,
      moduleId: 'manuscripts',
      title: 'Pendataan awal manuskrip',
      description: 'Entri awal.',
      details: {
        'verification_status': 'Perlu verifikasi',
        'source_reference': 'Belum ada sumber.',
      },
    );
    await tester.pumpWidget(
      MaterialApp(
        home: CulturalRecordDetailScreen(
          module: CulturalModule.fromId('manuscripts')!,
          record: record,
        ),
      ),
    );

    expect(find.textContaining('belum diverifikasi'), findsOneWidget);
    expect(find.text('Status verifikasi data'), findsOneWidget);
    expect(find.text('Sumber / referensi'), findsOneWidget);
  });
}
