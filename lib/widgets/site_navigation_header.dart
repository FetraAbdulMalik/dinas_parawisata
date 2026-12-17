import 'package:flutter/material.dart';
import 'package:pointer_interceptor/pointer_interceptor.dart';

import '../theme.dart';

class SiteNavigationActions {
  static void Function(int tab)? onSelectRootTab;
}

class SiteNavigationHeader extends StatelessWidget
    implements PreferredSizeWidget {
  final String? title;
  final String? activeItem;
  final bool showBack;
  final VoidCallback? onSearchToggle;
  final ValueChanged<String>? onSearchChanged;
  final ValueChanged<bool>? onNavigationMenuChanged;
  final TextEditingController? searchController;
  final bool searchActive;

  const SiteNavigationHeader({
    super.key,
    this.title,
    this.activeItem,
    this.showBack = true,
    this.onSearchToggle,
    this.onSearchChanged,
    this.onNavigationMenuChanged,
    this.searchController,
    this.searchActive = false,
  });

  static const _barColor = Colors.transparent;
  static const _desktopBreakpoint = 1024.0;

  String? get _resolvedActiveItem {
    if (activeItem != null) return activeItem;
    return switch (title) {
      'Berita Budaya' => 'Berita',
      'Event Budaya' => 'Event',
      'Tanya Jawab (FAQ)' => 'Tentang',
      _ => null,
    };
  }

  @override
  Size get preferredSize => Size.fromHeight(78 + (title == null ? 0 : 58));

  void _selectTab(BuildContext context, int tab) {
    Navigator.of(context).popUntil((route) => route.isFirst);
    SiteNavigationActions.onSelectRootTab?.call(tab);
  }

  void _openRoute(BuildContext context, String route) {
    final navigator = Navigator.of(context);
    navigator.popUntil((pageRoute) => pageRoute.isFirst);
    navigator.pushNamed(route);
  }

  List<Widget> _desktopItems(BuildContext context) => [
        _navButton(context, 'Beranda', () => _selectTab(context, 0)),
        _navButton(context, 'Peta Budaya', () => _selectTab(context, 1)),
        _navButton(context, 'Berita', () => _openRoute(context, '/berita')),
        _navButton(context, 'Event', () => _openRoute(context, '/event')),
        Container(
          width: 1,
          height: 24,
          margin: const EdgeInsets.symmetric(horizontal: 4),
          color: const Color(0xFFD8DDE3),
        ),
        _navButton(context, 'Tentang', () => _openRoute(context, '/tentang')),
        _navButton(context, 'Profil', () => _selectTab(context, 2)),
        if (onSearchToggle != null && !searchActive)
          _desktopSearchButton(context),
      ];

  Widget _navButton(
    BuildContext context,
    String label,
    VoidCallback onPressed,
  ) =>
      TextButton(
        onPressed: onPressed,
        style: TextButton.styleFrom(
          foregroundColor:
              _resolvedActiveItem == label ? AppColors.green : AppColors.text,
          padding: EdgeInsets.symmetric(
            horizontal: label == 'Profil' ? 6 : 10,
          ),
          minimumSize: const Size(0, 44),
          textStyle: const TextStyle(fontWeight: FontWeight.w500),
        ),
        child: Text(label, maxLines: 1, softWrap: false),
      );

  Widget _desktopSearchButton(BuildContext context) => Container(
        margin: const EdgeInsets.only(left: 2),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: const Color(0xFFD8DDE3)),
          shape: BoxShape.circle,
        ),
        child: IconButton(
          tooltip: searchActive ? 'Tutup pencarian' : 'Cari',
          onPressed: onSearchToggle,
          icon: Icon(searchActive ? Icons.close : Icons.search, size: 21),
          color: AppColors.text,
          visualDensity: VisualDensity.compact,
        ),
      );

  Widget _logo() => Row(
        mainAxisSize: MainAxisSize.max,
        children: [
          Image.asset(
            'assets/images/logo_guriang_garut_header.png',
            width: 34,
            height: 44,
            fit: BoxFit.contain,
            semanticLabel: 'Logo SILOKA GARUT',
          ),
          const SizedBox(width: 8),
          const Expanded(
            child: Text(
              'SILOKA GARUT',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: 'serif',
                fontSize: 15,
                letterSpacing: 0.7,
                fontWeight: FontWeight.w700,
                color: AppColors.text,
              ),
            ),
          ),
        ],
      );

  Widget _mobileMenu(BuildContext context) {
    return PopupMenuButton<String>(
      tooltip: 'Buka navigasi',
      onOpened: () => onNavigationMenuChanged?.call(true),
      onCanceled: () => onNavigationMenuChanged?.call(false),
      style: IconButton.styleFrom(
        backgroundColor: AppColors.green,
        foregroundColor: Colors.white,
        shape: const CircleBorder(),
      ),
      icon: const Icon(Icons.menu, color: Colors.white),
      onSelected: (value) {
        onNavigationMenuChanged?.call(false);
        switch (value) {
          case 'Beranda':
            _selectTab(context, 0);
            break;
          case 'Profil':
            _selectTab(context, 2);
            break;
          case 'Peta Budaya':
            _selectTab(context, 1);
            break;
          case 'Berita':
            _openRoute(context, '/berita');
            break;
          case 'Event':
            _openRoute(context, '/event');
            break;
          case 'Tentang':
            _openRoute(context, '/tentang');
            break;
          case 'Masuk':
            _openRoute(context, '/masuk');
            break;
          case 'Cari':
            onSearchToggle?.call();
            break;
        }
      },
      itemBuilder: (_) => [
        PopupMenuItem(value: 'Beranda', child: Text('Beranda')),
        PopupMenuItem(
          value: 'Peta Budaya',
          child: Text('Peta Budaya'),
        ),
        PopupMenuItem(value: 'Berita', child: Text('Berita')),
        PopupMenuItem(value: 'Event', child: Text('Event')),
        PopupMenuItem(value: 'Tentang', child: Text('Tentang')),
        PopupMenuItem(value: 'Profil', child: Text('Profil')),
        PopupMenuItem(value: 'Masuk', child: Text('Masuk')),
        if (onSearchToggle != null)
          PopupMenuItem(value: 'Cari', child: Text('Cari')),
      ],
    );
  }

  Widget _desktopBar(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final compact = width < 1280;
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: compact ? 16 : 48),
      child: Row(
        children: [
          SizedBox(width: compact ? 178 : 205, child: _logo()),
          const SizedBox(width: 12),
          Expanded(
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 4,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(36),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.08),
                      blurRadius: 10,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: searchActive && searchController != null
                    ? Row(
                        children: [
                          Expanded(
                            child: TextField(
                              key: const ValueKey('global-site-search'),
                              controller: searchController,
                              autofocus: true,
                              onChanged: onSearchChanged,
                              decoration: InputDecoration(
                                hintText: 'Cari di seluruh situs',
                                border: InputBorder.none,
                                contentPadding:
                                    EdgeInsets.symmetric(horizontal: 16),
                              ),
                            ),
                          ),
                          if (onSearchToggle != null)
                            _desktopSearchButton(context),
                        ],
                      )
                    : SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: _desktopItems(context),
                        ),
                      ),
              ),
            ),
          ),
          const SizedBox(width: 16),
        ],
      ),
    );
  }

  Widget _mobileBar(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          Expanded(
            child: searchActive && searchController != null
                ? TextField(
                    key: const ValueKey('global-site-search'),
                    controller: searchController,
                    autofocus: true,
                    onChanged: onSearchChanged,
                    style: const TextStyle(color: AppColors.text),
                    decoration: InputDecoration(
                      hintText: 'Cari di seluruh situs',
                      border: InputBorder.none,
                    ),
                  )
                : _logo(),
          ),
          if (onSearchToggle != null)
            IconButton(
              tooltip: searchActive ? 'Tutup pencarian' : 'Cari',
              onPressed: onSearchToggle,
              icon: Icon(searchActive ? Icons.close : Icons.search),
              style: IconButton.styleFrom(
                backgroundColor: AppColors.green,
                foregroundColor: Colors.white,
                shape: const CircleBorder(),
              ),
            ),
          _mobileMenu(context),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDesktop = MediaQuery.sizeOf(context).width >= _desktopBreakpoint;
    return AppBar(
      automaticallyImplyLeading: false,
      toolbarHeight: 78,
      titleSpacing: 0,
      elevation: 0,
      backgroundColor: _barColor,
      foregroundColor: AppColors.text,
      surfaceTintColor: Colors.transparent,
      forceMaterialTransparency: true,
      flexibleSpace: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xE612345A),
              Color(0x9912345A),
              Color(0x0012345A),
            ],
            stops: [0, 0.45, 1],
          ),
        ),
      ),
      title: SizedBox(
        height: 78,
        child: PointerInterceptor(
          child: isDesktop ? _desktopBar(context) : _mobileBar(context),
        ),
      ),
      bottom: title == null
          ? null
          : PreferredSize(
              preferredSize: const Size.fromHeight(58),
              child: PointerInterceptor(
                child: Container(
                  height: 58,
                  padding: EdgeInsets.symmetric(
                    horizontal: isDesktop ? 48 : 16,
                  ),
                  alignment: Alignment.centerLeft,
                  child: Row(
                    children: [
                      if (showBack && Navigator.of(context).canPop())
                        IconButton(
                          tooltip: 'Kembali',
                          onPressed: () => Navigator.of(context).maybePop(),
                          icon: const Icon(Icons.arrow_back),
                        ),
                      Expanded(
                        child: Text(
                          title!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.text,
                            fontSize: 17,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
    );
  }
}
