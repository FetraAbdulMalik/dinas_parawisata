import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/digital_book.dart';
import '../providers/app_state.dart';
import '../theme.dart';
import '../widgets/digital_book_cover.dart';
import '../widgets/site_navigation_header.dart';
import 'admin_digital_books_screen.dart';

class NalarCategoryScreen extends StatelessWidget {
  final String category;

  const NalarCategoryScreen({super.key, required this.category});

  @override
  Widget build(BuildContext context) {
    if (category == 'Overview' || digitalBookCategories.contains(category)) {
      return _DigitalBooksScreen(category: category);
    }

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: SiteNavigationHeader(title: category),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(_categoryIcon(category), size: 56, color: AppColors.green),
                const SizedBox(height: 16),
                Text(
                  category,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        color: AppColors.green,
                        fontWeight: FontWeight.w800,
                      ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Konten $category akan ditampilkan di sini.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: AppColors.muted,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  IconData _categoryIcon(String value) => switch (value) {
        'Produk Hukum' => Icons.gavel_outlined,
        'Buku Digital' => Icons.menu_book_outlined,
        _ => Icons.auto_stories_outlined,
      };
}

class _DigitalBooksScreen extends StatefulWidget {
  final String category;

  const _DigitalBooksScreen({required this.category});

  @override
  State<_DigitalBooksScreen> createState() => _DigitalBooksScreenState();
}

class _DigitalBooksScreenState extends State<_DigitalBooksScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  late String _activeTab;

  @override
  void initState() {
    super.initState();
    _activeTab = widget.category;
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _switchTab(String tab) {
    if (_activeTab == tab) return;
    setState(() {
      _activeTab = tab;
      _searchQuery = '';
      _searchController.clear();
    });
  }

  Widget _pillButton({
    required String label,
    required IconData icon,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.only(right: 10, bottom: 8),
      child: InkWell(
        borderRadius: BorderRadius.circular(30),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
          decoration: BoxDecoration(
            color:
                isSelected ? const Color(0xFF12345A) : const Color(0xFFEDF2F8),
            borderRadius: BorderRadius.circular(30),
            border: Border.all(
              color: isSelected
                  ? const Color(0xFF12345A)
                  : const Color(0xFFCBD8E8),
              width: 1.2,
            ),
            boxShadow: isSelected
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
                color: isSelected ? Colors.white : const Color(0xFF1E3A5F),
              ),
              const SizedBox(width: 8),
              Text(
                label,
                style: TextStyle(
                  color: isSelected ? Colors.white : const Color(0xFF10263E),
                  fontSize: 13,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildOverviewContent() {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'NALAR',
            style: TextStyle(
              fontFamily: 'serif',
              fontSize: 32,
              fontWeight: FontWeight.w800,
              letterSpacing: 2,
              color: Color(0xFF12345A),
            ),
          ),
          const SizedBox(height: 20),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
            decoration: BoxDecoration(
              color: const Color(0xFFD3E2F4),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: const Color(0xFFB5D0ED),
                width: 1,
              ),
            ),
            child: const Text(
              'Pentingnya Nalar dalam Kehidupan Sehari-hari',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: Color(0xFF0F2C4C),
              ),
            ),
          ),
          const SizedBox(height: 18),
          const Text(
            'Nalar adalah kemampuan berpikir logis dan rasional yang memungkinkan seseorang memahami suatu konsep, menganalisis informasi, serta menarik kesimpulan yang tepat. Dalam kehidupan sehari-hari, nalar berperan dalam pengambilan keputusan, pemecahan masalah, dan membentuk pemahaman yang lebih mendalam terhadap berbagai situasi. Dengan menggunakan nalar yang baik, seseorang dapat menilai suatu informasi secara objektif, membedakan antara fakta dan opini, serta menghindari kesalahan berpikir yang dapat menyesatkan.',
            style: TextStyle(
              fontSize: 14.5,
              height: 1.65,
              color: Color(0xFF374151),
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Kemampuan bernalar tidak hanya penting dalam dunia akademik, tetapi juga dalam berbagai aspek kehidupan, seperti interaksi sosial, dunia kerja, dan bahkan dalam menentukan pilihan pribadi. Nalar yang tajam membantu seseorang menjadi lebih kritis dalam menghadapi informasi, terutama di era digital saat ini di mana banyak berita dan opini tersebar luas. Dengan berpikir rasional, seseorang dapat menghindari hoaks, misinformasi, dan manipulasi yang dapat berdampak negatif pada cara pandang dan tindakan.',
            style: TextStyle(
              fontSize: 14.5,
              height: 1.65,
              color: Color(0xFF374151),
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Pengembangan nalar dapat dilakukan melalui pendidikan, membaca, diskusi, dan refleksi terhadap berbagai sudut pandang. Berlatih untuk bertanya, menganalisis, dan mengevaluasi informasi secara mendalam dapat meningkatkan kemampuan bernalar seseorang. Oleh karena itu, penting bagi setiap individu untuk terus mengasah dan menggunakan nalarnya agar dapat berpikir lebih kritis, objektif, dan bijaksana dalam menghadapi berbagai tantangan kehidupan.',
            style: TextStyle(
              fontSize: 14.5,
              height: 1.65,
              color: Color(0xFF374151),
            ),
          ),
          const SizedBox(height: 36),
          // Section quick links to categories
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: const Color(0xFFEDF4FC),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFC7DCF2)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Jelajahi Nalar Garut',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF12345A),
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    ActionChip(
                      avatar: const Icon(Icons.gavel_outlined,
                          size: 16, color: Color(0xFF12345A)),
                      label: const Text('Produk Hukum',
                          style: TextStyle(
                              color: Color(0xFF12345A),
                              fontWeight: FontWeight.w600)),
                      backgroundColor: Colors.white,
                      side: const BorderSide(color: Color(0xFFCBD8E8)),
                      onPressed: () => _switchTab('Produk Hukum'),
                    ),
                    ActionChip(
                      avatar: const Icon(Icons.menu_book_outlined,
                          size: 16, color: Color(0xFF12345A)),
                      label: const Text('Buku Digital',
                          style: TextStyle(
                              color: Color(0xFF12345A),
                              fontWeight: FontWeight.w600)),
                      backgroundColor: Colors.white,
                      side: const BorderSide(color: Color(0xFFCBD8E8)),
                      onPressed: () => _switchTab('Buku Digital'),
                    ),
                    ActionChip(
                      avatar: const Icon(Icons.auto_stories_outlined,
                          size: 16, color: Color(0xFF12345A)),
                      label: const Text('Kajian',
                          style: TextStyle(
                              color: Color(0xFF12345A),
                              fontWeight: FontWeight.w600)),
                      backgroundColor: Colors.white,
                      side: const BorderSide(color: Color(0xFFCBD8E8)),
                      onPressed: () => _switchTab('Kajian'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final allCategoryBooks = state.digitalBooks
        .where((book) => book.category == _activeTab)
        .toList(growable: false);

    final filteredBooks = _searchQuery.trim().isEmpty
        ? allCategoryBooks
        : allCategoryBooks
            .where((book) =>
                book.title.toLowerCase().contains(_searchQuery.toLowerCase()) ||
                book.description
                    .toLowerCase()
                    .contains(_searchQuery.toLowerCase()) ||
                book.fileName
                    .toLowerCase()
                    .contains(_searchQuery.toLowerCase()))
            .toList(growable: false);

    return Scaffold(
      backgroundColor: const Color(0xFFF7F8FA),
      appBar: SiteNavigationHeader(
        title: _activeTab == 'Overview' ? 'Nalar' : _activeTab,
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1180),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Top Pills Navigation (Overview, Produk Hukum, Buku Digital, Kajian)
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
                      _pillButton(
                        label: 'Overview',
                        icon: Icons.dashboard_outlined,
                        isSelected: _activeTab == 'Overview',
                        onTap: () => _switchTab('Overview'),
                      ),
                      _pillButton(
                        label: 'Produk Hukum',
                        icon: Icons.gavel_outlined,
                        isSelected: _activeTab == 'Produk Hukum',
                        onTap: () => _switchTab('Produk Hukum'),
                      ),
                      _pillButton(
                        label: 'Buku Digital',
                        icon: Icons.menu_book_outlined,
                        isSelected: _activeTab == 'Buku Digital',
                        onTap: () => _switchTab('Buku Digital'),
                      ),
                      _pillButton(
                        label: 'Kajian & Literasi',
                        icon: Icons.auto_stories_outlined,
                        isSelected: _activeTab == 'Kajian',
                        onTap: () => _switchTab('Kajian'),
                      ),
                    ],
                  ),
                ),
              ),

              // Content based on tab
              Expanded(
                child: _activeTab == 'Overview'
                    ? _buildOverviewContent()
                    : Column(
                        children: [
                          // Header & Search Filter Bar (DKI Jakarta Style)
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 20, vertical: 16),
                            decoration: const BoxDecoration(
                              color: Colors.white,
                              border: Border(
                                bottom: BorderSide(color: Color(0xFFE5E7EB)),
                              ),
                            ),
                            child: LayoutBuilder(
                              builder: (context, constraints) {
                                final isNarrow = constraints.maxWidth < 640;
                                return Flex(
                                  direction: isNarrow
                                      ? Axis.vertical
                                      : Axis.horizontal,
                                  crossAxisAlignment: isNarrow
                                      ? CrossAxisAlignment.start
                                      : CrossAxisAlignment.center,
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Daftar $_activeTab',
                                          style: Theme.of(context)
                                              .textTheme
                                              .titleMedium
                                              ?.copyWith(
                                                fontWeight: FontWeight.w800,
                                                color: const Color(0xFF1F2937),
                                                letterSpacing: -0.2,
                                              ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          'Menampilkan ${filteredBooks.length} dari ${allCategoryBooks.length} dokumen',
                                          style: const TextStyle(
                                            fontSize: 13,
                                            color: Color(0xFF6B7280),
                                          ),
                                        ),
                                      ],
                                    ),
                                    SizedBox(height: isNarrow ? 14 : 0),
                                    SizedBox(
                                      width: isNarrow ? double.infinity : 320,
                                      height: 42,
                                      child: TextField(
                                        controller: _searchController,
                                        onChanged: (val) =>
                                            setState(() => _searchQuery = val),
                                        decoration: InputDecoration(
                                          hintText:
                                              'Cari ${widget.category.toLowerCase()}...',
                                          hintStyle: const TextStyle(
                                            fontSize: 13,
                                            color: Color(0xFF9CA3AF),
                                          ),
                                          prefixIcon: const Icon(Icons.search,
                                              size: 20,
                                              color: Color(0xFF6B7280)),
                                          suffixIcon: _searchQuery.isNotEmpty
                                              ? IconButton(
                                                  icon: const Icon(Icons.clear,
                                                      size: 18),
                                                  onPressed: () {
                                                    _searchController.clear();
                                                    setState(() =>
                                                        _searchQuery = '');
                                                  },
                                                )
                                              : null,
                                          filled: true,
                                          fillColor: const Color(0xFFF3F4F6),
                                          contentPadding:
                                              const EdgeInsets.symmetric(
                                                  horizontal: 16),
                                          border: OutlineInputBorder(
                                            borderRadius:
                                                BorderRadius.circular(30),
                                            borderSide: BorderSide.none,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                );
                              },
                            ),
                          ),

                          // Content Grid / Empty state
                          Expanded(
                            child: allCategoryBooks.isEmpty
                                ? const _BooksEmptyState()
                                : filteredBooks.isEmpty
                                    ? Center(
                                        child: Padding(
                                          padding: const EdgeInsets.all(24),
                                          child: Column(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              const Icon(Icons.search_off,
                                                  size: 48,
                                                  color: Color(0xFF9CA3AF)),
                                              const SizedBox(height: 12),
                                              Text(
                                                'Tidak ditemukan hasil untuk "$_searchQuery"',
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.w600,
                                                  color: Color(0xFF4B5563),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      )
                                    : LayoutBuilder(
                                        builder: (context, constraints) {
                                          // Responsive columns like Jakarta's flex wrap
                                          int crossAxisCount = 1;
                                          double childAspectRatio = 0.68;
                                          if (constraints.maxWidth >= 960) {
                                            crossAxisCount = 4;
                                            childAspectRatio = 0.60;
                                          } else if (constraints.maxWidth >=
                                              720) {
                                            crossAxisCount = 3;
                                            childAspectRatio = 0.62;
                                          } else if (constraints.maxWidth >=
                                              480) {
                                            crossAxisCount = 2;
                                            childAspectRatio = 0.64;
                                          } else {
                                            crossAxisCount = 1;
                                            childAspectRatio = 0.85;
                                          }

                                          return GridView.builder(
                                            padding: const EdgeInsets.all(20),
                                            gridDelegate:
                                                SliverGridDelegateWithFixedCrossAxisCount(
                                              crossAxisCount: crossAxisCount,
                                              crossAxisSpacing: 18,
                                              mainAxisSpacing: 18,
                                              childAspectRatio:
                                                  childAspectRatio,
                                            ),
                                            itemCount: filteredBooks.length,
                                            itemBuilder: (context, index) =>
                                                _JakartaDigitalBookCard(
                                              book: filteredBooks[index],
                                              onOpen: () => _openBook(context,
                                                  filteredBooks[index]),
                                              onShowSummary: () =>
                                                  _showBookDetailModal(context,
                                                      filteredBooks[index]),
                                              isAdmin: state.isContentAdmin,
                                              onEdit: () => _editBook(context,
                                                  book: filteredBooks[index]),
                                              onDelete: () => _deleteBook(
                                                  context,
                                                  filteredBooks[index]),
                                            ),
                                          );
                                        },
                                      ),
                          ),
                        ],
                      ),
              ),
            ],
          ),
        ),
      ),
      floatingActionButton: state.isContentAdmin
          ? FloatingActionButton.extended(
              onPressed: () => _editBook(context),
              backgroundColor: const Color(0xFF12345A),
              foregroundColor: Colors.white,
              icon: const Icon(Icons.upload_file_outlined),
              label: const Text('Tambah buku PDF'),
            )
          : null,
    );
  }

  void _showBookDetailModal(BuildContext context, DigitalBook book) {
    showDialog<void>(
      context: context,
      builder: (dialogCtx) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        clipBehavior: Clip.antiAlias,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                color: const Color(0xFF12345A),
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                child: Row(
                  children: [
                    const Icon(Icons.description_outlined,
                        color: Colors.white, size: 22),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Text(
                        'Ringkasan Dokumen',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, color: Colors.white70),
                      onPressed: () => Navigator.pop(dialogCtx),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: DigitalBookCover(
                          url: book.coverUrl,
                          width: 140,
                          height: 190,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      book.title,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF111827),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEFF1E8),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        book.category,
                        style: const TextStyle(
                          color: Color(0xFF5F8D1A),
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      book.description.isNotEmpty
                          ? book.description
                          : 'Tidak ada deskripsi tambahan untuk dokumen ini.',
                      style: const TextStyle(
                        fontSize: 14,
                        color: Color(0xFF4B5563),
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        const Icon(Icons.insert_drive_file_outlined,
                            size: 16, color: Color(0xFF6B7280)),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            book.fileName,
                            style: const TextStyle(
                              fontSize: 12,
                              color: Color(0xFF6B7280),
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                child: SizedBox(
                  width: double.infinity,
                  height: 44,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF5F8D1A),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    onPressed: () {
                      Navigator.pop(dialogCtx);
                      _openBook(context, book);
                    },
                    icon: const Icon(Icons.download_rounded, size: 18),
                    label: const Text('Unduh / Baca PDF',
                        style: TextStyle(fontWeight: FontWeight.w600)),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openBook(BuildContext context, DigitalBook book) async {
    final uri = Uri.tryParse(book.pdfUrl);
    if (uri == null || !uri.hasScheme) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tautan PDF buku tidak valid.')),
      );
      return;
    }
    try {
      final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!opened && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('PDF tidak dapat dibuka di perangkat ini.')),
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

  Future<void> _editBook(BuildContext context, {DigitalBook? book}) async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => AdminDigitalBookEditorScreen(
        book: book,
        inDialog: true,
        initialCategory: widget.category,
      ),
    );
    if (saved == true && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Buku digital berhasil disimpan.')),
      );
    }
  }

  Future<void> _deleteBook(BuildContext context, DigitalBook book) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus buku digital?'),
        content: Text('PDF dan sampul "${book.title}" akan dihapus.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('BATAL'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('HAPUS'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    try {
      await context.read<AppState>().deleteDigitalBook(book.id);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Buku digital berhasil dihapus.')),
        );
      }
    } on Exception catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal menghapus buku digital: $error')),
        );
      }
    }
  }
}

class _BooksEmptyState extends StatelessWidget {
  const _BooksEmptyState();

  @override
  Widget build(BuildContext context) => const Padding(
        padding: EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.menu_book_outlined, size: 52, color: AppColors.green),
            SizedBox(height: 14),
            Text(
              'Belum ada dokumen',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 18),
            ),
            SizedBox(height: 6),
            Text(
              'Dokumen PDF kategori ini akan ditampilkan di sini.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.muted),
            ),
          ],
        ),
      );
}

/// Card bergaya Dinas Kebudayaan DKI Jakarta (page/577 Nalar)
/// - Background cover besar di bagian atas
/// - Judul tebal & deskripsi singkat
/// - Tombol Ringkasan (Border Hijau) + Tombol Unduh (Hijau Solid)
/// - Menu titik tiga (opsi admin edit/hapus)
class _JakartaDigitalBookCard extends StatelessWidget {
  final DigitalBook book;
  final VoidCallback onOpen;
  final VoidCallback onShowSummary;
  final bool isAdmin;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _JakartaDigitalBookCard({
    required this.book,
    required this.onOpen,
    required this.onShowSummary,
    required this.isAdmin,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
        border: Border.all(color: const Color(0xFFE5E7EB), width: 1),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Cover Area (seperti nuxt page/577: w-full h-[240-280px] rounded-xl bg-contain bg-center)
          Expanded(
            child: Stack(
              fit: StackFit.expand,
              children: [
                Container(
                  color: const Color(0xFFF3F4F6),
                  child: book.coverUrl.isNotEmpty
                      ? Image.network(
                          book.coverUrl,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => _defaultCover(),
                        )
                      : _defaultCover(),
                ),
                // Gradient subtle overlay at bottom of cover
                Positioned(
                  bottom: 0,
                  left: 0,
                  right: 0,
                  height: 40,
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.bottomCenter,
                        end: Alignment.topCenter,
                        colors: [
                          Colors.black.withValues(alpha: 0.25),
                          Colors.transparent,
                        ],
                      ),
                    ),
                  ),
                ),
                // Admin Actions Pop-up Menu
                if (isAdmin)
                  Positioned(
                    top: 8,
                    right: 8,
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.9),
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.1),
                            blurRadius: 4,
                          ),
                        ],
                      ),
                      child: PopupMenuButton<String>(
                        icon: const Icon(Icons.more_vert,
                            size: 18, color: Color(0xFF374151)),
                        padding: EdgeInsets.zero,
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
                                Icon(Icons.edit_outlined,
                                    size: 18, color: Color(0xFF4B5563)),
                                SizedBox(width: 8),
                                Text('Edit', style: TextStyle(fontSize: 13)),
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
                                    style: TextStyle(
                                        fontSize: 13, color: Colors.red)),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),

          // Details & Buttons Area
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                // Title
                Text(
                  book.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF111827),
                    height: 1.25,
                  ),
                ),
                const SizedBox(height: 4),
                // File name / Category badge
                Text(
                  book.fileName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11,
                    color: Color(0xFF9CA3AF),
                  ),
                ),
                const SizedBox(height: 10),

                // Dua tombol bergaya Dinas Kebudayaan DKI Jakarta: Ringkasan & Unduh
                Row(
                  children: [
                    // Tombol Ringkasan (border #12345A, bg white)
                    Expanded(
                      child: SizedBox(
                        height: 34,
                        child: OutlinedButton(
                          onPressed: onShowSummary,
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(
                                color: Color(0xFF12345A), width: 1.2),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                            padding: EdgeInsets.zero,
                            backgroundColor: Colors.white,
                          ),
                          child: const Text(
                            'Ringkasan',
                            style: TextStyle(
                              color: Color(0xFF1F2937),
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    // Tombol Unduh (bg #12345A solid, text white)
                    Expanded(
                      child: SizedBox(
                        height: 34,
                        child: ElevatedButton(
                          onPressed: onOpen,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF12345A),
                            foregroundColor: Colors.white,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                            padding: EdgeInsets.zero,
                          ),
                          child: const Text(
                            'Unduh',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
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
    );
  }

  Widget _defaultCover() => Container(
        color: const Color(0xFFE5E7EB),
        child: const Center(
          child:
              Icon(Icons.menu_book_rounded, size: 48, color: Color(0xFF9CA3AF)),
        ),
      );
}
