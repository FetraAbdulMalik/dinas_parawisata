import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../models/news_event.dart';
import '../providers/app_state.dart';
import '../theme.dart';
import '../utils/confirmation_dialog.dart';
import '../widgets/destination_image.dart';
import '../widgets/site_navigation_header.dart';

class AdminNewsEventsScreen extends StatefulWidget {
  const AdminNewsEventsScreen({super.key});

  @override
  State<AdminNewsEventsScreen> createState() => _AdminNewsEventsScreenState();
}

class _AdminNewsEventsScreenState extends State<AdminNewsEventsScreen> {
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      await context
          .read<AppState>()
          .refreshNewsEvents(includeUnpublished: true);
    } on Exception catch (error) {
      if (mounted) _showMessage('Gagal memuat berita/event: $error');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _openEditor({NewsEvent? newsEvent}) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => AdminNewsEventEditorScreen(newsEvent: newsEvent),
      ),
    );
    if (saved == true && mounted) {
      _showMessage('Berita/event berhasil disimpan.');
    }
  }

  Future<void> _delete(NewsEvent newsEvent) async {
    final confirmed = await showConfirmationDialog(
      context: context,
      title: 'Hapus berita/event',
      message: 'Hapus "${newsEvent.title}"?',
      confirmLabel: 'HAPUS',
    );
    if (!confirmed || !mounted) return;
    try {
      await context.read<AppState>().deleteNewsEvent(newsEvent.id);
      if (mounted) _showMessage('Berita/event berhasil dihapus.');
    } on Exception catch (error) {
      if (mounted) _showMessage('Gagal menghapus berita/event: $error');
    }
  }

  @override
  Widget build(BuildContext context) {
    final newsEvents = context.watch<AppState>().newsEvents;
    return Scaffold(
      appBar: const SiteNavigationHeader(title: 'Kelola berita & event'),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : newsEvents.isEmpty
              ? const Center(child: Text('Belum ada berita atau event.'))
              : ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: newsEvents.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final item = newsEvents[index];
                    return Card(
                      color: Colors.white,
                      child: ListTile(
                        leading: item.imageUrl.isEmpty
                            ? const Icon(Icons.newspaper_outlined)
                            : ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: DestinationImage(
                                  url: item.imageUrl,
                                  width: 56,
                                  height: 56,
                                ),
                              ),
                        title: Text(item.title),
                        subtitle: Text(
                          '${item.type} · ${item.isPublished ? 'Dipublikasikan' : 'Disembunyikan'}'
                          '${item.eventDate == null ? '' : ' · ${_formatDate(item.eventDate!)}'}'
                          '${item.ticketPrice.isEmpty ? '' : ' · ${item.ticketPrice}'}',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        onTap: () => _openEditor(newsEvent: item),
                        trailing: PopupMenuButton<String>(
                          onSelected: (action) {
                            if (action == 'edit') {
                              _openEditor(newsEvent: item);
                            } else if (action == 'delete') {
                              _delete(item);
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
        onPressed: () => _openEditor(),
        backgroundColor: AppColors.green,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Tambah berita/event'),
      ),
    );
  }
}

class AdminNewsEventEditorScreen extends StatefulWidget {
  final NewsEvent? newsEvent;
  final String? initialType;

  const AdminNewsEventEditorScreen({
    super.key,
    this.newsEvent,
    this.initialType,
  });

  @override
  State<AdminNewsEventEditorScreen> createState() =>
      _AdminNewsEventEditorScreenState();
}

class _AdminNewsEventEditorScreenState
    extends State<AdminNewsEventEditorScreen> {
  final _formKey = GlobalKey<FormState>();
  final _picker = ImagePicker();
  late final TextEditingController _title;
  late final TextEditingController _description;
  late final TextEditingController _location;
  late final TextEditingController _latitude;
  late final TextEditingController _longitude;
  late final TextEditingController _ticketPrice;
  late String _type;
  late bool _isPublished;
  DateTime? _eventDate;
  Uint8List? _imageBytes;
  String? _imageFileName;
  Uint8List? _audioBytes;
  String? _audioFileName;
  bool _removeImage = false;
  bool _removeAudio = false;
  bool _saving = false;

  bool get _editing => widget.newsEvent != null;

  @override
  void initState() {
    super.initState();
    final item = widget.newsEvent;
    _title = TextEditingController(text: item?.title ?? '');
    _description = TextEditingController(text: item?.description ?? '');
    _location = TextEditingController(text: item?.location ?? '');
    _latitude = TextEditingController(text: item?.latitude?.toString() ?? '');
    _longitude = TextEditingController(text: item?.longitude?.toString() ?? '');
    _ticketPrice = TextEditingController(text: item?.ticketPrice ?? '');
    _type = item?.type ?? widget.initialType ?? 'Berita';
    _isPublished = item?.isPublished ?? true;
    _eventDate = item?.eventDate;
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _location.dispose();
    _latitude.dispose();
    _longitude.dispose();
    _ticketPrice.dispose();
    super.dispose();
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _pickImage() async {
    try {
      final photo = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
        maxWidth: 1600,
        maxHeight: 1600,
      );
      if (photo == null || !mounted) return;
      final bytes = await photo.readAsBytes();
      if (bytes.length > 10 * 1024 * 1024) {
        _showError('Ukuran foto maksimal 10 MB.');
        return;
      }
      final extension = photo.name.split('.').last.toLowerCase();
      if (!{'jpg', 'jpeg', 'png', 'webp'}.contains(extension)) {
        _showError('Foto harus berformat JPG, PNG, atau WebP.');
        return;
      }
      setState(() {
        _imageBytes = bytes;
        _imageFileName = photo.name;
        _removeImage = false;
      });
    } on Exception catch (error) {
      if (mounted) _showError('Gagal memilih foto: $error');
    }
  }

  Future<void> _pickAudio() async {
    try {
      final file = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: const ['mp3'],
      );
      if (!mounted || file == null) return;
      final size = await file.length();
      if (!mounted) return;
      if (size == null || size > 20 * 1024 * 1024) {
        _showError('Ukuran audio maksimal 20 MB.');
        return;
      }
      final bytes = await file.readAsBytes();
      if (!mounted) return;
      if (bytes.isEmpty) {
        _showError('Berkas audio kosong.');
        return;
      }
      setState(() {
        _audioBytes = bytes;
        _audioFileName = file.name;
        _removeAudio = false;
      });
    } on Exception catch (error) {
      if (mounted) _showError('Gagal memilih audio: $error');
    }
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _eventDate ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      helpText: 'Pilih tanggal event',
    );
    if (picked != null && mounted) setState(() => _eventDate = picked);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_latitude.text.trim().isEmpty != _longitude.text.trim().isEmpty) {
      _showError(
          'Isi Latitude dan Longitude bersama-sama, atau kosongkan keduanya.');
      return;
    }
    final latitude = double.tryParse(_latitude.text.trim());
    final longitude = double.tryParse(_longitude.text.trim());
    if (latitude != null &&
        (latitude < -90 ||
            latitude > 90 ||
            longitude! < -180 ||
            longitude > 180)) {
      _showError('Koordinat latitude atau longitude tidak valid.');
      return;
    }
    final previous = widget.newsEvent;
    final draft = NewsEvent(
      id: previous?.id ?? 0,
      type: _type,
      title: _title.text.trim(),
      description: _description.text.trim(),
      location: _location.text.trim(),
      latitude: latitude,
      longitude: longitude,
      ticketPrice: _type == 'Event' ? _ticketPrice.text.trim() : '',
      imageUrl: previous?.imageUrl ?? '',
      audioUrl: previous?.audioUrl ?? '',
      eventDate: _eventDate,
      isPublished: _isPublished,
      viewCount: previous?.viewCount ?? 0,
      createdAt: previous?.createdAt ?? DateTime.now().toUtc(),
    );
    setState(() => _saving = true);
    try {
      final state = context.read<AppState>();
      if (previous == null) {
        await state.createNewsEvent(
          draft,
          imageBytes: _imageBytes,
          imageFileName: _imageFileName,
          audioBytes: _audioBytes,
          audioFileName: _audioFileName,
        );
      } else {
        await state.updateNewsEvent(
          draft,
          imageBytes: _imageBytes,
          imageFileName: _imageFileName,
          audioBytes: _audioBytes,
          audioFileName: _audioFileName,
          removeImage: _removeImage,
          removeAudio: _removeAudio,
        );
      }
      if (mounted) Navigator.of(context).pop(true);
    } on Exception catch (error) {
      if (mounted) _showError('Gagal menyimpan berita/event: $error');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final existingImage = widget.newsEvent?.imageUrl ?? '';
    final existingAudio = widget.newsEvent?.audioUrl ?? '';
    return Scaffold(
      appBar: SiteNavigationHeader(
        title: _editing ? 'Edit berita/event' : 'Tambah berita/event',
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            DropdownButtonFormField<String>(
              initialValue: _type,
              decoration: const InputDecoration(
                labelText: 'Jenis konten',
                border: OutlineInputBorder(),
              ),
              items: const [
                DropdownMenuItem(value: 'Berita', child: Text('Berita')),
                DropdownMenuItem(value: 'Event', child: Text('Event')),
              ],
              onChanged: _saving
                  ? null
                  : (value) => setState(() {
                        _type = value!;
                        if (_type != 'Event') _ticketPrice.clear();
                      }),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _title,
              decoration: const InputDecoration(
                labelText: 'Judul',
                border: OutlineInputBorder(),
              ),
              validator: (value) =>
                  value == null || value.trim().isEmpty ? 'Wajib diisi.' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _description,
              minLines: 4,
              maxLines: 8,
              decoration: const InputDecoration(
                labelText: 'Deskripsi / isi',
                alignLabelWithHint: true,
                border: OutlineInputBorder(),
              ),
              validator: (value) =>
                  value == null || value.trim().isEmpty ? 'Wajib diisi.' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _location,
              decoration: const InputDecoration(
                labelText: 'Lokasi (opsional)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _latitude,
              keyboardType: const TextInputType.numberWithOptions(
                  decimal: true, signed: true),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[-0-9.]')),
              ],
              decoration: const InputDecoration(
                labelText: 'Latitude (opsional)',
                border: OutlineInputBorder(),
              ),
              validator: (value) {
                final text = value?.trim() ?? '';
                if (text.isEmpty) return null;
                final coordinate = double.tryParse(text);
                if (coordinate == null || coordinate < -90 || coordinate > 90) {
                  return 'Latitude harus di antara -90 dan 90.';
                }
                return null;
              },
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _longitude,
              keyboardType: const TextInputType.numberWithOptions(
                  decimal: true, signed: true),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[-0-9.]')),
              ],
              decoration: const InputDecoration(
                labelText: 'Longitude (opsional)',
                border: OutlineInputBorder(),
              ),
              validator: (value) {
                final text = value?.trim() ?? '';
                if (text.isEmpty) return null;
                final coordinate = double.tryParse(text);
                if (coordinate == null ||
                    coordinate < -180 ||
                    coordinate > 180) {
                  return 'Longitude harus di antara -180 dan 180.';
                }
                return null;
              },
            ),
            if (_type == 'Event') ...[
              const SizedBox(height: 12),
              TextFormField(
                controller: _ticketPrice,
                keyboardType: TextInputType.text,
                decoration: const InputDecoration(
                  labelText: 'Harga tiket (opsional)',
                  hintText: 'Contoh: Gratis atau Rp 25.000',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _saving ? null : _pickDate,
              icon: const Icon(Icons.calendar_month_outlined),
              label: Text(
                _eventDate == null
                    ? 'Pilih tanggal (opsional)'
                    : _formatDate(_eventDate!),
              ),
            ),
            if (_eventDate != null)
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton(
                  onPressed:
                      _saving ? null : () => setState(() => _eventDate = null),
                  child: const Text('Hapus tanggal'),
                ),
              ),
            const SizedBox(height: 12),
            Card(
              color: Colors.white,
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Gambar berita/event',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 8),
                    if (_imageBytes != null)
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.memory(
                          _imageBytes!,
                          height: 190,
                          width: double.infinity,
                          fit: BoxFit.cover,
                        ),
                      )
                    else if (existingImage.isNotEmpty && !_removeImage)
                      DestinationImage(
                        url: existingImage,
                        height: 190,
                        width: double.infinity,
                        radius: 8,
                      )
                    else
                      const SizedBox(
                        height: 100,
                        child:
                            Center(child: Icon(Icons.image_outlined, size: 40)),
                      ),
                    Wrap(
                      spacing: 8,
                      children: [
                        TextButton.icon(
                          onPressed: _saving ? null : _pickImage,
                          icon: const Icon(Icons.upload_outlined),
                          label: const Text('Pilih gambar'),
                        ),
                        if ((_imageBytes != null || existingImage.isNotEmpty) &&
                            !_removeImage)
                          TextButton(
                            onPressed: _saving
                                ? null
                                : () => setState(() {
                                      _imageBytes = null;
                                      _imageFileName = null;
                                      _removeImage = true;
                                    }),
                            child: const Text('Hapus gambar'),
                          ),
                      ],
                    ),
                    const Text(
                      'Format JPG, PNG, WebP · Maksimal 10 MB',
                      style: TextStyle(color: AppColors.muted, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ),
            Card(
              color: Colors.white,
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Audio berita/event (MP3)',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _audioFileName ??
                          (existingAudio.isNotEmpty && !_removeAudio
                              ? 'Audio sudah diunggah'
                              : 'Belum ada audio.'),
                      style: const TextStyle(color: AppColors.muted),
                    ),
                    Wrap(
                      spacing: 8,
                      children: [
                        TextButton.icon(
                          onPressed: _saving ? null : _pickAudio,
                          icon: const Icon(Icons.audio_file_outlined),
                          label: Text(
                            _audioBytes == null ? 'Pilih audio' : 'Ganti audio',
                          ),
                        ),
                        if (_audioBytes != null ||
                            (existingAudio.isNotEmpty && !_removeAudio))
                          TextButton(
                            onPressed: _saving
                                ? null
                                : () => setState(() {
                                      _audioBytes = null;
                                      _audioFileName = null;
                                      _removeAudio = true;
                                    }),
                            child: const Text('Hapus audio'),
                          ),
                      ],
                    ),
                    const Text(
                      'Format MP3 · Maksimal 20 MB',
                      style: TextStyle(color: AppColors.muted, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Publikasikan'),
              subtitle: const Text('Tampilkan konten di halaman utama.'),
              value: _isPublished,
              onChanged: _saving
                  ? null
                  : (value) => setState(() => _isPublished = value),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _saving ? null : _save,
              child: Text(_saving ? 'Menyimpan...' : 'Simpan berita/event'),
            ),
          ],
        ),
      ),
    );
  }
}

String _formatDate(DateTime date) =>
    '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
