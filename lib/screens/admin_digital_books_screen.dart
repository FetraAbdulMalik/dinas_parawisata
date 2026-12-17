import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/digital_book.dart';
import '../providers/app_state.dart';
import '../theme.dart';
import '../utils/pdf_file_validation.dart';
import '../widgets/digital_book_cover.dart';
import '../widgets/site_navigation_header.dart';

class AdminDigitalBooksScreen extends StatefulWidget {
  const AdminDigitalBooksScreen({super.key});

  @override
  State<AdminDigitalBooksScreen> createState() =>
      _AdminDigitalBooksScreenState();
}

class _AdminDigitalBooksScreenState extends State<AdminDigitalBooksScreen> {
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadBooks();
  }

  Future<void> _loadBooks() async {
    try {
      await context.read<AppState>().refreshDigitalBooks();
    } on Exception catch (error) {
      if (mounted) _showMessage('Gagal memuat buku digital: $error');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _editBook({DigitalBook? book}) async {
    final result = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => AdminDigitalBookEditorScreen(book: book),
      ),
    );
    if (result == true && mounted) {
      _showMessage('Buku digital berhasil disimpan.');
    }
  }

  Future<void> _deleteBook(DigitalBook book) async {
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
    if (confirmed != true || !mounted) return;
    try {
      await context.read<AppState>().deleteDigitalBook(book.id);
      if (mounted) _showMessage('Buku digital berhasil dihapus.');
    } on Exception catch (error) {
      if (mounted) _showMessage('Gagal menghapus buku digital: $error');
    }
  }

  @override
  Widget build(BuildContext context) {
    final books = context.watch<AppState>().digitalBooks;
    return Scaffold(
      appBar: const SiteNavigationHeader(title: 'Kelola buku digital'),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : books.isEmpty
              ? const Center(child: Text('Belum ada PDF buku digital.'))
              : ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: books.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final book = books[index];
                    return Card(
                      color: Colors.white,
                      child: ListTile(
                        leading: DigitalBookCover(
                          url: book.coverUrl,
                        ),
                        title: Text(book.title),
                        subtitle: Text(
                          '${book.category} · ${book.fileName}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        onTap: () => _editBook(book: book),
                        trailing: PopupMenuButton<String>(
                          onSelected: (action) {
                            if (action == 'edit') {
                              _editBook(book: book);
                            } else if (action == 'delete') {
                              _deleteBook(book);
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
                        ),
                      ),
                    );
                  },
                ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _editBook(),
        backgroundColor: AppColors.green,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.upload_file_outlined),
        label: const Text('Unggah PDF'),
      ),
    );
  }
}

class AdminDigitalBookEditorScreen extends StatefulWidget {
  final DigitalBook? book;
  final bool inDialog;
  final String initialCategory;

  const AdminDigitalBookEditorScreen({
    super.key,
    this.book,
    this.inDialog = false,
    this.initialCategory = 'Buku Digital',
  });

  @override
  State<AdminDigitalBookEditorScreen> createState() =>
      _AdminDigitalBookEditorScreenState();
}

class _AdminDigitalBookEditorScreenState
    extends State<AdminDigitalBookEditorScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _descriptionController;
  late String _category;
  Uint8List? _pdfBytes;
  String? _pdfName;
  Uint8List? _coverBytes;
  String? _coverName;
  bool _removeCover = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.book?.title ?? '');
    _descriptionController =
        TextEditingController(text: widget.book?.description ?? '');
    _category = widget.book?.category ?? widget.initialCategory;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _pickPdf() async {
    try {
      final file = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: const ['pdf'],
      );
      if (!mounted || file == null) return;
      if (!file.name.toLowerCase().endsWith('.pdf')) {
        _showMessage('Pilih berkas dengan format PDF.');
        return;
      }
      final fileSize = await file.length();
      if (!mounted) return;
      if (fileSize == null) {
        _showMessage('Ukuran PDF tidak dapat dibaca.');
        return;
      }
      if (fileSize > maxDigitalBookPdfBytes) {
        _showMessage('Ukuran PDF maksimal 20 MB.');
        return;
      }
      final bytes = await file.readAsBytes();
      if (!mounted) return;
      if (bytes.isEmpty) {
        _showMessage('Isi PDF tidak dapat dibaca.');
        return;
      }
      if (!hasPdfSignature(bytes)) {
        _showMessage('Berkas yang dipilih bukan PDF yang valid.');
        return;
      }
      setState(() {
        _pdfName = file.name;
        _pdfBytes = bytes;
      });
    } on Exception catch (error) {
      if (mounted) _showMessage('Gagal memilih PDF: $error');
    }
  }

  Future<void> _pickCover() async {
    try {
      final file = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: const ['jpg', 'jpeg', 'png', 'webp'],
      );
      if (!mounted || file == null) return;
      final extension = file.name.split('.').last.toLowerCase();
      if (!const ['jpg', 'jpeg', 'png', 'webp'].contains(extension)) {
        _showMessage('Sampul harus berformat JPG, PNG, atau WebP.');
        return;
      }
      final fileSize = await file.length();
      if (!mounted) return;
      if (fileSize == null) {
        _showMessage('Ukuran sampul tidak dapat dibaca.');
        return;
      }
      if (fileSize > 5 * 1024 * 1024) {
        _showMessage('Ukuran sampul maksimal 5 MB.');
        return;
      }
      final bytes = await file.readAsBytes();
      if (!mounted) return;
      if (bytes.isEmpty) {
        _showMessage('Isi sampul tidak dapat dibaca.');
        return;
      }
      setState(() {
        _coverName = file.name;
        _coverBytes = bytes;
        _removeCover = false;
      });
    } on Exception catch (error) {
      if (mounted) _showMessage('Gagal memilih sampul: $error');
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (widget.book == null && (_pdfBytes == null || _pdfName == null)) {
      _showMessage('Pilih PDF buku yang akan diunggah.');
      return;
    }
    setState(() => _saving = true);
    try {
      final state = context.read<AppState>();
      final book = widget.book;
      if (book == null) {
        await state.createDigitalBook(
          category: _category,
          title: _titleController.text,
          description: _descriptionController.text,
          fileName: _pdfName!,
          pdfBytes: _pdfBytes!,
          coverFileName: _coverName,
          coverBytes: _coverBytes,
        );
      } else {
        await state.updateDigitalBook(
          book: book,
          category: _category,
          title: _titleController.text,
          description: _descriptionController.text,
          replacementFileName: _pdfName,
          replacementPdfBytes: _pdfBytes,
          replacementCoverFileName: _coverName,
          replacementCoverBytes: _coverBytes,
          removeCover: _removeCover,
        );
      }
      if (mounted) Navigator.of(context).pop(true);
    } on Exception catch (error) {
      if (mounted) _showMessage('Gagal menyimpan buku digital: $error');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.book == null ? 'Unggah buku PDF' : 'Edit buku';
    final form = Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.all(20),
        shrinkWrap: widget.inDialog,
        children: [
          DropdownButtonFormField<String>(
            initialValue: _category,
            decoration: const InputDecoration(labelText: 'Kategori'),
            items: [
              for (final category in digitalBookCategories)
                DropdownMenuItem(value: category, child: Text(category)),
            ],
            onChanged: _saving
                ? null
                : (value) {
                    if (value != null) setState(() => _category = value);
                  },
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _titleController,
            decoration: const InputDecoration(labelText: 'Judul buku'),
            validator: (value) => value == null || value.trim().isEmpty
                ? 'Masukkan judul buku.'
                : null,
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _descriptionController,
            minLines: 3,
            maxLines: 6,
            decoration: const InputDecoration(
              labelText: 'Deskripsi (opsional)',
              alignLabelWithHint: true,
            ),
          ),
          const SizedBox(height: 20),
          OutlinedButton.icon(
            onPressed: _saving ? null : _pickPdf,
            icon: const Icon(Icons.picture_as_pdf_outlined),
            label: Text(
              _pdfName ??
                  (widget.book == null ? 'Pilih PDF' : 'Ganti PDF (opsional)'),
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Format PDF, maksimal 20 MB.',
            style: TextStyle(color: AppColors.muted, fontSize: 12),
          ),
          const SizedBox(height: 20),
          const Text(
            'Sampul buku (opsional)',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              DigitalBookCover(
                url: _removeCover ? '' : widget.book?.coverUrl ?? '',
                bytes: _coverBytes,
                width: 76,
                height: 104,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    OutlinedButton.icon(
                      onPressed: _saving ? null : _pickCover,
                      icon: const Icon(Icons.image_outlined),
                      label: Text(
                        _coverName ??
                            (widget.book?.coverUrl.isNotEmpty == true &&
                                    !_removeCover
                                ? 'Ganti sampul'
                                : 'Pilih sampul'),
                      ),
                    ),
                    if (_coverBytes != null ||
                        (widget.book?.coverUrl.isNotEmpty == true &&
                            !_removeCover))
                      TextButton.icon(
                        onPressed: _saving
                            ? null
                            : () => setState(() {
                                  _coverBytes = null;
                                  _coverName = null;
                                  _removeCover = true;
                                }),
                        icon: const Icon(Icons.delete_outline),
                        label: const Text('Hapus sampul'),
                      ),
                    const Text(
                      'JPG, PNG, atau WebP, maksimal 5 MB.',
                      style: TextStyle(color: AppColors.muted, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (widget.book != null && _pdfName == null) ...[
            const SizedBox(height: 6),
            Text(
              'PDF saat ini: ${widget.book!.fileName}',
              style: const TextStyle(color: AppColors.muted),
            ),
          ],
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
            label: Text(_saving ? 'Menyimpan...' : 'Simpan buku'),
          ),
        ],
      ),
    );

    if (widget.inDialog) {
      return Dialog(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: 520,
            maxHeight: MediaQuery.sizeOf(context).height * 0.85,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 12, 0),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ),
                    IconButton(
                      tooltip: 'Tutup',
                      onPressed:
                          _saving ? null : () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
              ),
              Flexible(child: form),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      appBar: SiteNavigationHeader(title: title),
      body: form,
    );
  }
}
