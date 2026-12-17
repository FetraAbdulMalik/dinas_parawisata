import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/app_state.dart';
import '../theme.dart';
import '../utils/confirmation_dialog.dart';
import '../utils/password_policy.dart';
import '../widgets/auth_widgets.dart';
import '../widgets/copyright_footer.dart';
import '../widgets/site_navigation_header.dart';

/// Pengaturan privasi: ubah kata sandi dan hapus akun.
class PrivacyScreen extends StatefulWidget {
  const PrivacyScreen({super.key});

  @override
  State<PrivacyScreen> createState() => _PrivacyScreenState();
}

class _PrivacyScreenState extends State<PrivacyScreen> {
  final _formKey = GlobalKey<FormState>();
  final _old = TextEditingController();
  final _new = TextEditingController();
  bool _changingPassword = false;
  bool _deletingAccount = false;

  @override
  void dispose() {
    _old.dispose();
    _new.dispose();
    super.dispose();
  }

  Future<void> _change() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _changingPassword = true);
    try {
      final state = context.read<AppState>();
      final ok = await state.changePassword(_old.text, _new.text);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            ok
                ? 'Kata sandi berhasil diubah.'
                : state.serviceMessage ?? 'Kata sandi lama tidak sesuai.',
          ),
        ),
      );
      if (ok) {
        _old.clear();
        _new.clear();
      }
    } on Exception catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal mengubah kata sandi: $error')),
        );
      }
    } finally {
      if (mounted) setState(() => _changingPassword = false);
    }
  }

  Future<void> _delete() async {
    if (_deletingAccount) return;
    final ok = await showConfirmationDialog(
      context: context,
      title: 'Hapus akun',
      message: 'Akun dan daftar favorit Anda akan dihapus permanen. Lanjutkan?',
    );
    if (ok == true && mounted) {
      setState(() => _deletingAccount = true);
      try {
        final error = await context.read<AppState>().deleteAccount();
        if (!mounted) return;
        if (error != null) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(error)));
        } else {
          Navigator.of(context).popUntil((r) => r.isFirst);
        }
      } on Exception catch (error) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Gagal menghapus akun: $error')),
          );
        }
      } finally {
        if (mounted) setState(() => _deletingAccount = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: const SiteNavigationHeader(title: 'Pengaturan privasi'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFFDDE3EA)),
            ),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: AppColors.green.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.lock_outline,
                          color: AppColors.green,
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Ubah kata sandi',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            SizedBox(height: 3),
                            Text(
                              'Gunakan kata sandi yang kuat dan unik.',
                              style: TextStyle(
                                fontSize: 12,
                                color: AppColors.muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  AuthField(
                    label: 'Kata sandi lama',
                    hint: 'Masukkan kata sandi lama',
                    controller: _old,
                    password: true,
                    validator: (v) =>
                        (v == null || v.isEmpty) ? 'Wajib diisi' : null,
                  ),
                  AuthField(
                    label: 'Kata sandi baru',
                    hint: 'Minimal 8 karakter dan karakter khusus',
                    controller: _new,
                    password: true,
                    validator: validatePassword,
                  ),
                  GreenButton(
                    label: _changingPassword ? 'Menyimpan...' : 'Simpan',
                    onPressed: _changingPassword ? null : _change,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFFF2CACA)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.warning_amber_rounded, color: Colors.red),
                    SizedBox(width: 8),
                    Text(
                      'Hapus akun',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: Colors.red,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                const Text(
                  'Akun Supabase, profil, dan daftar favorit akan dihapus '
                  'permanen. Tindakan ini tidak dapat dibatalkan.',
                  style: TextStyle(
                    fontSize: 13,
                    color: AppColors.muted,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 14),
                OutlinedButton.icon(
                  onPressed: _deletingAccount ? null : _delete,
                  icon: _deletingAccount
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.delete_outline),
                  label: Text(
                    _deletingAccount ? 'Menghapus akun...' : 'Hapus akun',
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.red,
                    side: const BorderSide(color: Colors.red),
                    minimumSize: const Size.fromHeight(48),
                  ),
                ),
              ],
            ),
          ),
          const CopyrightFooter(),
        ],
      ),
    );
  }
}
