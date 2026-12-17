import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/news_event.dart';
import '../providers/app_state.dart';
import '../theme.dart';
import '../widgets/destination_image.dart';
import '../widgets/site_navigation_header.dart';
import 'admin_news_events_screen.dart';

/// Halaman daftar Berita atau Event kebudayaan Garut.
class NewsEventsScreen extends StatefulWidget {
  final String? type; // 'Berita', 'Event', or null for both

  const NewsEventsScreen({super.key, this.type});

  @override
  State<NewsEventsScreen> createState() => _NewsEventsScreenState();
}

class _NewsEventsScreenState extends State<NewsEventsScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  late String _selectedType;

  @override
  void initState() {
    super.initState();
    _selectedType = widget.type ?? 'Semua';
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _deleteNewsEvent(BuildContext context, NewsEvent item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus berita/event?'),
        content: Text('Data "${item.title}" akan dihapus dari Supabase.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    try {
      await context.read<AppState>().deleteNewsEvent(item.id);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Berita/event berhasil dihapus.')),
        );
      }
    } on Exception catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal menghapus berita/event: $error')),
      );
    }
  }

  String _formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final isContentAdmin = state.isContentAdmin;

    final String pageTitle;
    final String searchHint;
    final String emptyMessage;

    if (widget.type == 'Event') {
      pageTitle = 'Event Kebudayaan Garut';
      searchHint = 'Cari event...';
      emptyMessage = 'Belum ada event yang dipublikasikan';
    } else if (widget.type == 'Berita') {
      pageTitle = 'Berita Kebudayaan Garut';
      searchHint = 'Cari berita...';
      emptyMessage = 'Belum ada berita yang dipublikasikan';
    } else {
      pageTitle = 'Berita & Event Kebudayaan Garut';
      searchHint = 'Cari berita atau event...';
      emptyMessage = 'Belum ada berita atau event yang dipublikasikan';
    }

    final String navHeaderTitle = widget.type == 'Event'
        ? 'Event Budaya'
        : widget.type == 'Berita'
            ? 'Berita Budaya'
            : 'Berita & Event';

    var items = state.newsEvents.where((item) {
      if (!isContentAdmin && !item.isPublished) return false;
      if (widget.type != null &&
          item.type.toLowerCase() != widget.type!.toLowerCase()) {
        return false;
      }
      if (_selectedType != 'Semua' &&
          widget.type == null &&
          item.type.toLowerCase() != _selectedType.toLowerCase()) {
        return false;
      }
      return true;
    }).toList();

    if (_searchQuery.trim().isNotEmpty) {
      final q = _searchQuery.toLowerCase();
      items = items.where((item) {
        return item.title.toLowerCase().contains(q) ||
            item.description.toLowerCase().contains(q) ||
            item.location.toLowerCase().contains(q);
      }).toList();
    }

    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: const Color(0xFFF7F8FA),
      appBar: SiteNavigationHeader(
        title: navHeaderTitle,
      ),
      floatingActionButton: isContentAdmin
          ? FloatingActionButton.extended(
              onPressed: () async {
                final targetType = widget.type ??
                    (_selectedType == 'Semua' ? 'Berita' : _selectedType);
                await Navigator.of(context).push<bool>(
                  MaterialPageRoute(
                    builder: (_) => AdminNewsEventEditorScreen(
                      initialType: targetType,
                    ),
                  ),
                );
              },
              backgroundColor: AppColors.green,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.add),
              label: Text(
                widget.type == 'Event'
                    ? 'Tambah event'
                    : widget.type == 'Berita'
                        ? 'Tambah berita'
                        : 'Tambah berita/event',
              ),
            )
          : null,
      body: SingleChildScrollView(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1180),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 144, 20, 40),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    pageTitle,
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          color: AppColors.green,
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _searchController,
                    onChanged: (val) => setState(() => _searchQuery = val),
                    decoration: InputDecoration(
                      hintText: searchHint,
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
                  const SizedBox(height: 8),
                  if (items.isEmpty)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                          vertical: 60, horizontal: 20),
                      alignment: Alignment.center,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            widget.type == 'Event'
                                ? Icons.event_busy_outlined
                                : Icons.newspaper_outlined,
                            size: 56,
                            color: Colors.grey.shade400,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            emptyMessage,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 16,
                              color: AppColors.muted,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final crossAxisCount = constraints.maxWidth < 600
                            ? 1
                            : constraints.maxWidth < 960
                                ? 2
                                : 3;
                        return GridView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          padding: EdgeInsets.zero,
                          gridDelegate:
                              SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: crossAxisCount,
                            crossAxisSpacing: 12,
                            mainAxisSpacing: 12,
                            childAspectRatio: 1,
                          ),
                          itemCount: items.length,
                          itemBuilder: (context, index) {
                            final item = items[index];
                            return _NewsEventCard(
                              item: item,
                              isAdmin: isContentAdmin,
                              onEdit: () => Navigator.of(context).push<bool>(
                                MaterialPageRoute(
                                  builder: (_) => AdminNewsEventEditorScreen(
                                    newsEvent: item,
                                  ),
                                ),
                              ),
                              onDelete: () => _deleteNewsEvent(context, item),
                              onTap: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) =>
                                        NewsEventDetailScreen(newsEvent: item),
                                  ),
                                );
                              },
                            );
                          },
                        );
                      },
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NewsEventCard extends StatelessWidget {
  final NewsEvent item;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final bool isAdmin;

  const _NewsEventCard({
    required this.item,
    required this.onTap,
    required this.onEdit,
    required this.onDelete,
    required this.isAdmin,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 1,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: Color(0xFFE0E5EB)),
      ),
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AspectRatio(
              aspectRatio: 16 / 9,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (item.imageUrl.isNotEmpty)
                    DestinationImage(
                      url: item.imageUrl,
                      width: double.infinity,
                      height: double.infinity,
                      radius: 0,
                    )
                  else
                    Container(
                      color: const Color(0xFF183D67),
                      child: Center(
                        child: Icon(
                          item.type == 'Event'
                              ? Icons.event_outlined
                              : Icons.newspaper_outlined,
                          color: const Color(0xFFBFD8F2),
                          size: 40,
                        ),
                      ),
                    ),
                  if (isAdmin)
                    Positioned(
                      top: 8,
                      right: 8,
                      child: Material(
                        color: Colors.white,
                        shape: const CircleBorder(),
                        elevation: 2,
                        child: PopupMenuButton<String>(
                          tooltip: 'Aksi berita/event',
                          icon: const Icon(Icons.more_vert, size: 20),
                          onSelected: (action) {
                            if (action == 'edit') {
                              onEdit();
                            } else if (action == 'delete') {
                              onDelete();
                            }
                          },
                          itemBuilder: (_) => const [
                            PopupMenuItem(
                              value: 'edit',
                              child: Row(
                                children: [
                                  Icon(Icons.edit_outlined, size: 18),
                                  SizedBox(width: 8),
                                  Text('Edit'),
                                ],
                              ),
                            ),
                            PopupMenuItem(
                              value: 'delete',
                              child: Row(
                                children: [
                                  Icon(Icons.delete_outline,
                                      size: 18, color: Colors.red),
                                  SizedBox(width: 8),
                                  Text('Hapus',
                                      style: TextStyle(color: Colors.red)),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  Positioned(
                    top: 10,
                    left: 10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppColors.green,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        item.type.toUpperCase(),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (item.eventDate != null) ...[
                    Text(
                      '${item.eventDate!.day.toString().padLeft(2, '0')}/${item.eventDate!.month.toString().padLeft(2, '0')}/${item.eventDate!.year}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.muted,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 4),
                  ],
                  Text(
                    item.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF1A2A3A),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.visibility_outlined,
                          size: 14, color: AppColors.muted),
                      const SizedBox(width: 4),
                      Text(
                        '${item.viewCount}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.muted,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  if (item.location.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        const Icon(Icons.location_on_outlined,
                            size: 14, color: AppColors.muted),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            item.location,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.muted,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Halaman detail berita atau event.
class NewsEventDetailScreen extends StatefulWidget {
  final NewsEvent newsEvent;

  const NewsEventDetailScreen({super.key, required this.newsEvent});

  @override
  State<NewsEventDetailScreen> createState() => _NewsEventDetailScreenState();
}

class _NewsEventDetailScreenState extends State<NewsEventDetailScreen> {
  @override
  void initState() {
    super.initState();
    try {
      context.read<AppState>().recordNewsEventView(widget.newsEvent.id);
    } on ProviderNotFoundException {
      // Detail can be rendered by standalone widget tests without AppState.
    }
  }

  String _formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
  }

  @override
  Widget build(BuildContext context) {
    AppState? state;
    try {
      state = context.watch<AppState>();
    } on ProviderNotFoundException {
      state = null;
    }
    final item = (state?.newsEvents ?? const <NewsEvent>[])
            .cast<NewsEvent?>()
            .firstWhere((news) => news?.id == widget.newsEvent.id,
                orElse: () => null) ??
        widget.newsEvent;

    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: const Color(0xFFF7F8FA),
      appBar: SiteNavigationHeader(
        title: item.type == 'Event' ? 'Event Budaya' : 'Berita Budaya',
      ),
      body: SingleChildScrollView(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1000),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 144, 20, 48),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Banner Image
                  ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: AspectRatio(
                      aspectRatio: 2.45,
                      child: item.imageUrl.isNotEmpty
                          ? Image.network(
                              item.imageUrl,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => Container(
                                color: const Color(0xFF183D67),
                                child: Center(
                                  child: Icon(
                                    item.type == 'Event'
                                        ? Icons.event_outlined
                                        : Icons.newspaper_outlined,
                                    size: 54,
                                    color: const Color(0xFFBFD8F2),
                                  ),
                                ),
                              ),
                            )
                          : Container(
                              color: const Color(0xFF183D67),
                              child: Center(
                                child: Icon(
                                  item.type == 'Event'
                                      ? Icons.event_outlined
                                      : Icons.newspaper_outlined,
                                  size: 54,
                                  color: const Color(0xFFBFD8F2),
                                ),
                              ),
                            ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Tag type
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: AppColors.green,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(
                      item.type.toUpperCase(),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Title
                  Text(
                    item.title,
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                          color: const Color(0xFF1A2A3A),
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                  const SizedBox(height: 16),

                  // Metadata info bar
                  Wrap(
                    spacing: 20,
                    runSpacing: 10,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.visibility_outlined,
                              size: 16, color: AppColors.muted),
                          const SizedBox(width: 6),
                          Text(
                            '${item.viewCount}',
                            style: const TextStyle(
                              fontSize: 13,
                              color: AppColors.muted,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                      if (item.createdAt != null)
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.access_time,
                                size: 16, color: AppColors.muted),
                            const SizedBox(width: 6),
                            Text(
                              'Dipublikasikan ${_formatDate(item.createdAt!)}',
                              style: const TextStyle(
                                fontSize: 13,
                                color: AppColors.muted,
                              ),
                            ),
                          ],
                        ),
                      if (item.eventDate != null)
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.event,
                                size: 16, color: AppColors.green),
                            const SizedBox(width: 6),
                            Text(
                              _formatDate(item.eventDate!),
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF1A2A3A),
                              ),
                            ),
                          ],
                        ),
                      if (item.location.isNotEmpty)
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.location_on_outlined,
                                size: 16, color: AppColors.muted),
                            const SizedBox(width: 6),
                            Text(
                              item.location,
                              style: const TextStyle(
                                fontSize: 13,
                                color: AppColors.muted,
                              ),
                            ),
                          ],
                        ),
                      if (item.ticketPrice.isNotEmpty)
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.confirmation_number_outlined,
                                size: 16, color: AppColors.green),
                            const SizedBox(width: 6),
                            Text(
                              'Harga tiket: ${item.ticketPrice}',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF1A2A3A),
                              ),
                            ),
                          ],
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const Divider(color: Color(0xFFE5E7EB)),
                  const SizedBox(height: 16),

                  // Description / Content
                  Text(
                    item.description,
                    style: const TextStyle(
                      fontSize: 15.5,
                      height: 1.7,
                      color: Color(0xFF374151),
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
}
