import 'package:flutter/material.dart';

import '../widgets/copyright_footer.dart';
import '../widgets/site_navigation_header.dart';

class FaqScreen extends StatefulWidget {
  const FaqScreen({super.key});

  @override
  State<FaqScreen> createState() => _FaqScreenState();
}

class _FaqScreenState extends State<FaqScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String _selectedCategory = 'Semua';

  static const _faqData = <_FaqItem>[
    _FaqItem(
      category: 'Nalar & Dokumen',
      question: 'Apa itu menu "Nalar" dan apa saja isinya?',
      answer:
          'Nalar merujuk pada literasi dan pemikiran kebudayaan yang logis serta terarah. Di SILOKA GARUT, bagian Nalar mencakup tiga ruang publikasi utama: Produk Hukum (regulasi dan perbup cagar budaya/kebudayaan), Buku Digital (publikasi buku dan terbitan daerah berformat PDF), dan Kajian (naskah riset, penelitian, serta manuskrip lokal).',
    ),
    _FaqItem(
      category: 'Nalar & Dokumen',
      question:
          'Bagaimana cara membaca atau mengunduh buku digital dan produk hukum?',
      answer:
          'Buka menu Nalar di halaman Kebudayaan, lalu pilih kategori yang diinginkan (Produk Hukum, Buku Digital, atau Kajian). Anda dapat melihat sampul serta ringkasan dokumen dengan menekan tombol "Ringkasan", atau langsung membuka dan mengunduh berkas PDF dengan menekan tombol "Unduh".',
    ),
    _FaqItem(
      category: 'Kebudayaan & Cagar Budaya',
      question:
          'Apa perbedaan antara Cagar Budaya dan Warisan Budaya Takbenda (WBTB)?',
      answer:
          'Cagar Budaya mencakup warisan budaya kebendaan (fisik) seperti benda, bangunan, struktur, situs, dan kawasan di Garut yang memiliki nilai sejarah dan ilmu pengetahuan (misal: Candi Cangkuang, Gedung Karesidenan). Sedangkan WBTB mencakup warisan takbenda seperti tradisi lisan, seni pertunjukan (Surak Ibra, Wayang Golek), adat istiadat, kemahiran kerajinan (Batik Tulis Garutan, Kulit Sukaregang), dan kuliner tradisional (Dodol Garut).',
    ),
    _FaqItem(
      category: 'Fitur Aplikasi',
      question:
          'Bagaimana cara mendengarkan narasi audio cerita dan sejarah objek budaya?',
      answer:
          'Pada halaman detail cagar budaya, kesenian, atau ikon budaya tertentu, terdapat pemutar audio (audio player) terintegrasi. Anda dapat menekan tombol putar untuk mendengarkan narasi cerita sejarah secara langsung sambil membaca uraian lengkapnya.',
    ),
    _FaqItem(
      category: 'Fitur Aplikasi',
      question:
          'Bagaimana cara mencari dan memfilter data kebudayaan di SILOKA GARUT?',
      answer:
          'Anda dapat menggunakan kolom pencarian di bagian atas layar untuk mencari nama objek, tradisi, maupun lokasi. Tersedia pula filter kategori (Cagar Budaya, WBTB, Seni, Manuskrip, dll.) serta tab Peta Interaktif untuk melihat sebaran titik budaya di wilayah Kabupaten Garut.',
    ),
    _FaqItem(
      category: 'Pengelolaan',
      question:
          'Siapa yang mengelola data kebudayaan dan bagaimana jika ada data yang perlu diverifikasi?',
      answer:
          'Data kebudayaan di SILOKA GARUT dikurasi oleh Tim Dinas Pariwisata dan Kebudayaan Kabupaten Garut bersama para pamong budaya dan peneliti lokal. Masukan atau informasi tambahan dapat disampaikan melalui kontak resmi Disparbud Garut.',
    ),
    _FaqItem(
      category: 'Pengelolaan',
      question:
          'Lembaga apa saja yang terlibat dalam pengembangan SILOKA GARUT?',
      answer:
          'SILOKA GARUT dikembangkan oleh Fetra Abdul Malik Barkah sebagai mahasiswa Institut Teknologi Garut, dengan dosen pembimbing Dr. Dra. R. Dini Destiani Siti F., M.T., serta berkolaborasi dengan Dinas Pariwisata Kabupaten Garut dalam penyajian serta pengelolaan informasi pariwisata dan kebudayaan Garut.',
    ),
  ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final categories = [
      'Semua',
      'Nalar & Dokumen',
      'Kebudayaan & Cagar Budaya',
      'Fitur Aplikasi',
      'Pengelolaan'
    ];

    final filteredFaqs = _faqData.where((item) {
      final matchesCategory =
          _selectedCategory == 'Semua' || item.category == _selectedCategory;
      final matchesQuery = _searchQuery.isEmpty ||
          [
            item.question,
            item.answer,
            item.category,
          ].any(
            (text) => text.toLowerCase().contains(_searchQuery.toLowerCase()),
          );
      return matchesCategory && matchesQuery;
    }).toList();

    return Scaffold(
      backgroundColor: const Color(0xFFF7F8FA),
      appBar: const SiteNavigationHeader(title: 'Tanya Jawab (FAQ)'),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 900),
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 20),
            children: [
              // Header Card
              Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF12345A), Color(0xFF1D4D82)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF12345A).withValues(alpha: 0.18),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        'Pusat Bantuan & Edukasi',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Pertanyaan Seputar Kebudayaan Garut',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Temukan panduan mengenai fitur SILOKA GARUT, modul Nalar, Buku Digital, Cagar Budaya, dan WBTB. Dikembangkan oleh Fetra Abdul Malik Barkah sebagai mahasiswa Institut Teknologi Garut dan bekerja sama dengan Dinas Pariwisata Kabupaten Garut.',
                      style: TextStyle(
                          color: Colors.white70, fontSize: 13, height: 1.4),
                    ),
                    const SizedBox(height: 16),
                    // Search bar in FAQ
                    TextField(
                      controller: _searchController,
                      onChanged: (val) =>
                          setState(() => _searchQuery = val.trim()),
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: Colors.white,
                        hintText: 'Cari pertanyaan atau kata kunci...',
                        hintStyle: const TextStyle(
                            fontSize: 13, color: Color(0xFF9CA3AF)),
                        prefixIcon: const Icon(Icons.search,
                            color: Color(0xFF12345A), size: 20),
                        suffixIcon: _searchQuery.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.clear, size: 18),
                                onPressed: () {
                                  _searchController.clear();
                                  setState(() => _searchQuery = '');
                                },
                              )
                            : null,
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 0),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 18),

              // Category Pills
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: categories.map((cat) {
                    final isSelected = _selectedCategory == cat;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: FilterChip(
                        selected: isSelected,
                        label: Text(cat),
                        labelStyle: TextStyle(
                          fontSize: 12.5,
                          fontWeight:
                              isSelected ? FontWeight.w700 : FontWeight.w500,
                          color: isSelected
                              ? Colors.white
                              : const Color(0xFF374151),
                        ),
                        backgroundColor: Colors.white,
                        selectedColor: const Color(0xFF12345A),
                        checkmarkColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                          side: BorderSide(
                            color: isSelected
                                ? const Color(0xFF12345A)
                                : const Color(0xFFE5E7EB),
                          ),
                        ),
                        onSelected: (_) {
                          setState(() => _selectedCategory = cat);
                        },
                      ),
                    );
                  }).toList(),
                ),
              ),

              const SizedBox(height: 18),

              // FAQ List
              if (filteredFaqs.isEmpty)
                Container(
                  padding: const EdgeInsets.all(32),
                  alignment: Alignment.center,
                  child: Column(
                    children: [
                      const Icon(Icons.search_off_rounded,
                          size: 48, color: Color(0xFF9CA3AF)),
                      const SizedBox(height: 12),
                      Text(
                        'Tidak ada pertanyaan yang sesuai' +
                            ' "${_searchQuery}"',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                            color: Color(0xFF6B7280), fontSize: 14),
                      ),
                    ],
                  ),
                )
              else
                for (final item in filteredFaqs)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: const Color(0xFFE5E7EB)),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.03),
                            blurRadius: 6,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Theme(
                        data: Theme.of(context)
                            .copyWith(dividerColor: Colors.transparent),
                        child: ExpansionTile(
                          tilePadding: const EdgeInsets.symmetric(
                              horizontal: 18, vertical: 4),
                          childrenPadding:
                              const EdgeInsets.fromLTRB(18, 0, 18, 18),
                          expandedAlignment: Alignment.topLeft,
                          iconColor: const Color(0xFF5F8D1A),
                          collapsedIconColor: const Color(0xFF6B7280),
                          leading: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: const Color(0xFFEFF1E8),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(
                              Icons.help_outline_rounded,
                              size: 18,
                              color: Color(0xFF5F8D1A),
                            ),
                          ),
                          title: Text(
                            item.question,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF1F2937),
                            ),
                          ),
                          subtitle: Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(
                              item.category,
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF5F8D1A),
                              ),
                            ),
                          ),
                          children: [
                            Text(
                              item.answer,
                              style: const TextStyle(
                                fontSize: 13,
                                color: Color(0xFF4B5563),
                                height: 1.55,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

              const SizedBox(height: 20),
              const CopyrightFooter(),
            ],
          ),
        ),
      ),
    );
  }
}

class _FaqItem {
  final String category;
  final String question;
  final String answer;

  const _FaqItem({
    required this.category,
    required this.question,
    required this.answer,
  });
}
