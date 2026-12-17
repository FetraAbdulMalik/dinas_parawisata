import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';

import '../providers/app_state.dart';
import '../theme.dart';
import '../utils/confirmation_dialog.dart';
import '../widgets/copyright_footer.dart';
import 'admin_destinations_screen.dart';
import 'admin_digital_books_screen.dart';
import 'admin_news_events_screen.dart';
import 'faq_screen.dart';
import 'login_screen.dart';
import 'privacy_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final ImagePicker _imagePicker = ImagePicker();
  bool _updatingPhoto = false;
  bool _updatingName = false;

  Future<void> _editName(BuildContext context) async {
    final state = context.read<AppState>();
    final ctl = TextEditingController(text: state.user?.name ?? '');
    try {
      final result = await showDialog<String>(
        context: context,
        animationStyle: appDialogAnimationStyle,
        builder: (ctx) => AlertDialog(
          title: Text('Ubah nama profil'),
          content: TextField(
            controller: ctl,
            autofocus: true,
            textCapitalization: TextCapitalization.words,
            decoration: InputDecoration(labelText: 'Nama lengkap'),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text('Batal')),
            FilledButton(
                onPressed: () => Navigator.pop(ctx, ctl.text),
                child: Text('Simpan')),
          ],
        ),
      );
      if (result == null || result.trim().isEmpty || !mounted) return;

      setState(() => _updatingName = true);
      final message = await state.updateName(result);
      if (!context.mounted || message == null) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    } on Exception catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal memperbarui nama profil: $error')),
      );
    } finally {
      ctl.dispose();
      if (mounted) setState(() => _updatingName = false);
    }
  }

  Future<void> _changePhoto() async {
    final appState = context.read<AppState>();
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (kIsWeb ||
                defaultTargetPlatform == TargetPlatform.android ||
                defaultTargetPlatform == TargetPlatform.iOS)
              ListTile(
                leading: const Icon(Icons.photo_camera_outlined),
                title: Text('Ambil foto'),
                onTap: () => Navigator.pop(context, ImageSource.camera),
              ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: Text('Pilih dari galeri'),
              onTap: () => Navigator.pop(context, ImageSource.gallery),
            ),
          ],
        ),
      ),
    );
    if (source == null || !mounted) return;

    try {
      final photo = await _imagePicker.pickImage(
        source: source,
        imageQuality: 85,
        maxWidth: 1024,
        maxHeight: 1024,
      );
      if (photo == null) return;

      final bytes = await photo.readAsBytes();
      if (bytes.length > 5 * 1024 * 1024) {
        throw const FormatException('Ukuran foto maksimal 5 MB.');
      }
      final contentType = _photoContentType(photo);

      setState(() => _updatingPhoto = true);
      await appState.updateProfilePhoto(
        bytes: bytes,
        contentType: contentType,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Foto profil berhasil diperbarui.')),
      );
    } on Exception catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal memperbarui foto profil: $error')),
      );
    } finally {
      if (mounted) setState(() => _updatingPhoto = false);
    }
  }

  String _photoContentType(XFile photo) {
    final mimeType = photo.mimeType?.toLowerCase();
    if (mimeType == 'image/jpeg' ||
        mimeType == 'image/png' ||
        mimeType == 'image/webp') {
      return mimeType!;
    }
    final name = photo.name.toLowerCase();
    if (name.endsWith('.png')) return 'image/png';
    if (name.endsWith('.webp')) return 'image/webp';
    if (name.endsWith('.jpg') || name.endsWith('.jpeg')) return 'image/jpeg';
    throw const FormatException('Format foto harus JPG, PNG, atau WebP.');
  }

  Widget _avatarFallback(String name) {
    return Container(
      width: 112,
      height: 112,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: AppColors.green.withValues(alpha: 0.12),
        border: Border.all(color: Colors.white, width: 4),
      ),
      alignment: Alignment.center,
      child: Text(
        name.isNotEmpty ? name[0].toUpperCase() : '?',
        style: const TextStyle(
          fontSize: 44,
          color: AppColors.green,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }

  Widget _avatarPhoto(String name, String? avatarUrl, Uint8List? avatarBytes) {
    if (avatarUrl != null && avatarUrl.isNotEmpty) {
      return ClipOval(
        child: Image.network(
          avatarUrl,
          width: 112,
          height: 112,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => avatarBytes == null
              ? _avatarFallback(name)
              : _localAvatarPhoto(name, avatarBytes),
        ),
      );
    }
    if (avatarBytes != null) return _localAvatarPhoto(name, avatarBytes);
    return _avatarFallback(name);
  }

  Widget _localAvatarPhoto(String name, Uint8List bytes) {
    return ClipOval(
      child: Image.memory(
        bytes,
        width: 112,
        height: 112,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => _avatarFallback(name),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final user = state.user;

    Widget item(
      IconData icon,
      String label,
      String subtitle,
      VoidCallback onTap, {
      bool destructive = false,
    }) =>
        ListTile(
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
          leading: Icon(
            icon,
            color: destructive ? Colors.red.shade700 : AppColors.green,
          ),
          title: Text(
            label,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: destructive ? Colors.red.shade700 : AppColors.text,
            ),
          ),
          subtitle:
              Text(subtitle, style: const TextStyle(fontSize: 12)),
          trailing: const Icon(Icons.chevron_right),
          onTap: onTap,
        );

    Widget section(String title, List<Widget> children) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 22, 4, 10),
              child: Text(
                title,
                style: const TextStyle(
                  color: AppColors.green,
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            Card(
              margin: EdgeInsets.zero,
              color: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: const BorderSide(color: Color(0xFFDDE3EA)),
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  for (var index = 0; index < children.length; index++) ...[
                    if (index > 0)
                      const Divider(height: 1, indent: 58, endIndent: 16),
                    children[index],
                  ],
                ],
              ),
            ),
          ],
        );

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
      children: [
        Text(
          'Profil Saya',
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                color: AppColors.green,
                fontWeight: FontWeight.w800,
              ),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFFDDE3EA)),
          ),
          child: Column(
            children: [
              Stack(
                children: [
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: Color(0xFFE9ECF1),
                    ),
                    child: _avatarPhoto(
                      user?.name ?? '',
                      user?.avatarUrl,
                      user?.avatarBytes,
                    ),
                  ),
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: IconButton.filled(
                      tooltip: 'Ubah foto profil',
                      onPressed:
                          _updatingPhoto || user == null ? null : _changePhoto,
                      style: IconButton.styleFrom(
                        backgroundColor: AppColors.green,
                        foregroundColor: Colors.white,
                      ),
                      icon: _updatingPhoto
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.camera_alt_outlined),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                user?.name ?? 'Belum masuk',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: AppColors.text,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                user?.email ?? 'Masuk untuk mengelola akun Anda',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 13, color: AppColors.muted),
              ),
              if (user != null) ...[
                const SizedBox(height: 14),
                OutlinedButton.icon(
                  onPressed: _updatingName ? null : () => _editName(context),
                  icon: _updatingName
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.edit_outlined, size: 18),
                  label: Text(
                    _updatingName ? 'Menyimpan...' : 'Ubah nama',
                  ),
                ),
              ],
            ],
          ),
        ),
        if (state.serviceMessage != null) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF4E5),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              state.serviceMessage!,
              style: const TextStyle(fontSize: 12, color: Color(0xFF8A4B08)),
            ),
          ),
        ],
        section('Akun', [
          if (user == null)
            item(
              Icons.login,
              'Masuk atau daftar',
              'Masuk untuk mengelola profil dan favorit',
              () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const LoginScreen()),
              ),
            )
          else ...[
            item(
              Icons.person_outline,
              'Edit profil',
              'Perbarui nama yang ditampilkan',
              () => _editName(context),
            ),
            item(
              Icons.shield_outlined,
              'Pengaturan privasi',
              'Kata sandi dan penghapusan akun',
              () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const PrivacyScreen()),
              ),
            ),
          ],
        ]),
        section('Bantuan', [
          item(
            Icons.help_outline,
            'FAQ',
            'Pertanyaan yang sering diajukan',
            () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const FaqScreen()),
            ),
          ),
        ]),
        if (state.isContentAdmin)
          section('Administrator', [
            item(
              Icons.edit_location_alt_outlined,
              'Kelola destinasi',
              'Tambah, ubah, dan hapus destinasi',
              () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => const AdminDestinationsScreen(),
                ),
              ),
            ),
            item(
              Icons.newspaper_outlined,
              'Kelola berita & event',
              'Tambah, ubah, dan hapus berita/event',
              () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => const AdminNewsEventsScreen(),
                ),
              ),
            ),
            item(
              Icons.picture_as_pdf_outlined,
              'Kelola dokumen Nalar',
              'Kelola Produk Hukum, Buku Digital, dan Kajian',
              () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => const AdminDigitalBooksScreen(),
                ),
              ),
            ),
            item(
              Icons.cloud_upload_outlined,
              'Sinkronkan destinasi',
              'Kirim foto, video, dan data ke Supabase',
              () async {
                try {
                  await context.read<AppState>().publishLocalDestinations();
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Destinasi berhasil disinkronkan.'),
                      ),
                    );
                  }
                } on Exception catch (error) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Gagal menyinkronkan destinasi: $error'),
                      ),
                    );
                  }
                }
              },
            ),
          ]),
        if (user != null)
          section('Sesi', [
            item(
              Icons.logout,
              'Keluar',
              'Keluar dari akun pada perangkat ini',
              () async {
                final ok = await showConfirmationDialog(
                  context: context,
                  title: 'Keluar',
                  message: 'Anda yakin ingin keluar dari akun?',
                );
                if (ok == true && context.mounted) {
                  await context.read<AppState>().logout();
                }
              },
              destructive: true,
            ),
          ]),
        const CopyrightFooter(),
      ],
    );
  }
}
