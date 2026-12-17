import 'package:flutter/material.dart';
import 'package:pointer_interceptor/pointer_interceptor.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/cultural_record.dart';
import '../providers/app_state.dart';
import '../utils/global_search.dart';
import '../widgets/site_navigation_header.dart';
import 'cultural_modules_screen.dart';
import 'detail_screen.dart';
import 'login_screen.dart';
import 'map_screen.dart';
import 'news_events_screen.dart';
import 'profile_screen.dart';

/// Kerangka utama aplikasi dengan katalog, peta, dan profil.
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell>
    with SingleTickerProviderStateMixin {
  int _tab = 0;
  int? _pendingTab;
  late final AnimationController _tabTransitionController;
  late final Animation<double> _tabOpacity;
  bool _searching = false;
  bool _navigationMenuOpen = false;
  bool _navigationHeaderVisible = true;
  final _searchCtl = TextEditingController();

  @override
  void initState() {
    super.initState();
    SiteNavigationActions.onSelectRootTab = _goTab;
    _tabTransitionController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 280),
    )..addListener(_applyPendingTab);
    _tabOpacity = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween<double>(begin: 1, end: 0)
            .chain(CurveTween(curve: Curves.easeIn)),
        weight: 50,
      ),
      TweenSequenceItem(
        tween: Tween<double>(begin: 0, end: 1)
            .chain(CurveTween(curve: Curves.easeOutCubic)),
        weight: 50,
      ),
    ]).animate(_tabTransitionController);
  }

  @override
  void dispose() {
    SiteNavigationActions.onSelectRootTab = null;
    _tabTransitionController.dispose();
    _searchCtl.dispose();
    super.dispose();
  }

  void _applyPendingTab() {
    if (_tabTransitionController.value < 0.5 || _pendingTab == null) return;
    final nextTab = _pendingTab!;
    _pendingTab = null;
    if (mounted) {
      setState(() {
        _tab = nextTab;
        if (nextTab != 0) _navigationHeaderVisible = true;
      });
    }
  }

  void _toggleSearch() {
    setState(() => _searching = !_searching);
    if (!_searching) {
      _searchCtl.clear();
      context.read<AppState>().setQuery('');
    }
  }

  void _goTab(int i) {
    if (i == 1 && context.read<AppState>().user == null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              'Silakan masuk atau daftar untuk membuka Peta Budaya.',
            ),
            action: SnackBarAction(
              label: 'Masuk',
              onPressed: () {
                Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const LoginScreen()));
              },
            ),
          ),
        );
      return;
    }
    if (i == _tab && _pendingTab == null) return;
    _pendingTab = i;
    if (!_tabTransitionController.isAnimating) {
      _tabTransitionController.forward(from: 0);
    }
  }

  bool _handleScrollNotification(ScrollNotification notification) {
    if (_searching ||
        _tab != 0 ||
        notification.depth != 0 ||
        notification.metrics.axis != Axis.vertical) {
      return false;
    }

    final scrollDelta = notification is ScrollUpdateNotification
        ? notification.scrollDelta
        : null;
    final visible = notification.metrics.pixels <= 0 ||
        (scrollDelta != null && scrollDelta < 0);
    final hidden = scrollDelta != null && scrollDelta > 0;
    if ((visible && !_navigationHeaderVisible) ||
        (hidden && _navigationHeaderVisible)) {
      setState(() => _navigationHeaderVisible = visible);
    }
    return false;
  }

  Future<void> _openSearchResult(
    BuildContext context,
    AppState state,
    GlobalSearchResult result,
  ) async {
    _toggleSearch();
    switch (result.type) {
      case GlobalSearchResultType.destination:
        final destination = result.destination!;
        final index = state.allDestinations
            .indexWhere((item) => item.id == destination.id);
        await Navigator.of(context).push<void>(
          MaterialPageRoute(
            builder: (_) => DetailScreen(
              initialIndex: index < 0 ? 0 : index,
              culturalRecord: result.culturalRecord,
            ),
          ),
        );
      case GlobalSearchResultType.culturalRecord:
        final record = result.culturalRecord!;
        CulturalModule? module;
        for (final candidate in CulturalModule.all) {
          if (candidate.id == record.moduleId) {
            module = candidate;
            break;
          }
        }
        final resolvedModule = module;
        if (resolvedModule == null) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Kategori catatan budaya tidak ditemukan.'),
            ),
          );
          return;
        }
        await Navigator.of(context).push<void>(
          MaterialPageRoute(
            builder: (_) => CulturalRecordDetailScreen(
              module: resolvedModule,
              record: record,
            ),
          ),
        );
      case GlobalSearchResultType.news:
      case GlobalSearchResultType.event:
        await Navigator.of(context).push<void>(
          MaterialPageRoute(
            builder: (_) => NewsEventDetailScreen(
              newsEvent: result.newsEvent!,
            ),
          ),
        );
      case GlobalSearchResultType.digitalBook:
        final book = result.digitalBook!;
        final uri = Uri.tryParse(book.pdfUrl);
        if (uri == null || !uri.hasScheme) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Tautan PDF buku tidak valid.')),
          );
          return;
        }
        try {
          final opened =
              await launchUrl(uri, mode: LaunchMode.externalApplication);
          if (!opened && context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('PDF tidak dapat dibuka di perangkat ini.'),
              ),
            );
          }
        } on Exception catch (error) {
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Gagal membuka PDF: $error')),
            );
          }
        }
    }
  }

  Widget _globalSearchPanel(BuildContext context, AppState state) {
    final results = searchEverything(
      query: state.query,
      destinations: state.allDestinations,
      culturalRecords: state.culturalRecords,
      newsEvents: state.newsEvents,
      digitalBooks: state.digitalBooks,
    );
    final top = MediaQuery.paddingOf(context).top + 78;
    final maxHeight =
        (MediaQuery.sizeOf(context).height - top - 16).clamp(0.0, 420.0);
    return Positioned(
      top: top,
      left: 16,
      right: 16,
      child: Center(
        child: PointerInterceptor(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: 760, maxHeight: maxHeight),
            child: Material(
              color: Colors.white,
              elevation: 12,
              borderRadius: BorderRadius.circular(16),
              clipBehavior: Clip.antiAlias,
              child: results.isEmpty
                  ? const Padding(
                      padding: EdgeInsets.all(20),
                      child: Text('Tidak ada hasil yang cocok.'),
                    )
                  : ListView.separated(
                      shrinkWrap: true,
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      itemCount: results.length,
                      separatorBuilder: (_, __) => const Divider(height: 1),
                      itemBuilder: (context, index) {
                        final result = results[index];
                        return ListTile(
                          leading: Icon(_searchResultIcon(result.type)),
                          title: Text(
                            result.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          subtitle: Text(
                            result.subtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          onTap: () => _openSearchResult(context, state, result),
                        );
                      },
                    ),
            ),
          ),
        ),
      ),
    );
  }

  IconData _searchResultIcon(GlobalSearchResultType type) => switch (type) {
        GlobalSearchResultType.destination => Icons.place_outlined,
        GlobalSearchResultType.culturalRecord => Icons.auto_stories_outlined,
        GlobalSearchResultType.news => Icons.newspaper_outlined,
        GlobalSearchResultType.event => Icons.event_outlined,
        GlobalSearchResultType.digitalBook => Icons.menu_book_outlined,
      };

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final tabContent = FadeTransition(
      opacity: _tabOpacity,
      child: IndexedStack(
        index: _tab,
        children: [
          HeroMode(
            enabled: _tab == 0,
            child: CulturalModulesScreen(
              onOpenMap: () => _goTab(1),
              hasOverlayHeader: true,
            ),
          ),
          HeroMode(
            enabled: _tab == 1,
            child: state.user == null
                ? const SizedBox.shrink()
                : MapScreen(
                    isActive: _tab == 1,
                    isInteractive: !_navigationMenuOpen,
                  ),
          ),
          HeroMode(
            enabled: _tab == 2,
            child: const Padding(
              padding: EdgeInsets.only(top: 78),
              child: ProfileScreen(),
            ),
          ),
        ],
      ),
    );
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(78),
        child: ClipRect(
          child: AnimatedSlide(
            key: const ValueKey('main-navigation-header'),
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeInOut,
            offset:
                _navigationHeaderVisible ? Offset.zero : const Offset(0, -1),
            child: SiteNavigationHeader(
              activeItem: switch (_tab) {
                0 => 'Beranda',
                1 => 'Peta Budaya',
                2 => 'Profil',
                _ => null,
              },
              onSearchToggle: _toggleSearch,
              onNavigationMenuChanged: (isOpen) {
                if (_navigationMenuOpen != isOpen) {
                  setState(() => _navigationMenuOpen = isOpen);
                }
              },
              onSearchChanged: (value) =>
                  context.read<AppState>().setQuery(value),
              searchController: _searchCtl,
              searchActive: _searching,
            ),
          ),
        ),
      ),
      body: NotificationListener<ScrollNotification>(
        onNotification: _handleScrollNotification,
        child: Stack(
          children: [
            Positioned.fill(child: tabContent),
            if (_searching && state.query.trim().isNotEmpty)
              _globalSearchPanel(context, state),
          ],
        ),
      ),
    );
  }
}
