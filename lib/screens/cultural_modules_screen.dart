import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/cultural_record.dart';
import '../models/destination.dart';
import '../models/news_event.dart';
import '../providers/app_state.dart';
import '../theme.dart';
import '../utils/confirmation_dialog.dart';
import '../widgets/copyright_footer.dart';
import '../widgets/destination_image.dart';
import '../widgets/home_insights.dart';
import '../widgets/site_navigation_header.dart';
import 'admin_destinations_screen.dart';
import 'detail_screen.dart';
import 'faq_screen.dart';
import 'nalar_category_screen.dart';
import 'news_events_screen.dart';
import '../utils/nalar_card_images.dart';

const _opkCategories = [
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
];

const _designationStatuses = culturalHeritageDesignationStatuses;

String? _normalizedDesignationStatus(String? status) =>
    normalizeCulturalHeritageDesignationStatus(status);

String? opkCategoryForRecord(CulturalRecord record) =>
    record.details['opk_category'] ??
    switch (record.moduleId) {
      'manuscripts' => 'Manuskrip',
      _ => null,
    };

String _opkStatusForRecord(CulturalRecord record) {
  final designationStatus = record.details['designation_status']?.trim();
  if (designationStatus != null && designationStatus.isNotEmpty) {
    return opkDesignationStatusLabel(designationStatus);
  }
  if (record.moduleId == 'intangible_heritage' &&
      const {
        'Ditetapkan WBTB',
        'Ditetapkan sebagai WBTB Indonesia',
      }.contains(record.details['wbtb_status'])) {
    return 'Ditetapkan WBTB';
  }
  return 'OPK';
}

class CulturalModulesScreen extends StatefulWidget {
  final VoidCallback? onOpenMap;
  final bool hasOverlayHeader;

  const CulturalModulesScreen({
    super.key,
    this.onOpenMap,
    this.hasOverlayHeader = false,
  });

  @override
  State<CulturalModulesScreen> createState() => _CulturalModulesScreenState();
}

class _CulturalModulesScreenState extends State<CulturalModulesScreen> {
  final _catalogKey = GlobalKey();
  final int _factSeed = Random().nextInt(0x7fffffff);

  void _scrollToCatalog() {
    final targetContext = _catalogKey.currentContext;
    if (targetContext == null) return;
    Scrollable.ensureVisible(
      targetContext,
      duration: const Duration(milliseconds: 450),
      curve: Curves.easeInOut,
    );
  }

  void _openCultureCategory(String groupId) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => _CulturalOverviewScreen(initialSection: groupId),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final isWide = MediaQuery.sizeOf(context).width >= 850;
    final publishedNewsEvents =
        state.newsEvents.where((item) => item.isPublished).toList()
          ..sort((a, b) {
            final aDate = a.createdAt ?? a.eventDate;
            final bDate = b.createdAt ?? b.eventDate;
            if (aDate == null) return bDate == null ? 0 : 1;
            if (bDate == null) return -1;
            return bDate.compareTo(aDate);
          });
    final culturalDestinations = state.popularDestinations
        .where((destination) =>
            isCulturalDestinationCategory(destination.category))
        .toList(growable: false);
    final performingArts = culturalDestinations
        .where((destination) =>
            canonicalCulturalDestinationCategory(destination.category) ==
            'WBTB')
        .toList(growable: false);
    final editorDestinations = culturalDestinations
        .where((destination) =>
            canonicalCulturalDestinationCategory(destination.category) !=
            'WBTB')
        .toList(growable: false);
    final facts = _cultureFacts(state.culturalRecords, culturalDestinations);
    final featuredFact = facts.isEmpty ? null : facts[_factSeed % facts.length];
    return ListView(
      padding: EdgeInsets.fromLTRB(
        isWide ? 32 : 16,
        widget.hasOverlayHeader ? 94 : 24,
        isWide ? 32 : 16,
        28,
      ),
      children: [
        if (isWide)
          SizedBox(
            height: 390,
            child: Row(
              children: [
                Expanded(
                  flex: 7,
                  child: _CultureHero(
                    isWide: true,
                    onExplore: _scrollToCatalog,
                  ),
                ),
                const SizedBox(width: 18),
                Expanded(
                  flex: 3,
                  child: NewsEventCarousel(newsEvents: publishedNewsEvents),
                ),
              ],
            ),
          )
        else
          _CultureHero(isWide: false, onExplore: _scrollToCatalog),
        if (!isWide) ...[
          const SizedBox(height: 18),
          SizedBox(
            height: 350,
            child: NewsEventCarousel(newsEvents: publishedNewsEvents),
          ),
        ],
        const SizedBox(height: 28),
        _CulturalExploreSection(
          catalogKey: _catalogKey,
          onCategorySelected: _openCultureCategory,
        ),
        const SizedBox(height: 28),
        const _HomeSectionHeading(
          title: 'Kesenian',
          subtitle:
              'Kesenian adalah hasil karya manusia yang berupa ekspresi jiwa, kreativitas, dan rasa keindahan yang dituangkan melalui media visual, audio, gerak, atau kata-kata',
        ),
        const SizedBox(height: 12),
        if (performingArts.isEmpty)
          const _CultureEmptyState(
            icon: Icons.theater_comedy_outlined,
            title: 'Koleksi kesenian sedang disiapkan',
            message:
                'Kesenian akan tampil di sini setelah tersedia di katalog budaya.',
          )
        else
          _PerformingArtsCollage(
            destinations: performingArts,
            onTap: (destination) => _openDestination(
              context,
              state.allDestinations,
              destination,
            ),
          ),
        if (editorDestinations.isNotEmpty) ...[
          const SizedBox(height: 28),
          const _HomeSectionHeading(
            title: 'Pilihan Editor',
            subtitle: 'Objek budaya Garut yang siap dijelajahi.',
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 250,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount:
                  editorDestinations.length > 6 ? 6 : editorDestinations.length,
              separatorBuilder: (_, __) => const SizedBox(width: 12),
              itemBuilder: (context, index) {
                final destination = editorDestinations[index];
                return _FeaturedCultureCard(
                  destination: destination,
                  onTap: () => _openDestination(
                    context,
                    state.allDestinations,
                    destination,
                  ),
                );
              },
            ),
          ),
        ],
        const SizedBox(height: 28),
        Row(
          children: [
            const Expanded(
              child: _HomeSectionHeading(
                title: 'Berita & Event',
                subtitle: 'Informasi dan kegiatan kebudayaan terbaru di Garut.',
              ),
            ),
            InkWell(
              key: const ValueKey('news-events-more'),
              borderRadius: BorderRadius.circular(20),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const NewsEventsScreen(),
                ),
              ),
              child: Ink(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: AppColors.green,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Selengkapnya',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    SizedBox(width: 4),
                    Icon(
                      Icons.chevron_right,
                      size: 16,
                      color: Colors.white,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (publishedNewsEvents.isEmpty)
          const _CultureEmptyState(
            icon: Icons.newspaper_outlined,
            title: 'Belum ada berita atau event',
            message:
                'Berita dan event yang dipublikasikan akan ditampilkan di sini.',
          )
        else
          SizedBox(
            height: 250,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: publishedNewsEvents.length,
              separatorBuilder: (_, __) => const SizedBox(width: 12),
              itemBuilder: (context, index) {
                final item = publishedNewsEvents[index];
                return _NewsEventListTile(
                  newsEvent: item,
                  onTap: () => _showNewsEventDetails(context, item),
                );
              },
            ),
          ),
        const SizedBox(height: 36),
        const _NalarSection(),
        const SizedBox(height: 28),
        const _HomeSectionHeading(
          title: 'Tahukah Kamu?',
          subtitle: 'Fakta budaya dari informasi yang sudah tercatat.',
        ),
        const SizedBox(height: 12),
        if (featuredFact == null)
          const _CultureEmptyState(
            icon: Icons.lightbulb_outline,
            title: 'Fakta budaya akan hadir di sini',
            message:
                'Saat informasi budaya tersedia, satu fakta akan dipilih untuk menemani penjelajahanmu.',
          )
        else
          _CultureFactCard(fact: featuredFact),
        const SizedBox(height: 28),
        const _HomeSectionHeading(
          title: 'Peta Budaya',
          subtitle: 'Temukan sebaran lokasi budaya di Kabupaten Garut.',
        ),
        const SizedBox(height: 12),
        if (culturalDestinations.isEmpty)
          const _MapPreviewEmptyState()
        else
          DestinationMiniMap(
            title: 'Sebaran lokasi budaya Garut',
            destinations: culturalDestinations,
            onTap: (destination) =>
                _openDestination(context, state.allDestinations, destination),
          ),
        if (widget.onOpenMap != null) ...[
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.centerRight,
            child: OutlinedButton.icon(
              onPressed: widget.onOpenMap,
              icon: const Icon(Icons.map_outlined),
              label: Text('Buka Peta Budaya'),
            ),
          ),
        ],
        const SizedBox(height: 36),
        _CultureFooter(
          onAbout: () => Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => const FaqScreen()),
          ),
        ),
      ],
    );
  }

  void _openDestination(
    BuildContext context,
    List<Destination> allDestinations,
    Destination destination,
  ) {
    final index =
        allDestinations.indexWhere((item) => item.id == destination.id);
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => DetailScreen(initialIndex: index < 0 ? 0 : index),
      ),
    );
  }
}

class _CulturalExploreSection extends StatelessWidget {
  final GlobalKey catalogKey;
  final ValueChanged<String> onCategorySelected;

  const _CulturalExploreSection({
    required this.catalogKey,
    required this.onCategorySelected,
  });

  @override
  Widget build(BuildContext context) => Column(
        key: catalogKey,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              final title = Text(
                'JELAJAHI KEBUDAYAAN GARUT',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      color: AppColors.green,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.4,
                    ),
              );
              final description = Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Telusuri kekayaan budaya Garut, mulai dari peninggalan bersejarah hingga tradisi yang masih hidup di masyarakat.',
                    style: TextStyle(
                      color: AppColors.text,
                      fontSize: 15,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 14),
                  InkWell(
                    key: const ValueKey('cultural-explore-more'),
                    borderRadius: BorderRadius.circular(20),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const _CulturalOverviewScreen(),
                      ),
                    ),
                    child: Ink(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.green,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Selengkapnya',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          SizedBox(width: 4),
                          Icon(
                            Icons.chevron_right,
                            size: 16,
                            color: Colors.white,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              );

              if (constraints.maxWidth < 650) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    title,
                    const SizedBox(height: 10),
                    description,
                  ],
                );
              }
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(width: 300, child: title),
                  const SizedBox(width: 24),
                  Expanded(child: description),
                ],
              );
            },
          ),
          const SizedBox(height: 20),
          LayoutBuilder(
            builder: (context, constraints) {
              final columns = constraints.maxWidth >= 700 ? 2 : 1;
              final cardWidth =
                  (constraints.maxWidth - (columns - 1) * 18) / columns;
              return Wrap(
                spacing: 18,
                runSpacing: 18,
                children: [
                  _CultureCategoryCard(
                    key: const ValueKey(
                      'culture-category-cultural_heritage',
                    ),
                    width: cardWidth,
                    title: 'Objek Diduga Cagar Budaya',
                    description:
                        'Benda, bangunan, struktur, situs, dan kawasan bersejarah.',
                    imageAsset: 'assets/images/candi_cangkuang.jpg',
                    onTap: () => onCategorySelected('cultural_heritage'),
                  ),
                  _CultureCategoryCard(
                    key: const ValueKey('culture-category-opk'),
                    width: cardWidth,
                    title: 'Objek Pemajuan Kebudayaan',
                    description:
                        'Tradisi, kesenian, bahasa, manuskrip, permainan, dan pengetahuan lokal.',
                    imageAsset: 'assets/images/badeng.jpg',
                    onTap: () => onCategorySelected('opk'),
                  ),
                ],
              );
            },
          ),
        ],
      );
}

class _CulturalOverviewScreen extends StatefulWidget {
  final String initialSection;

  const _CulturalOverviewScreen({
    this.initialSection = 'Overview',
  });

  @override
  State<_CulturalOverviewScreen> createState() =>
      _CulturalOverviewScreenState();
}

class _CulturalOverviewScreenState extends State<_CulturalOverviewScreen> {
  late String _activeSection;

  @override
  void initState() {
    super.initState();
    _activeSection = widget.initialSection;
  }

  void _openCategory(String groupId) =>
      setState(() => _activeSection = groupId);

  Widget _tabPill({
    required String label,
    required IconData icon,
    required bool selected,
    required VoidCallback onTap,
  }) =>
      Padding(
        padding: const EdgeInsets.only(right: 10, bottom: 8),
        child: InkWell(
          borderRadius: BorderRadius.circular(30),
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
            decoration: BoxDecoration(
              color: selected ? AppColors.green : const Color(0xFFEDF2F8),
              borderRadius: BorderRadius.circular(30),
              border: Border.all(
                color: selected ? AppColors.green : const Color(0xFFCBD8E8),
                width: 1.2,
              ),
              boxShadow: selected
                  ? [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.15),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ]
                  : null,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  icon,
                  size: 16,
                  color: selected ? Colors.white : AppColors.green,
                ),
                const SizedBox(width: 8),
                Text(
                  label,
                  style: TextStyle(
                    color: selected ? Colors.white : const Color(0xFF10263E),
                    fontSize: 13,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.sizeOf(context).width >= 850;
    return Scaffold(
      backgroundColor: const Color(0xFFF7F8FA),
      appBar: const SiteNavigationHeader(title: 'Jelajahi Kebudayaan Garut'),
      floatingActionButton: _activeSection == 'Overview' ||
              !context.watch<AppState>().isContentAdmin
          ? null
          : FloatingActionButton.extended(
              onPressed: () async {
                final messenger = ScaffoldMessenger.of(context);
                final saved = await Navigator.of(context).push<bool>(
                  MaterialPageRoute(
                    builder: (_) => DestinationEditorScreen(
                      initialObjectType: _activeSection == 'cultural_heritage'
                          ? 'ODCB'
                          : 'OPK',
                    ),
                  ),
                );
                if (saved == true) {
                  messenger.showSnackBar(
                    const SnackBar(
                      content: Text('Data berhasil ditambahkan.'),
                    ),
                  );
                }
              },
              backgroundColor: const Color(0xFF10263E),
              foregroundColor: Colors.white,
              icon: const Icon(Icons.add),
              label: Text(
                _activeSection == 'cultural_heritage'
                    ? 'Tambah cagar budaya'
                    : 'Tambah OPK',
              ),
            ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1180),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  border: Border(
                    bottom: BorderSide(color: Color(0xFFE5E7EB)),
                  ),
                ),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _tabPill(
                        label: 'Overview',
                        icon: Icons.dashboard_outlined,
                        selected: _activeSection == 'Overview',
                        onTap: () => setState(
                          () => _activeSection = 'Overview',
                        ),
                      ),
                      _tabPill(
                        label: 'Objek Diduga Cagar Budaya',
                        icon: Icons.account_balance_outlined,
                        selected: _activeSection == 'cultural_heritage',
                        onTap: () => _openCategory('cultural_heritage'),
                      ),
                      _tabPill(
                        label: 'Objek Pemajuan Kebudayaan',
                        icon: Icons.theater_comedy_outlined,
                        selected: _activeSection == 'opk',
                        onTap: () => _openCategory('opk'),
                      ),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: _activeSection == 'Overview'
                    ? ListView(
                        padding: EdgeInsets.all(isWide ? 24 : 18),
                        children: [
                          const Text(
                            'KEBUDAYAAN GARUT',
                            style: TextStyle(
                              color: AppColors.green,
                              fontFamily: 'serif',
                              fontSize: 32,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.5,
                            ),
                          ),
                          const SizedBox(height: 20),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 18,
                              vertical: 12,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFD3E2F4),
                              borderRadius: BorderRadius.circular(8),
                              border:
                                  Border.all(color: const Color(0xFFB5D0ED)),
                            ),
                            child: const Text(
                              'Warisan Budaya: Identitas dan Kekayaan Garut',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF0F2C4C),
                              ),
                            ),
                          ),
                          const SizedBox(height: 18),
                          const Text(
                            'Warisan budaya Garut mencakup peninggalan bersejarah dan tradisi yang diwariskan dari generasi ke generasi. Cagar budaya menyimpan jejak perjalanan daerah, sementara objek pemajuan kebudayaan merangkum ekspresi, pengetahuan, dan praktik yang terus hidup di tengah masyarakat.',
                            style: TextStyle(
                              fontSize: 14.5,
                              height: 1.65,
                              color: Color(0xFF374151),
                            ),
                          ),
                          const SizedBox(height: 16),
                          const Text(
                            'Kekayaan budaya tersebut membentuk identitas masyarakat Garut dan menjadi tanggung jawab bersama untuk dijaga. Melalui dokumentasi, pengenalan, dan pewarisan kepada generasi muda, nilai-nilai budaya lokal dapat terus dikenal dan berkembang.',
                            style: TextStyle(
                              fontSize: 14.5,
                              height: 1.65,
                              color: Color(0xFF374151),
                            ),
                          ),
                        ],
                      )
                    : _CulturalCategoryScreen(
                        key: ValueKey('culture-section-$_activeSection'),
                        groupId: _activeSection,
                        embedded: true,
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CulturalCategoryScreen extends StatefulWidget {
  final String groupId;
  final bool embedded;

  const _CulturalCategoryScreen({
    super.key,
    required this.groupId,
    this.embedded = false,
  });

  @override
  State<_CulturalCategoryScreen> createState() =>
      _CulturalCategoryScreenState();
}

class _CulturalCategoryScreenState extends State<_CulturalCategoryScreen> {
  final _searchController = TextEditingController();
  late String _activeTab;
  String _query = '';
  String? _selectedClass;
  String? _selectedOpkCategory;
  String? _selectedStatus;

  @override
  void initState() {
    super.initState();
    _activeTab = widget.embedded ? 'Katalog' : 'Overview';
  }

  bool get _isHeritage => widget.groupId == 'cultural_heritage';

  String get _title =>
      _isHeritage ? 'Objek Diduga Cagar Budaya' : 'Objek Pemajuan Kebudayaan';

  String get _imageAsset => _isHeritage
      ? 'assets/images/candi_cangkuang.jpg'
      : 'assets/images/badeng.jpg';

  List<String> get _classifications => const [
        'Belum diklasifikasikan',
        'Benda',
        'Bangunan',
        'Struktur',
        'Situs',
        'Kawasan',
      ];

  List<CulturalModule> get _modules => _isHeritage
      ? [CulturalModule.fromId('cultural_heritage')!]
      : CulturalModule.all
          .where((module) => module.id != 'cultural_heritage')
          .toList(growable: false);

  void _switchTab(String tab) {
    if (_activeTab == tab) return;
    setState(() => _activeTab = tab);
  }

  void _selectCategory(String category) {
    setState(() {
      if (_isHeritage) {
        _selectedClass = category;
      } else {
        _selectedOpkCategory = category;
      }
      _activeTab = 'Katalog';
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Widget _tabPill(String label, IconData icon) {
    final selected = label == _activeTab;
    return Padding(
      padding: const EdgeInsets.only(right: 10, bottom: 8),
      child: InkWell(
        borderRadius: BorderRadius.circular(30),
        onTap: () => _switchTab(label),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            color: selected ? AppColors.green : const Color(0xFFEDF2F8),
            borderRadius: BorderRadius.circular(30),
            border: Border.all(
              color: selected ? AppColors.green : const Color(0xFFCBD8E8),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon,
                  size: 16, color: selected ? Colors.white : AppColors.green),
              const SizedBox(width: 7),
              Text(
                label,
                style: TextStyle(
                  color: selected ? Colors.white : AppColors.text,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final allRecords = _modules
        .expand(
          (module) => mergeCulturalModuleDestinations(
            module: module,
            records: state.culturalRecordsFor(module.id),
            destinations: state.allDestinations,
          ),
        )
        .toList(growable: false);
    final queryTerms = '$_query ${state.query}'
        .toLowerCase()
        .split(RegExp(r'\s+'))
        .where((term) => term.isNotEmpty);
    final records = allRecords.where((record) {
      final searchableText =
          '${record.title} ${record.location} ${record.description}'
              .toLowerCase();
      final matchesQuery = queryTerms.every(searchableText.contains);
      final heritageClass = record.details['heritage_class'];
      final status = _isHeritage
          ? _normalizedDesignationStatus(
              record.details['designation_status'],
            )
          : _opkStatusForRecord(record);
      return matchesQuery &&
          (_selectedClass == null || heritageClass == _selectedClass) &&
          (_selectedOpkCategory == null ||
              opkCategoryForRecord(record) == _selectedOpkCategory) &&
          (_selectedStatus == null || status == _selectedStatus);
    }).toList(growable: false);
    final availableStatuses = _isHeritage
        ? _designationStatuses
        : opkDesignationStatuses.map(opkDesignationStatusLabel).toList();
    final categories = _isHeritage ? _classifications : _opkCategories;

    if (widget.embedded) {
      return _buildCatalog(
        key: const ValueKey('culture-section-catalog'),
        records: records,
        totalCount: allRecords.length,
        availableStatuses: availableStatuses,
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF7F8FA),
      appBar: SiteNavigationHeader(title: _title),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(bottom: BorderSide(color: Color(0xFFE5E7EB))),
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1180),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _tabPill('Overview', Icons.dashboard_outlined),
                      _tabPill('Katalog', Icons.list_alt_outlined),
                      _tabPill('Kategori', Icons.category_outlined),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 180),
              child: switch (_activeTab) {
                'Katalog' => _buildCatalog(
                    key: const ValueKey('culture-category-catalog'),
                    records: records,
                    totalCount: allRecords.length,
                    availableStatuses: availableStatuses,
                  ),
                'Kategori' => _buildCategories(
                    key: const ValueKey('culture-category-sections'),
                    categories: categories,
                  ),
                _ => _buildOverview(
                    key: const ValueKey('culture-category-overview'),
                    recordCount: allRecords.length,
                  ),
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOverview({
    required Key key,
    required int recordCount,
  }) {
    final isWide = MediaQuery.sizeOf(context).width >= 850;
    return ListView(
      key: key,
      padding: const EdgeInsets.all(24),
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1180),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(22),
                  child: SizedBox(
                    height: isWide ? 300 : 230,
                    width: double.infinity,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        Image.asset(_imageAsset, fit: BoxFit.cover),
                        const DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [Colors.black12, Colors.black87],
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              Text(
                                _title,
                                style: Theme.of(context)
                                    .textTheme
                                    .headlineSmall
                                    ?.copyWith(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w900,
                                    ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                _isHeritage
                                    ? 'Warisan kebendaan Garut yang menyimpan jejak sejarah, ilmu pengetahuan, dan identitas masyarakat.'
                                    : 'Tradisi, kesenian, bahasa, dan pengetahuan lokal yang hidup dan diwariskan di Garut.',
                                style: const TextStyle(
                                  color: Colors.white,
                                  height: 1.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  _isHeritage
                      ? 'Mengenal Cagar Budaya'
                      : 'Mengenal Objek Pemajuan Kebudayaan',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: AppColors.green,
                        fontWeight: FontWeight.w800,
                      ),
                ),
                const SizedBox(height: 8),
                Text(
                  _isHeritage
                      ? 'Cagar budaya mencakup benda, bangunan, struktur, situs, atau kawasan yang memiliki nilai penting bagi sejarah dan kebudayaan. Katalog ini memuat $recordCount entri untuk membantu masyarakat mengenali warisan budaya Garut.'
                      : 'Objek Pemajuan Kebudayaan (OPK) meliputi tradisi lisan, manuskrip, adat istiadat, ritus, pengetahuan, teknologi, seni, bahasa, permainan, dan olahraga tradisional. Katalog ini memuat $recordCount entri budaya Garut.',
                  style: const TextStyle(
                    color: Color(0xFF4B5563),
                    height: 1.65,
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  'Jelajahi bagian',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: AppColors.green,
                        fontWeight: FontWeight.w800,
                      ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    ActionChip(
                      avatar: const Icon(Icons.list_alt_outlined),
                      label: const Text('Buka katalog'),
                      onPressed: () => _switchTab('Katalog'),
                    ),
                    ActionChip(
                      avatar: const Icon(Icons.category_outlined),
                      label: Text(_isHeritage ? 'Klasifikasi' : 'Kategori OPK'),
                      onPressed: () => _switchTab('Kategori'),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                _CultureEmptyState(
                  icon: _isHeritage
                      ? Icons.account_balance_outlined
                      : Icons.theater_comedy_outlined,
                  title: _isHeritage
                      ? 'Warisan budaya kebendaan'
                      : 'Warisan budaya yang hidup',
                  message: _isHeritage
                      ? 'Jelajahi objek bersejarah yang tercatat dalam katalog Cagar Budaya Garut.'
                      : 'Temukan ragam tradisi dan ekspresi budaya yang tumbuh di tengah masyarakat.',
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCategories({
    required Key key,
    required List<String> categories,
  }) =>
      ListView(
        key: key,
        padding: const EdgeInsets.all(24),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1180),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _isHeritage ? 'Klasifikasi Cagar Budaya' : 'Kategori OPK',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          color: AppColors.green,
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _isHeritage
                        ? 'Pilih klasifikasi untuk melihat objek yang sesuai.'
                        : 'Pilih salah satu dari sepuluh kategori pemajuan kebudayaan.',
                    style: const TextStyle(color: AppColors.muted),
                  ),
                  const SizedBox(height: 18),
                  Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      for (final category in categories)
                        ActionChip(
                          avatar: Icon(
                            _isHeritage
                                ? Icons.account_balance_outlined
                                : _opkCategoryIcon(category),
                          ),
                          label: Text(category),
                          onPressed: () => _selectCategory(category),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      );

  Widget _buildCatalog({
    required Key key,
    required List<CulturalRecord> records,
    required int totalCount,
    required List<String> availableStatuses,
  }) {
    final allDestinations = context.read<AppState>().allDestinations;
    return ListView(
      key: key,
      padding: const EdgeInsets.all(20),
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1180),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Katalog $_title',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: AppColors.green,
                        fontWeight: FontWeight.w800,
                      ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Menampilkan ${records.length} dari $totalCount entri.',
                  style: const TextStyle(color: AppColors.muted),
                ),
                const SizedBox(height: 16),
                TextField(
                  key: const ValueKey('culture-category-search'),
                  controller: _searchController,
                  onChanged: (value) => setState(() => _query = value),
                  decoration: InputDecoration(
                    hintText: 'Cari nama objek atau lokasi',
                    prefixIcon: const Icon(Icons.search),
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: Color(0xFFD8DFE8)),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: Color(0xFFD8DFE8)),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  children: [
                    if (_isHeritage)
                      _FilterDropdown<String>(
                        value: _classifications.contains(_selectedClass)
                            ? _selectedClass
                            : null,
                        hint: 'Klasifikasi',
                        options: _classifications,
                        onChanged: (value) =>
                            setState(() => _selectedClass = value),
                      ),
                    if (!_isHeritage)
                      _FilterDropdown<String>(
                        value: _opkCategories.contains(_selectedOpkCategory)
                            ? _selectedOpkCategory
                            : null,
                        hint: 'Kategori OPK',
                        options: _opkCategories,
                        onChanged: (value) =>
                            setState(() => _selectedOpkCategory = value),
                      ),
                    _FilterDropdown<String>(
                      value: availableStatuses.contains(_selectedStatus)
                          ? _selectedStatus
                          : null,
                      hint: _isHeritage
                          ? 'Status penetapan'
                          : 'Status penetapan OPK',
                      options: availableStatuses,
                      onChanged: (value) =>
                          setState(() => _selectedStatus = value),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                if (records.isEmpty)
                  _CultureEmptyState(
                    icon: _query.isEmpty
                        ? (_isHeritage
                            ? Icons.account_balance_outlined
                            : Icons.theater_comedy_outlined)
                        : Icons.search_off_outlined,
                    title: _query.isEmpty
                        ? 'Koleksi $_title sedang disiapkan'
                        : 'Belum ada hasil yang cocok',
                    message: _query.isEmpty
                        ? 'Entri akan tampil di sini setelah tersedia di katalog budaya.'
                        : 'Coba kata kunci lain atau hapus filter pencarian.',
                  )
                else
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final columnCount = constraints.maxWidth >= 900 ? 3 : 2;
                      return GridView.builder(
                        key: const ValueKey('culture-record-grid'),
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: records.length,
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: columnCount,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                          mainAxisExtent: 258,
                        ),
                        itemBuilder: (context, index) {
                          final record = records[index];
                          return _CatalogRecordTile(
                            module: CulturalModule.fromId(record.moduleId)!,
                            record: record,
                            relatedDestination:
                                _destinationForRecord(record, allDestinations),
                          );
                        },
                      );
                    },
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

IconData _opkCategoryIcon(String category) => switch (category) {
      'Tradisi Lisan' => Icons.record_voice_over_outlined,
      'Manuskrip' => Icons.menu_book_outlined,
      'Adat Istiadat' => Icons.groups_outlined,
      'Ritus' => Icons.volunteer_activism_outlined,
      'Pengetahuan Tradisional' => Icons.lightbulb_outline,
      'Teknologi Tradisional' => Icons.handyman_outlined,
      'Seni' => Icons.theater_comedy_outlined,
      'Bahasa' => Icons.translate_outlined,
      'Permainan Rakyat' => Icons.sports_kabaddi_outlined,
      'Olahraga Tradisional' => Icons.sports_outlined,
      _ => Icons.category_outlined,
    };

List<CulturalRecord> mergeCulturalModuleDestinations({
  required CulturalModule module,
  required List<CulturalRecord> records,
  required List<Destination> destinations,
}) {
  final category = canonicalCulturalDestinationCategory(module.title);
  if (category == null) return records;

  final matchingDestinations = {
    for (final destination in destinations)
      if (canonicalCulturalDestinationCategory(destination.category) ==
          category)
        destination.name.trim().toLowerCase(): destination,
  };
  final enrichedRecords = records.map((record) {
    final destination = matchingDestinations[record.title.trim().toLowerCase()];
    if (destination == null) return record;
    return CulturalRecord(
      id: record.id,
      moduleId: record.moduleId,
      title: record.title,
      description: record.description,
      location: record.location,
      latitude: record.latitude,
      longitude: record.longitude,
      imageUrls: record.imageUrls,
      details: {
        ...record.details,
        if (destination.heritageClass.isNotEmpty)
          'heritage_class': destination.heritageClass,
        if (destination.designationStatus.isNotEmpty)
          'designation_status': destination.designationStatus,
        if (destination.verificationStatus.isNotEmpty)
          'verification_status': destination.verificationStatus,
        if (destination.sourceReference.isNotEmpty)
          'source_reference': destination.sourceReference,
      },
      updatedAt: record.updatedAt,
    );
  }).toList(growable: false);
  final recordTitles = enrichedRecords
      .map((record) => record.title.trim().toLowerCase())
      .toSet();
  final additionalRecords = destinations.where((destination) {
    return canonicalCulturalDestinationCategory(destination.category) ==
            category &&
        !recordTitles.contains(destination.name.trim().toLowerCase());
  }).map((destination) {
    return CulturalRecord(
      id: -destination.id,
      moduleId: module.id,
      title: destination.name,
      description: destination.description,
      location: destination.location,
      latitude: destination.latitude,
      longitude: destination.longitude,
      imageUrls:
          destination.imageUrl.isEmpty ? const [] : [destination.imageUrl],
      details: {
        'history': destination.history,
        'heritage_class': destination.heritageClass,
        'designation_status': destination.designationStatus,
        'verification_status': destination.verificationStatus,
        'source_reference': destination.sourceReference,
      },
      updatedAt: destination.practicalInfoUpdatedAt,
    );
  });
  return [...enrichedRecords, ...additionalRecords];
}

CulturalRecord? culturalRecordForDestination(
  Destination destination,
  List<CulturalRecord> records,
) {
  final destinationName = destination.name.trim().toLowerCase();
  for (final record in records) {
    if (record.title.trim().toLowerCase() == destinationName) return record;
  }
  return null;
}

void _openCulturalRecord(
  BuildContext context,
  CulturalModule module,
  CulturalRecord record, {
  String fallbackImageAsset = '',
}) {
  final destinations = context.read<AppState>().allDestinations;
  final relatedDestination = _destinationForRecord(record, destinations);
  if (relatedDestination != null) {
    final index = destinations
        .indexWhere((destination) => destination.id == relatedDestination.id);
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => DetailScreen(
          initialIndex: index,
          culturalRecord: record,
        ),
      ),
    );
    return;
  }

  Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => CulturalRecordDetailScreen(
        module: module,
        record: record,
        fallbackImageAsset: fallbackImageAsset,
      ),
    ),
  );
}

Destination? _destinationForRecord(
  CulturalRecord record,
  List<Destination> destinations,
) {
  for (final destination in destinations) {
    if (destination.name.trim().toLowerCase() ==
        record.title.trim().toLowerCase()) {
      return destination;
    }
  }
  return null;
}

List<_CultureFact> _cultureFacts(
  List<CulturalRecord> records,
  List<Destination> destinations,
) {
  final facts = <_CultureFact>[];
  for (final record in records.where(
    (item) => item.details['verification_status'] == 'Terverifikasi',
  )) {
    final module = CulturalModule.fromId(record.moduleId);
    final text = [
      record.description,
      record.details['history'] ?? '',
      record.details['folklore'] ?? '',
      record.details['philosophical_value'] ?? '',
    ].firstWhere(
      (value) => value.trim().length >= 40,
      orElse: () => '',
    );
    if (text.isNotEmpty) {
      facts.add(_CultureFact(
        title: record.title,
        source: module?.title ?? 'Katalog Budaya Garut',
        text: text,
      ));
    }
  }
  for (final destination in destinations) {
    final text = destination.history.trim().length >= 40
        ? destination.history
        : destination.description;
    if (text.trim().length >= 40) {
      facts.add(_CultureFact(
        title: destination.name,
        source: destination.location,
        text: text,
      ));
    }
  }
  return facts;
}

class CulturalCatalogSummary {
  final int entryCount;
  final int categoryCount;
  final int locationCount;

  const CulturalCatalogSummary({
    required this.entryCount,
    required this.categoryCount,
    required this.locationCount,
  });

  factory CulturalCatalogSummary.fromSources({
    required List<CulturalRecord> records,
    required List<Destination> destinations,
  }) {
    final recordTitles =
        records.map((record) => record.title.trim().toLowerCase()).toSet();
    final additionalDestinations = destinations
        .where((destination) =>
            !recordTitles.contains(destination.name.trim().toLowerCase()))
        .toList(growable: false);
    final categories = <String>{
      for (final record in records) record.moduleId,
      for (final destination in destinations)
        switch (destination.category.trim().toLowerCase()) {
          'cagar budaya' => 'cultural_heritage',
          'warisan budaya tak benda' => 'intangible_heritage',
          final category => category,
        },
    };
    final locations = <String>{
      for (final record in records)
        if (record.location.trim().isNotEmpty)
          record.location.trim().toLowerCase(),
      for (final destination in destinations)
        if (destination.location.trim().isNotEmpty)
          destination.location.trim().toLowerCase(),
    };
    return CulturalCatalogSummary(
      entryCount: records.length + additionalDestinations.length,
      categoryCount: categories.length,
      locationCount: locations.length,
    );
  }
}

class _HomeSectionHeading extends StatelessWidget {
  final String title;
  final String subtitle;

  const _HomeSectionHeading({required this.title, required this.subtitle});

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: AppColors.green,
                  fontWeight: FontWeight.w800,
                ),
          ),
          const SizedBox(height: 4),
          Text(subtitle, style: const TextStyle(color: AppColors.muted)),
        ],
      );
}

class _CultureCategoryCard extends StatelessWidget {
  final double width;
  final String title;
  final String description;
  final String imageAsset;
  final VoidCallback onTap;

  const _CultureCategoryCard({
    super.key,
    required this.width,
    required this.title,
    required this.description,
    required this.imageAsset,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => SizedBox(
        width: width,
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(24),
          child: InkWell(
            key: ValueKey('culture-category-card-$title'),
            borderRadius: BorderRadius.circular(24),
            onTap: onTap,
            child: Ink(
              height: 270,
              decoration: BoxDecoration(
                color: AppColors.green,
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.14),
                    blurRadius: 16,
                    offset: const Offset(0, 7),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(21),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.asset(
                      imageAsset,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) =>
                          const ColoredBox(
                        color: AppColors.green,
                        child: Icon(
                          Icons.account_balance_outlined,
                          color: Colors.white54,
                          size: 64,
                        ),
                      ),
                    ),
                    const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Color(0xB0000000),
                            Color(0x28000000),
                            Color(0xD9000000),
                          ],
                          stops: [0, 0.48, 1],
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(22),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title.toUpperCase(),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context)
                                .textTheme
                                .titleLarge
                                ?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w900,
                              height: 1.05,
                              shadows: const [
                                Shadow(
                                  color: Colors.black54,
                                  blurRadius: 8,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            description,
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w500,
                              height: 1.45,
                              shadows: [
                                Shadow(
                                  color: Colors.black54,
                                  blurRadius: 6,
                                ),
                              ],
                            ),
                          ),
                          const Spacer(),
                          DecoratedBox(
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.36),
                              borderRadius: BorderRadius.circular(24),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.68),
                              ),
                            ),
                            child: const Padding(
                              padding: EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 9,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Flexible(
                                    child: Text(
                                      'Jelajahi kategori',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                  SizedBox(width: 8),
                                  Icon(
                                    Icons.arrow_forward,
                                    color: Colors.white,
                                    size: 18,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
}

class _CultureEmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;

  const _CultureEmptyState({
    required this.icon,
    required this.title,
    required this.message,
  });

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 22),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFD8DFE8)),
        ),
        child: Column(
          children: [
            Icon(icon, size: 34, color: AppColors.green.withValues(alpha: 0.8)),
            const SizedBox(height: 10),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 5),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.muted,
                fontSize: 12,
                height: 1.4,
              ),
            ),
          ],
        ),
      );
}

class _FeaturedCultureCard extends StatelessWidget {
  final Destination destination;
  final VoidCallback onTap;

  const _FeaturedCultureCard({
    required this.destination,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width < 600 ? 230.0 : 270.0;
    return SizedBox(
      width: width,
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: DestinationImage(
                  url: destination.imageUrl,
                  fallbackAsset: destination.imageAsset,
                  width: width,
                  height: 170,
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      destination.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const Icon(Icons.location_on_outlined,
                            size: 14, color: AppColors.muted),
                        const SizedBox(width: 3),
                        Expanded(
                          child: Text(
                            destination.location,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.muted,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PerformingArtsCollage extends StatelessWidget {
  final List<Destination> destinations;
  final ValueChanged<Destination> onTap;

  const _PerformingArtsCollage({
    required this.destinations,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, constraints) {
          final items = destinations.take(5).toList(growable: false);
          if (constraints.maxWidth < 700) {
            final cardWidth = (constraints.maxWidth - 12) / 2;
            return Wrap(
              spacing: 12,
              runSpacing: 14,
              children: [
                for (final destination in items)
                  _PerformingArtsImageCard(
                    destination: destination,
                    width: cardWidth,
                    imageHeight: cardWidth * 0.82,
                    onTap: () => onTap(destination),
                  ),
              ],
            );
          }

          Widget cardAt(int index) {
            if (index >= items.length) return const SizedBox.shrink();
            final destination = items[index];
            return _PerformingArtsImageCard(
              destination: destination,
              width: 220,
              imageHeight: 176,
              onTap: () => onTap(destination),
            );
          }

          Widget cell(Widget child) => Expanded(
                child: Center(child: child),
              );

          final lowerRow = switch (items.length) {
            3 => [const SizedBox.shrink(), cardAt(2), const SizedBox.shrink()],
            4 => [cardAt(2), cardAt(3), const SizedBox.shrink()],
            _ => [cardAt(2), cardAt(3), cardAt(4)],
          };

          return Column(
            children: [
              SizedBox(
                height: 240,
                child: Row(
                  children: [
                    cell(cardAt(0)),
                    cell(
                      Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            'SENI',
                            style: Theme.of(context)
                                .textTheme
                                .displaySmall
                                ?.copyWith(
                                  color: AppColors.green,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 1.5,
                                ),
                          ),
                        ],
                      ),
                    ),
                    cell(cardAt(1)),
                  ],
                ),
              ),
              if (items.length > 2) ...[
                const SizedBox(height: 16),
                SizedBox(
                  height: 240,
                  child: Row(
                    children: lowerRow.map(cell).toList(growable: false),
                  ),
                ),
              ],
            ],
          );
        },
      );
}

class _PerformingArtsImageCard extends StatelessWidget {
  final Destination destination;
  final double width;
  final double imageHeight;
  final VoidCallback onTap;

  const _PerformingArtsImageCard({
    required this.destination,
    required this.width,
    required this.imageHeight,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => SizedBox(
        width: width,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Material(
              color: AppColors.green.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(20),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: onTap,
                child: SizedBox(
                  height: imageHeight,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      DestinationImage(
                        url: destination.imageUrl,
                        fallbackAsset: destination.imageAsset,
                        width: width,
                        height: imageHeight,
                      ),
                      const DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.transparent,
                              Color(0x99000000),
                            ],
                            stops: [0.48, 1],
                          ),
                        ),
                      ),
                      Positioned(
                        left: 10,
                        bottom: 10,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black87,
                            borderRadius: BorderRadius.circular(24),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'Selengkapnya',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              SizedBox(width: 4),
                              Icon(
                                Icons.chevron_right,
                                size: 16,
                                color: Colors.white,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              destination.name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
            ),
          ],
        ),
      );
}

class _CultureFact {
  final String title;
  final String source;
  final String text;

  const _CultureFact({
    required this.title,
    required this.source,
    required this.text,
  });
}

class _NalarCategoryOption {
  final String title;
  final String description;
  final String imageAsset;
  final Uint8List? imageBytes;
  final IconData icon;

  const _NalarCategoryOption({
    required this.title,
    required this.description,
    required this.imageAsset,
    this.imageBytes,
    required this.icon,
  });
}

class _NalarSection extends StatelessWidget {
  const _NalarSection();

  static final _categories = [
    _NalarCategoryOption(
      title: 'PRODUK\nHUKUM',
      description:
          'Ada beragam regulasi dan dokumen hukum bidang kebudayaan Garut yang dapat kalian akses di sini secara terbuka.',
      imageAsset: 'assets/images/nalar_produk_hukum.jpg',
      imageBytes: NalarCardImages.produkHukumBytes,
      icon: Icons.gavel_outlined,
    ),
    _NalarCategoryOption(
      title: 'BUKU\nDIGITAL',
      description:
          'Ada beragam Buku Digital dan naskah sejarah kebudayaan yang dapat kalian baca dan unduh dengan gratis.',
      imageAsset: 'assets/images/nalar_buku_digital.jpg',
      imageBytes: NalarCardImages.bukuDigitalBytes,
      icon: Icons.menu_book_outlined,
    ),
    _NalarCategoryOption(
      title: 'KAJIAN &\nLITERASI',
      description:
          'Ada beragam hasil kajian, penelitian, dan literasi kebudayaan Garut yang dapat kalian pelajari dengan gratis.',
      imageAsset: 'assets/images/nalar_kajian.jpg',
      imageBytes: NalarCardImages.kajianBytes,
      icon: Icons.auto_stories_outlined,
    ),
  ];

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              final title = Text(
                'NALAR',
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      color: AppColors.text,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 2.0,
                    ),
              );
              final descriptionWidget = Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  RichText(
                    text: TextSpan(
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: AppColors.text,
                            height: 1.5,
                            fontSize: 15,
                          ),
                      children: const [
                        TextSpan(text: 'Kata '),
                        TextSpan(
                          text: 'nalar merujuk pada',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                        TextSpan(
                          text:
                              ' kemampuan berpikir secara logis, rasional, dan kritis.',
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  InkWell(
                    borderRadius: BorderRadius.circular(20),
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const NalarCategoryScreen(
                            category: 'Overview',
                          ),
                        ),
                      );
                    },
                    child: Ink(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF1E2421),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Selengkapnya',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          SizedBox(width: 4),
                          Icon(
                            Icons.chevron_right,
                            size: 16,
                            color: Colors.white,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              );

              if (constraints.maxWidth < 650) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    title,
                    const SizedBox(height: 10),
                    descriptionWidget,
                  ],
                );
              }
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(width: 220, child: title),
                  const SizedBox(width: 24),
                  Expanded(child: descriptionWidget),
                ],
              );
            },
          ),
          const SizedBox(height: 28),
          LayoutBuilder(
            builder: (context, constraints) {
              final columns = constraints.maxWidth >= 950
                  ? 3
                  : constraints.maxWidth >= 600
                      ? 2
                      : 1;
              final cardWidth =
                  (constraints.maxWidth - (columns - 1) * 18) / columns;
              return Wrap(
                spacing: 18,
                runSpacing: 18,
                children: [
                  for (final category in _categories)
                    SizedBox(
                      width: cardWidth,
                      child: _NalarCategoryCard(category: category),
                    ),
                ],
              );
            },
          ),
        ],
      );
}

class _NalarCategoryCard extends StatelessWidget {
  final _NalarCategoryOption category;

  const _NalarCategoryCard({required this.category});

  String _cleanCategoryTitle(String rawTitle) {
    if (rawTitle.contains('PRODUK')) return 'Produk Hukum';
    if (rawTitle.contains('BUKU')) return 'Buku Digital';
    return 'Kajian';
  }

  @override
  Widget build(BuildContext context) {
    final targetCategory = _cleanCategoryTitle(category.title);

    return Container(
      constraints: const BoxConstraints(minHeight: 280),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: const Color(0xFFD4E3C6).withValues(alpha: 0.6),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: Stack(
          fit: StackFit.passthrough,
          children: [
            // 1. Full Background Image
            Positioned.fill(
              child: category.imageBytes != null
                  ? Image.memory(
                      category.imageBytes!,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) => Container(
                        color: const Color(0xFF263228),
                        child: const Center(
                          child: Icon(Icons.menu_book, color: Colors.white54),
                        ),
                      ),
                    )
                  : Image.asset(
                      category.imageAsset,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) => Container(
                        color: const Color(0xFF263228),
                        child: const Center(
                          child: Icon(Icons.menu_book, color: Colors.white54),
                        ),
                      ),
                    ),
            ),
            // 2. Full Gradient Overlay for readability
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.black.withValues(alpha: 0.72),
                      Colors.black.withValues(alpha: 0.45),
                      Colors.black.withValues(alpha: 0.85),
                    ],
                    stops: const [0.0, 0.45, 1.0],
                  ),
                ),
              ),
            ),
            // 3. Card Content
            Padding(
              padding: const EdgeInsets.all(22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Category Title
                      Text(
                        category.title,
                        style: const TextStyle(
                          fontFamily: 'serif',
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.2,
                          height: 1.15,
                          color: Colors.white,
                          shadows: [
                            Shadow(
                              color: Colors.black54,
                              blurRadius: 6,
                              offset: Offset(0, 2),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      // Description
                      Text(
                        category.description,
                        style: TextStyle(
                          fontSize: 13,
                          height: 1.5,
                          color: Colors.white.withValues(alpha: 0.9),
                          shadows: const [
                            Shadow(
                              color: Colors.black54,
                              blurRadius: 4,
                              offset: Offset(0, 1),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  // Selengkapnya Pill Button
                  Align(
                    alignment: Alignment.bottomLeft,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(22),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => NalarCategoryScreen(
                            category: targetCategory,
                          ),
                        ),
                      ),
                      child: Ink(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 9,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.55),
                          borderRadius: BorderRadius.circular(22),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.65),
                            width: 1,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.3),
                              blurRadius: 8,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'Selengkapnya',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            SizedBox(width: 4),
                            Icon(
                              Icons.chevron_right,
                              size: 16,
                              color: Colors.white,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CultureFactCard extends StatelessWidget {
  final _CultureFact fact;

  const _CultureFactCard({required this.fact});

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: const Color(0xFFEAF1F8),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFD2DFEC)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.lightbulb_outline, color: AppColors.green),
            const SizedBox(height: 10),
            Text(
              fact.text,
              maxLines: 4,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 15, height: 1.5),
            ),
            const SizedBox(height: 10),
            Text(
              '${fact.title} · ${fact.source}',
              style: const TextStyle(
                color: AppColors.muted,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      );
}

class _MapPreviewEmptyState extends StatelessWidget {
  const _MapPreviewEmptyState();

  @override
  Widget build(BuildContext context) => Container(
        height: 180,
        width: double.infinity,
        decoration: BoxDecoration(
          color: const Color(0xFFDCE6F0),
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.map_outlined, size: 48, color: AppColors.green),
            SizedBox(height: 8),
            Text(
              'Titik budaya akan tampil setelah data lokasi tersedia.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.muted),
            ),
          ],
        ),
      );
}

class _CultureFooter extends StatelessWidget {
  final VoidCallback onAbout;

  const _CultureFooter({required this.onAbout});

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(20, 22, 20, 8),
        decoration: BoxDecoration(
          color: const Color(0xFFE0E7EF),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'SILOKA GARUT',
              style: TextStyle(
                color: AppColors.green,
                fontWeight: FontWeight.w800,
                letterSpacing: 1,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Katalog informasi Pokok Kebudayaan dan Warisan Kabupaten Garut.',
              style: TextStyle(color: AppColors.muted, height: 1.4),
            ),
            const SizedBox(height: 8),
            const Text(
              'Sumber katalog: Supabase · Informasi dikelola melalui SILOKA GARUT.',
              style: TextStyle(color: AppColors.muted, fontSize: 12),
            ),
            const SizedBox(height: 6),
            const Text(
              'Kontak: Dinas Pariwisata dan Kebudayaan Kabupaten Garut melalui kanal resmi pemerintah daerah.',
              style: TextStyle(color: AppColors.muted, fontSize: 12),
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: onAbout,
                child: const Text('Tentang & FAQ'),
              ),
            ),
            const CopyrightFooter(),
          ],
        ),
      );
}

class _FilterDropdown<T extends String> extends StatelessWidget {
  final String? value;
  final String hint;
  final List<T> options;
  final ValueChanged<String?> onChanged;

  const _FilterDropdown({
    required this.value,
    required this.hint,
    required this.options,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    const allValue = '__all_filters__';
    final uniqueOptions = options.toSet().toList(growable: false);
    final normalizedValue =
        value != null && uniqueOptions.contains(value) ? value : allValue;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFD8DFE8)),
      ),
      child: DropdownButton<String>(
        value: normalizedValue,
        hint: Text(hint, style: const TextStyle(fontSize: 12)),
        underline: const SizedBox.shrink(),
        isDense: true,
        items: [
          DropdownMenuItem<String>(
            value: allValue,
            child: Text(
              'Semua ${hint}',
              style: const TextStyle(fontSize: 12),
            ),
          ),
          ...uniqueOptions.map(
            (option) => DropdownMenuItem<String>(
              value: option,
              child: Text(
                option,
                style: const TextStyle(fontSize: 12),
              ),
            ),
          ),
        ],
        onChanged: (selected) {
          onChanged(selected == allValue ? null : selected);
        },
      ),
    );
  }
}

class _CultureHero extends StatefulWidget {
  final bool isWide;
  final VoidCallback onExplore;

  const _CultureHero({
    required this.isWide,
    required this.onExplore,
  });

  @override
  State<_CultureHero> createState() => _CultureHeroState();
}

class _CultureHeroState extends State<_CultureHero> {
  static const _images = [
    'assets/images/candi_cangkuang.jpg',
    'assets/images/kampung_pulo.jpg',
    'assets/images/badeng.jpg',
  ];

  final _pageController = PageController();
  int _currentPage = 0;
  Timer? _autoPlayTimer;

  @override
  void initState() {
    super.initState();
    _autoPlayTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (!mounted || !_pageController.hasClients) return;
      _pageController.animateToPage(
        (_currentPage + 1) % _images.length,
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeInOut,
      );
    });
  }

  @override
  void dispose() {
    _autoPlayTimer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: SizedBox(
        height: widget.isWide ? 390 : 400,
        child: Stack(
          fit: StackFit.expand,
          children: [
            PageView.builder(
              key: const ValueKey('culture-hero-carousel'),
              controller: _pageController,
              itemCount: _images.length,
              onPageChanged: (index) => setState(() => _currentPage = index),
              itemBuilder: (context, index) => Image.asset(
                _images[index],
                fit: BoxFit.cover,
              ),
            ),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.centerRight,
                  end: Alignment.centerLeft,
                  colors: [
                    Color(0x120D2037),
                    Color(0x54102949),
                    Color(0xE6102949),
                  ],
                ),
              ),
            ),
            Positioned(
              top: 18,
              right: 20,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.32),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (var index = 0; index < _images.length; index++)
                        Padding(
                          padding: EdgeInsets.only(
                            left: index == 0 ? 0 : 8,
                          ),
                          child: Semantics(
                            button: true,
                            selected: _currentPage == index,
                            label: 'Tampilkan foto ${index + 1}',
                            child: GestureDetector(
                              onTap: () => _pageController.animateToPage(
                                index,
                                duration: const Duration(milliseconds: 300),
                                curve: Curves.easeInOut,
                              ),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 180),
                                width: _currentPage == index ? 18 : 8,
                                height: 8,
                                decoration: BoxDecoration(
                                  color: _currentPage == index
                                      ? Colors.white
                                      : Colors.white.withValues(alpha: 0.55),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.all(widget.isWide ? 32 : 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      'SILOKA GARUT  ·  PUSAT INFORMASI KEBUDAYAAN',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 9,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Warisan Budaya\nKabupaten Garut',
                        style: Theme.of(context)
                            .textTheme
                            .headlineMedium
                            ?.copyWith(
                              color: Colors.white,
                              height: 1.08,
                              fontWeight: FontWeight.w800,
                              fontSize: widget.isWide ? 38 : 30,
                            ),
                      ),
                      const SizedBox(height: 8),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 700),
                        child: const Text(
                          'Kenali cagar budaya, kesenian, adat istiadat, dan pengetahuan lokal yang membentuk identitas Garut.',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 13,
                            height: 1.55,
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),
                      FilledButton.icon(
                        onPressed: widget.onExplore,
                        icon: const Icon(Icons.arrow_forward),
                        label: const Text('Jelajahi koleksi'),
                        style: FilledButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: AppColors.green,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class NewsEventCarousel extends StatefulWidget {
  final List<NewsEvent> newsEvents;

  const NewsEventCarousel({super.key, required this.newsEvents});

  @override
  State<NewsEventCarousel> createState() => _NewsEventCarouselState();
}

class _NewsEventCarouselState extends State<NewsEventCarousel> {
  final _pageController = PageController();
  Timer? _autoPlayTimer;
  int _currentPage = 0;

  List<NewsEvent> get _displayedEvents =>
      widget.newsEvents.take(3).toList(growable: false);

  @override
  void initState() {
    super.initState();
    _startAutoPlay();
  }

  @override
  void didUpdateWidget(covariant NewsEventCarousel oldWidget) {
    super.didUpdateWidget(oldWidget);
    final currentCount = _displayedEvents.length;
    final oldCount = oldWidget.newsEvents.take(3).length;
    if (currentCount != oldCount) {
      _currentPage = 0;
      if (_pageController.hasClients) _pageController.jumpToPage(0);
    }
    if (currentCount > 1 && _autoPlayTimer == null) {
      _startAutoPlay();
    } else if (currentCount < 2) {
      _autoPlayTimer?.cancel();
      _autoPlayTimer = null;
    }
  }

  void _startAutoPlay() {
    final count = _displayedEvents.length;
    if (count < 2) return;
    _autoPlayTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (!mounted || !_pageController.hasClients) return;
      final currentTotal = _displayedEvents.length;
      if (currentTotal < 2) return;
      final nextPage = (_currentPage + 1) % currentTotal;
      _pageController.animateToPage(
        nextPage,
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeInOut,
      );
    });
  }

  @override
  void dispose() {
    _autoPlayTimer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final events = _displayedEvents;
    return Material(
      color: const Color(0xFF0D2746),
      borderRadius: BorderRadius.circular(24),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: events.isEmpty
            ? null
            : () => _showNewsEventDetails(
                  context,
                  events[_currentPage.clamp(0, events.length - 1)],
                ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            PageView.builder(
              key: const ValueKey('culture-news-carousel'),
              controller: _pageController,
              itemCount: events.isEmpty ? 1 : events.length,
              onPageChanged: (index) => setState(() => _currentPage = index),
              itemBuilder: (context, index) {
                if (events.isEmpty) return _buildEmptySlide();
                return _buildNewsSlide(events[index]);
              },
            ),
            if (events.length > 1)
              Positioned(
                top: 14,
                right: 16,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.32),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (var index = 0; index < events.length; index++)
                          Padding(
                            padding: EdgeInsets.only(left: index == 0 ? 0 : 8),
                            child: Semantics(
                              button: true,
                              selected: _currentPage == index,
                              label: 'Tampilkan berita ${index + 1}',
                              child: GestureDetector(
                                onTap: () => _pageController.animateToPage(
                                  index,
                                  duration: const Duration(milliseconds: 300),
                                  curve: Curves.easeInOut,
                                ),
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 180),
                                  width: _currentPage == index ? 18 : 8,
                                  height: 8,
                                  decoration: BoxDecoration(
                                    color: _currentPage == index
                                        ? Colors.white
                                        : Colors.white.withValues(alpha: 0.55),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildNewsSlide(NewsEvent item) => Stack(
        fit: StackFit.expand,
        children: [
          if (item.imageUrl.isNotEmpty)
            Image.network(
              item.imageUrl,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => _newsImagePlaceholder(item.type),
            )
          else
            _newsImagePlaceholder(item.type),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0x33000000),
                  Color(0x14000000),
                  Color(0xE6000000),
                ],
                stops: [0, 0.35, 1],
              ),
            ),
          ),
          Positioned(
            top: 14,
            left: 16,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: AppColors.green,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                child: Text(
                  item.type.toUpperCase(),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.8,
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            left: 20,
            right: 18,
            bottom: 16,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (item.eventDate != null) ...[
                  Text(
                    _newsEventDate(item.eventDate!),
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 6),
                ],
                Text(
                  item.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    height: 1.15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  item.description,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFFD6E3F0),
                    fontSize: 12,
                    height: 1.35,
                  ),
                ),
                if (item.location.isNotEmpty ||
                    (item.type == 'Event' && item.ticketPrice.isNotEmpty))
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      [
                        if (item.location.isNotEmpty) item.location,
                        if (item.type == 'Event' && item.ticketPrice.isNotEmpty)
                          'Tiket: ${item.ticketPrice}',
                      ].join(' · '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xFFD6E3F0),
                        fontSize: 11,
                      ),
                    ),
                  ),
                const SizedBox(height: 6),
                const Text(
                  'Baca selengkapnya  →',
                  style: TextStyle(
                    color: Color(0xFFBFD8F2),
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      );

  Widget _buildEmptySlide() => Stack(
        fit: StackFit.expand,
        children: [
          _newsImagePlaceholder(null),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0x33000000), Color(0xE6000000)],
              ),
            ),
          ),
          const Positioned(
            left: 20,
            right: 18,
            bottom: 18,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Berita & Event',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                SizedBox(height: 8),
                Text(
                  'Informasi kegiatan kebudayaan Garut akan tampil di sini.',
                  style: TextStyle(
                    color: Color(0xFFD6E3F0),
                    fontSize: 13,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      );

  Widget _newsImagePlaceholder(String? type) => Container(
        color: const Color(0xFF183D67),
        child: Center(
          child: Icon(
            type == 'Event' ? Icons.event_outlined : Icons.newspaper_outlined,
            color: const Color(0xFFBFD8F2),
            size: 54,
          ),
        ),
      );
}

String _newsEventDate(DateTime date) =>
    '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';

Widget _newsEventImagePlaceholder(String type) => Container(
      color: const Color(0xFF183D67),
      child: Center(
        child: Icon(
          type == 'Event' ? Icons.event_outlined : Icons.newspaper_outlined,
          color: const Color(0xFFBFD8F2),
          size: 40,
        ),
      ),
    );

void _showNewsEventDetails(BuildContext context, NewsEvent item) {
  Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => NewsEventDetailScreen(newsEvent: item),
    ),
  );
}

class _NewsEventListTile extends StatelessWidget {
  final NewsEvent newsEvent;
  final VoidCallback onTap;

  const _NewsEventListTile({
    required this.newsEvent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width < 600 ? 230.0 : 270.0;
    return SizedBox(
      width: width,
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (newsEvent.imageUrl.isNotEmpty)
                Image.network(
                  newsEvent.imageUrl,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) =>
                      _newsEventImagePlaceholder(newsEvent.type),
                )
              else
                _newsEventImagePlaceholder(newsEvent.type),
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0x12000000), Color(0xE6000000)],
                    stops: [0.25, 1],
                  ),
                ),
              ),
              Positioned(
                top: 12,
                left: 12,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: AppColors.green,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    child: Text(
                      newsEvent.type.toUpperCase(),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.6,
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                left: 14,
                right: 14,
                bottom: 14,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (newsEvent.eventDate != null) ...[
                      Text(
                        _newsEventDate(newsEvent.eventDate!),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Color(0xFFD6E3F0),
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                    ],
                    Text(
                      newsEvent.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        height: 1.2,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (newsEvent.location.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        newsEvent.location,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Color(0xFFD6E3F0),
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CatalogRecordTile extends StatelessWidget {
  final CulturalModule module;
  final CulturalRecord record;
  final Destination? relatedDestination;

  const _CatalogRecordTile({
    required this.module,
    required this.record,
    required this.relatedDestination,
  });

  @override
  Widget build(BuildContext context) {
    final imageUrl = record.imageUrls.isNotEmpty
        ? record.imageUrls.first
        : relatedDestination?.imageUrl ?? '';
    final imageAsset = relatedDestination?.imageAsset ?? '';
    return Card(
      elevation: 0,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: Color(0xFFE0E5EB)),
      ),
      child: InkWell(
        onTap: () => _openCulturalRecord(
          context,
          module,
          record,
          fallbackImageAsset: imageAsset,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: 142,
              width: double.infinity,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  imageUrl.isNotEmpty || imageAsset.isNotEmpty
                      ? DestinationImage(
                          url: imageUrl,
                          fallbackAsset: imageAsset,
                          width: double.infinity,
                          height: 142,
                          radius: 0,
                        )
                      : Container(
                          color: const Color(0xFFEAF1F8),
                          child: Icon(
                            _moduleIcon(module.id),
                            color: AppColors.green,
                            size: 44,
                          ),
                        ),
                  if (context.watch<AppState>().isContentAdmin)
                    Positioned(
                      top: 8,
                      right: 8,
                      child: Material(
                        color: Colors.white,
                        shape: const CircleBorder(),
                        elevation: 2,
                        child: PopupMenuButton<String>(
                          tooltip: 'Aksi data budaya',
                          icon: const Icon(Icons.more_vert, size: 20),
                          onSelected: (action) async {
                            final appState = context.read<AppState>();
                            final isDestination =
                                relatedDestination != null || record.id < 0;
                            if (action == 'edit') {
                              if (isDestination) {
                                final dest = relatedDestination ??
                                    appState.allDestinations.firstWhere(
                                      (d) =>
                                          d.id == -record.id ||
                                          d.name.trim().toLowerCase() ==
                                              record.title.trim().toLowerCase(),
                                    );
                                final saved =
                                    await Navigator.of(context).push<bool>(
                                  MaterialPageRoute(
                                    builder: (_) => DestinationEditorScreen(
                                      destination: dest,
                                    ),
                                  ),
                                );
                                if (saved == true && context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content:
                                          Text('Data berhasil diperbarui.'),
                                    ),
                                  );
                                }
                              } else {
                                final saved = await Navigator.of(context)
                                    .push<CulturalRecord>(
                                  MaterialPageRoute(
                                    builder: (_) => CulturalRecordEditorScreen(
                                      module: module,
                                      record: record,
                                    ),
                                  ),
                                );
                                if (saved != null && context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content:
                                          Text('Data berhasil diperbarui.'),
                                    ),
                                  );
                                }
                              }
                            } else if (action == 'delete') {
                              final confirmed = await showConfirmationDialog(
                                context: context,
                                title: 'Hapus data budaya?',
                                message:
                                    'Yakin ingin menghapus "${record.title}"?',
                                confirmLabel: 'HAPUS',
                              );
                              if (!confirmed || !context.mounted) return;
                              try {
                                if (isDestination) {
                                  final destId = relatedDestination?.id ??
                                      appState.allDestinations
                                          .firstWhere(
                                            (d) =>
                                                d.id == -record.id ||
                                                d.name.trim().toLowerCase() ==
                                                    record.title
                                                        .trim()
                                                        .toLowerCase(),
                                          )
                                          .id;
                                  await appState.deleteDestination(destId);
                                } else {
                                  await appState
                                      .deleteCulturalRecord(record.id);
                                }
                                if (!context.mounted) return;
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Data berhasil dihapus.'),
                                  ),
                                );
                              } on Exception catch (error) {
                                if (!context.mounted) return;
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content:
                                        Text('Gagal menghapus data: $error'),
                                  ),
                                );
                              }
                            }
                          },
                          itemBuilder: (_) => const [
                            PopupMenuItem(
                              value: 'edit',
                              child: ListTile(
                                leading: Icon(Icons.edit_outlined),
                                title: Text('Edit / Update'),
                                contentPadding: EdgeInsets.zero,
                                visualDensity: VisualDensity.compact,
                              ),
                            ),
                            PopupMenuItem(
                              value: 'delete',
                              child: ListTile(
                                leading: Icon(Icons.delete_outline,
                                    color: Colors.red),
                                title: Text('Hapus / Delete',
                                    style: TextStyle(color: Colors.red)),
                                contentPadding: EdgeInsets.zero,
                                visualDensity: VisualDensity.compact,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(11, 9, 11, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      record.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      [
                        record.location,
                        record.details['heritage_class'] ?? module.category,
                      ].where((value) => value.isNotEmpty).join(' · '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 11,
                      ),
                    ),
                    const Spacer(),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            module.id == 'cultural_heritage'
                                ? 'Objek Cagar Budaya'
                                : 'Status: ${_opkStatusForRecord(record)}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.muted,
                              fontSize: 10,
                            ),
                          ),
                        ),
                        const Icon(
                          Icons.arrow_forward,
                          color: AppColors.muted,
                          size: 16,
                        ),
                      ],
                    ),
                    if (record.details['verification_status'] ==
                        'Perlu verifikasi') ...[
                      const SizedBox(height: 4),
                      const _DraftStatusBadge(),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DraftStatusBadge extends StatelessWidget {
  const _DraftStatusBadge();

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: const Color(0xFFFFF4D6),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFFE7C96B)),
        ),
        child: const Text(
          'Draf · perlu verifikasi',
          style: TextStyle(
            color: Color(0xFF805B00),
            fontSize: 10,
            fontWeight: FontWeight.w600,
          ),
        ),
      );
}

class CulturalModuleRecordsScreen extends StatelessWidget {
  final CulturalModule module;

  const CulturalModuleRecordsScreen({super.key, required this.module});

  Future<void> _addRecord(BuildContext context) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => CulturalRecordEditorScreen(module: module),
      ),
    );
  }

  Future<void> _editRecord(
    BuildContext context,
    CulturalRecord record,
  ) async {
    await Navigator.of(context).push<CulturalRecord>(
      MaterialPageRoute<CulturalRecord>(
        builder: (_) => CulturalRecordEditorScreen(
          module: module,
          record: record,
        ),
      ),
    );
  }

  Future<void> _deleteRecord(
    BuildContext context,
    CulturalRecord record,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus data budaya?'),
        content: Text('Data "${record.title}" akan dihapus dari Supabase.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    try {
      await context.read<AppState>().deleteCulturalRecord(record.id);
    } on Exception catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal menghapus data: $error')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final records = state.culturalRecordsFor(module.id);
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: SiteNavigationHeader(title: module.title),
      body: records.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'Belum ada data ${module.title} di katalog Supabase.',
                  textAlign: TextAlign.center,
                ),
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: records.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final record = records[index];
                return Card(
                  child: ListTile(
                    leading: record.imageUrls.isEmpty
                        ? const CircleAvatar(
                            child: Icon(Icons.account_balance_outlined),
                          )
                        : ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: Image.network(
                              record.imageUrls.first,
                              width: 52,
                              height: 52,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) =>
                                  const Icon(Icons.broken_image_outlined),
                            ),
                          ),
                    title: Text(record.title),
                    subtitle: Text(
                      [
                        record.location.isEmpty
                            ? module.category
                            : record.location,
                        if (record.details['verification_status'] ==
                            'Perlu verifikasi')
                          'Draf · perlu verifikasi',
                      ].join(' · '),
                    ),
                    trailing: state.isContentAdmin
                        ? PopupMenuButton<String>(
                            onSelected: (action) {
                              if (action == 'edit') {
                                _editRecord(context, record);
                              } else if (action == 'delete') {
                                _deleteRecord(context, record);
                              }
                            },
                            itemBuilder: (_) => const [
                              PopupMenuItem(
                                value: 'edit',
                                child: Text('Edit'),
                              ),
                              PopupMenuItem(
                                value: 'delete',
                                child: Text('Hapus'),
                              ),
                            ],
                          )
                        : const Icon(Icons.chevron_right),
                    onTap: () => _openCulturalRecord(context, module, record),
                  ),
                );
              },
            ),
      floatingActionButton: state.isContentAdmin
          ? FloatingActionButton.extended(
              onPressed: () => _addRecord(context),
              icon: const Icon(Icons.add),
              label: const Text('Tambah data'),
            )
          : null,
    );
  }
}

class CulturalRecordDetailScreen extends StatelessWidget {
  final CulturalModule module;
  final CulturalRecord record;
  final String fallbackImageAsset;

  const CulturalRecordDetailScreen({
    super.key,
    required this.module,
    required this.record,
    this.fallbackImageAsset = '',
  });

  @override
  Widget build(BuildContext context) {
    final details = module.fields
        .where((field) => (record.details[field.key] ?? '').trim().isNotEmpty)
        .toList();
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: SiteNavigationHeader(title: record.title),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (record.details['verification_status'] == 'Perlu verifikasi')
            Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF4D6),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFE7C96B)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.info_outline, color: Color(0xFF805B00)),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Entri awal ini belum diverifikasi. Periksa sumber dan inventaris resmi sebelum menggunakannya sebagai data faktual.',
                      style: TextStyle(height: 1.4),
                    ),
                  ),
                ],
              ),
            ),
          if (record.imageUrls.isNotEmpty || fallbackImageAsset.isNotEmpty)
            SizedBox(
              height: 240,
              child: PageView(
                children: record.imageUrls.isNotEmpty
                    ? record.imageUrls
                        .map(
                          (url) => Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: Image.network(
                                url,
                                fit: BoxFit.contain,
                                errorBuilder: (_, __, ___) => const Center(
                                  child: Icon(
                                    Icons.broken_image_outlined,
                                    size: 48,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        )
                        .toList()
                    : [
                        Image.asset(
                          fallbackImageAsset,
                          fit: BoxFit.contain,
                          errorBuilder: (_, __, ___) => const Center(
                            child: Icon(Icons.broken_image_outlined, size: 48),
                          ),
                        ),
                      ],
              ),
            ),
          const SizedBox(height: 14),
          Text(record.title, style: Theme.of(context).textTheme.headlineSmall),
          if (record.location.isNotEmpty)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.place_outlined),
              title: Text(record.location),
              subtitle: record.latitude == null
                  ? null
                  : Text('${record.latitude}, ${record.longitude}'),
            ),
          if (module.id == 'cultural_heritage')
            _CulturalHeritageMap(record: record),
          if (record.description.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Text(record.description),
            ),
          for (final field in details)
            _DetailValue(
              label: field.label,
              value: isTranslatableCulturalField(field.key)
                  ? record.details[field.key]!
                  : record.details[field.key]!,
            ),
        ],
      ),
    );
  }
}

class _DetailValue extends StatelessWidget {
  final String label;
  final String value;

  const _DetailValue({required this.label, required this.value});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            SelectableText(value),
            const Divider(),
          ],
        ),
      );
}

class _CulturalHeritageMap extends StatelessWidget {
  final CulturalRecord record;

  const _CulturalHeritageMap({required this.record});

  @override
  Widget build(BuildContext context) {
    final geoJson = record.details['boundary_geojson']?.trim() ?? '';
    List<List<LatLng>> rings = const [];
    var invalidGeoJson = false;
    if (geoJson.isNotEmpty) {
      try {
        rings = _readPolygonRings(jsonDecode(geoJson));
        invalidGeoJson = rings.isEmpty;
      } on FormatException {
        invalidGeoJson = true;
      }
    }

    final center = record.latitude != null
        ? LatLng(record.latitude!, record.longitude!)
        : rings.isNotEmpty
            ? rings.first.first
            : null;
    if (center == null) {
      if (!invalidGeoJson) return const SizedBox.shrink();
      return const ListTile(
        leading: Icon(Icons.warning_amber),
        title: Text('Batas kawasan tidak dapat ditampilkan.'),
        subtitle: Text('Periksa format GeoJSON pada data Supabase.'),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 8),
          child: Text(
            'Peta lokasi dan batas kawasan',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
        SizedBox(
          height: 260,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: FlutterMap(
              options: MapOptions(
                initialCenter: center,
                initialZoom: rings.isEmpty ? 14 : 12,
              ),
              children: [
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'id.go.garut.guriang_garut',
                ),
                if (rings.isNotEmpty)
                  PolygonLayer(
                    polygons: [
                      for (final ring in rings)
                        Polygon(
                          points: ring,
                          color: AppColors.green.withValues(alpha: 0.18),
                          borderColor: AppColors.green,
                          borderStrokeWidth: 2,
                        ),
                    ],
                  ),
                if (record.latitude != null)
                  MarkerLayer(
                    markers: [
                      Marker(
                        point: center,
                        width: 36,
                        height: 36,
                        child: const Icon(
                          Icons.location_on,
                          color: Colors.red,
                          size: 34,
                        ),
                      ),
                    ],
                  ),
                const RichAttributionWidget(
                  attributions: [
                    TextSourceAttribution('OpenStreetMap contributors'),
                  ],
                ),
              ],
            ),
          ),
        ),
        if (invalidGeoJson)
          const Padding(
            padding: EdgeInsets.only(top: 6),
            child: Text(
              'GeoJSON batas tidak valid; peta hanya menunjukkan koordinat.',
              style: TextStyle(color: Colors.deepOrange),
            ),
          ),
      ],
    );
  }

  List<List<LatLng>> _readPolygonRings(Object? value) {
    if (value is! Map) return const [];
    final type = value['type'];
    if (type == 'Feature') return _readPolygonRings(value['geometry']);
    if (type == 'FeatureCollection') {
      final features = value['features'];
      if (features is! List) return const [];
      return features.expand(_readPolygonRings).toList();
    }
    if (type != 'Polygon' && type != 'MultiPolygon') return const [];
    final coordinates = value['coordinates'];
    if (coordinates is! List) return const [];
    return _collectRings(coordinates);
  }

  List<List<LatLng>> _collectRings(Object? value) {
    if (value is! List) return const [];
    if (value.length >= 4 && value.every(_isCoordinatePair)) {
      return [
        [
          for (final point in value)
            LatLng(
              (point[1] as num).toDouble(),
              (point[0] as num).toDouble(),
            ),
        ],
      ];
    }
    return value.expand(_collectRings).toList();
  }

  bool _isCoordinatePair(Object? value) =>
      value is List && value.length >= 2 && value[0] is num && value[1] is num;
}

class CulturalRecordEditorScreen extends StatefulWidget {
  final CulturalModule module;
  final CulturalRecord? record;
  final CulturalRecord? initialRecord;

  const CulturalRecordEditorScreen({
    super.key,
    required this.module,
    this.record,
    this.initialRecord,
  });

  @override
  State<CulturalRecordEditorScreen> createState() =>
      _CulturalRecordEditorScreenState();
}

class _CulturalRecordEditorScreenState
    extends State<CulturalRecordEditorScreen> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _description = TextEditingController();
  final _location = TextEditingController();
  final _latitude = TextEditingController();
  final _longitude = TextEditingController();
  final _imageUrls = TextEditingController();
  final Map<String, TextEditingController> _details = {};
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final record = widget.record ?? widget.initialRecord;
    _title.text = record?.title ?? '';
    _description.text = record?.description ?? '';
    _location.text = record?.location ?? '';
    _latitude.text = record?.latitude?.toString() ?? '';
    _longitude.text = record?.longitude?.toString() ?? '';
    _imageUrls.text = record?.imageUrls.join('\n') ?? '';
    for (final field in widget.module.fields) {
      _details[field.key] = TextEditingController(
        text: field.key == 'designation_status'
            ? _normalizedDesignationStatus(
                  record?.details[field.key],
                ) ??
                ''
            : record?.details[field.key] ??
                (field.key == 'verification_status' ? 'Perlu verifikasi' : ''),
      );
    }
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _location.dispose();
    _latitude.dispose();
    _longitude.dispose();
    _imageUrls.dispose();
    for (final controller in _details.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final verificationStatus = _details['verification_status']?.text.trim();
    final sourceReference = _details['source_reference']?.text.trim() ?? '';
    if (verificationStatus == 'Terverifikasi' && sourceReference.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content:
              Text('Tambahkan sumber sebelum menandai data terverifikasi.'),
        ),
      );
      return;
    }
    final latitude = double.tryParse(_latitude.text.trim());
    final longitude = double.tryParse(_longitude.text.trim());
    if (_latitude.text.trim().isNotEmpty && latitude == null ||
        _longitude.text.trim().isNotEmpty && longitude == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Koordinat harus berupa angka valid.')),
      );
      return;
    }
    if ((_latitude.text.trim().isEmpty) != (_longitude.text.trim().isEmpty)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Isi Latitude dan Longitude bersama-sama, atau kosongkan keduanya.',
          ),
        ),
      );
      return;
    }
    if (latitude != null &&
        (latitude < -90 ||
            latitude > 90 ||
            longitude! < -180 ||
            longitude > 180)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Koordinat GPS tidak valid.')),
      );
      return;
    }
    setState(() => _saving = true);
    final draft = CulturalRecord(
      id: widget.record?.id ?? 0,
      moduleId: widget.module.id,
      title: _title.text.trim(),
      description: _description.text.trim(),
      location: _location.text.trim(),
      latitude: latitude,
      longitude: longitude,
      imageUrls: _imageUrls.text
          .split('\n')
          .map((url) => url.trim())
          .where((url) => url.isNotEmpty)
          .toList(),
      details: {
        for (final entry in _details.entries)
          if (entry.value.text.trim().isNotEmpty)
            entry.key: entry.value.text.trim(),
      },
      updatedAt: DateTime.now().toUtc(),
    );
    try {
      final state = context.read<AppState>();
      late final CulturalRecord savedRecord;
      if (widget.record == null) {
        savedRecord = await state.createCulturalRecord(draft);
      } else {
        await state.updateCulturalRecord(draft);
        savedRecord = draft;
      }
      if (mounted) {
        Navigator.of(context).pop(savedRecord);
      }
    } on Exception catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal menyimpan data: $error')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  List<String>? _optionsFor(String key) => switch (key) {
        'heritage_class' => const [
            'Belum diklasifikasikan',
            'Benda',
            'Bangunan',
            'Struktur',
            'Situs',
            'Kawasan',
          ],
        'designation_status' => _designationStatuses,
        'wbtb_status' => const [
            'OPK',
            'Ditetapkan WBTB',
          ],
        'verification_status' => const [
            'Perlu verifikasi',
            'Terverifikasi',
          ],
        'opk_category' => _opkCategories,
        'entry_type' => const [
            'Glosarium',
            'Aksara Sunda',
            'Paribasa',
            'Pupuh',
            'Cerita rakyat / folklor',
          ],
        'knowledge_type' => const [
            'Pengobatan tradisional',
            'Pertanian / irigasi lokal',
            'Arsitektur rumah adat',
            'Batik Garutan',
            'Kerajinan kulit Sukaregang',
            'Tenun sutra',
            'Lainnya',
          ],
        _ => null,
      };

  Widget _detailField(CulturalField field) {
    final options = _optionsFor(field.key);
    final controller = _details[field.key]!;
    if (options != null) {
      return DropdownButtonFormField<String>(
        initialValue:
            options.contains(controller.text) ? controller.text : null,
        decoration: InputDecoration(labelText: field.label),
        validator: _isRequiredField(field.key)
            ? (value) =>
                value == null ? 'Pilih ${field.label.toLowerCase()}' : null
            : null,
        items: options
            .map((value) => DropdownMenuItem(value: value, child: Text(value)))
            .toList(),
        onChanged: (value) => controller.text = value ?? '',
      );
    }
    return TextFormField(
      controller: controller,
      minLines: _isLongText(field.key) ? 3 : 1,
      maxLines: _isLongText(field.key) ? 8 : 3,
      decoration: InputDecoration(labelText: field.label),
    );
  }

  bool _isRequiredField(String key) => const {
        'heritage_class',
        'designation_status',
        'opk_category',
        'wbtb_status',
      }.contains(key);

  bool _isLongText(String key) => const {
        'transcription',
        'translation_id',
        'translation_en',
        'boundary_geojson',
        'history',
        'transmission',
        'proverb',
        'pupuh',
        'folklore',
        'how_to_play',
        'philosophical_value',
        'process',
      }.contains(key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: SiteNavigationHeader(
        title: widget.record == null ? 'Tambah data budaya' : 'Edit data',
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _title,
              decoration: const InputDecoration(labelText: 'Nama / judul'),
              validator: (value) =>
                  value == null || value.trim().isEmpty ? 'Wajib diisi' : null,
            ),
            TextFormField(
              controller: _description,
              minLines: 2,
              maxLines: 5,
              decoration: const InputDecoration(labelText: 'Deskripsi'),
            ),
            TextFormField(
              controller: _location,
              decoration: const InputDecoration(labelText: 'Lokasi / asal'),
            ),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _latitude,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(labelText: 'Latitude'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _longitude,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(labelText: 'Longitude'),
                  ),
                ),
              ],
            ),
            TextFormField(
              controller: _imageUrls,
              minLines: 2,
              maxLines: 4,
              decoration: const InputDecoration(
                labelText: 'URL foto resolusi tinggi',
                helperText: 'Satu URL gambar per baris.',
              ),
            ),
            const Padding(
              padding: EdgeInsets.only(top: 12, bottom: 4),
              child: Text(
                'Verifikasi data',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
            const Text(
              'Data baru otomatis berstatus Perlu verifikasi. Sertakan referensi sumber sebelum mengubah status menjadi Terverifikasi.',
              style: TextStyle(color: AppColors.muted, fontSize: 12),
            ),
            const SizedBox(height: 8),
            for (final field in widget.module.fields) _detailField(field),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: _saving ? null : _save,
              icon: _saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.save_outlined),
              label: const Text('Simpan ke Supabase'),
            ),
          ],
        ),
      ),
    );
  }
}

IconData _moduleIcon(String id) => switch (id) {
      'manuscripts' => Icons.history_edu_outlined,
      'cultural_heritage' => Icons.account_balance_outlined,
      'intangible_heritage' => Icons.theater_comedy_outlined,
      'language_literature' => Icons.translate_outlined,
      'traditional_games' => Icons.sports_kabaddi_outlined,
      'traditional_knowledge' => Icons.architecture_outlined,
      _ => Icons.category_outlined,
    };
