import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:video_player/video_player.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:youtube_player_iframe/youtube_player_iframe.dart';

import '../models/cultural_record.dart';
import '../models/destination.dart';
import '../providers/app_state.dart';
import '../theme.dart';
import '../utils/confirmation_dialog.dart';
import '../utils/google_maps_route.dart';
import '../widgets/copyright_footer.dart';
import '../widgets/destination_image.dart';
import '../widgets/destination_rating_section.dart';
import '../widgets/site_navigation_header.dart';
import 'cultural_modules_screen.dart';
import 'login_screen.dart';

/// Layar detail: video (bila ada), deskripsi dan cerita objek budaya.
class DetailScreen extends StatefulWidget {
  final int initialIndex;
  final CulturalRecord? culturalRecord;

  const DetailScreen({
    super.key,
    required this.initialIndex,
    this.culturalRecord,
  });

  @override
  State<DetailScreen> createState() => _DetailScreenState();
}

class _DetailScreenState extends State<DetailScreen> {
  late final PageController _galleryController = PageController();
  final List<StreamSubscription<dynamic>> _subs = [];
  VideoPlayerController? _video;
  YoutubePlayerController? _youtubePlayer;
  WebViewController? _youtubeWebController;

  Set<String> _available = {};
  late int _index;

  bool _hasVideo = false;
  CulturalRecord? _culturalRecord;
  int _galleryIndex = 0;
  String? _preparedVideoUrl;

  @override
  void initState() {
    super.initState();
    _index = widget.initialIndex;
    _culturalRecord = widget.culturalRecord ??
        culturalRecordForDestination(
          _dest,
          context.read<AppState>().culturalRecords,
        );
    unawaited(context.read<AppState>().recordDestinationView(_dest.id));
    _init();
  }

  Future<void> _init() async {
    try {
      final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
      _available = manifest.listAssets().toSet();
    } catch (_) {
      _available = {};
    }

    if (mounted) await _prepare();
  }

  @override
  void dispose() {
    for (final s in _subs) {
      s.cancel();
    }
    _galleryController.dispose();
    _video?.dispose();
    unawaited(_youtubePlayer?.close());
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final d = _dest;
    if (_preparedVideoUrl != null && _preparedVideoUrl != d.videoUrl) {
      _prepare();
    }
  }

  List<Destination> get _all => context.read<AppState>().allDestinations;
  Destination get _dest => _all[_index];

  String? _youtubeVideoId(String url) {
    final clean = url.trim();
    if (clean.isEmpty) return null;
    final regExp = RegExp(
      r'(?:youtube\.com\/(?:[^\/]+\/.+\/|(?:v|e(?:mbed)?|shorts|live)\/|.*[?&]v=)|youtu\.be\/)([^"&?\/\s]{11})',
      caseSensitive: false,
    );
    final match = regExp.firstMatch(clean);
    if (match != null && match.groupCount >= 1) {
      return match.group(1);
    }
    return null;
  }

  Future<void> _editCulturalInfo(CulturalRecord record) async {
    final module = CulturalModule.fromId(record.moduleId);
    if (module == null) return;

    if (record.id > 0) {
      final updated = await Navigator.of(context).push<CulturalRecord>(
        MaterialPageRoute(
          builder: (_) => CulturalRecordEditorScreen(
            module: module,
            record: record,
          ),
        ),
      );
      if (updated != null && mounted) {
        setState(() => _culturalRecord = updated);
      }
      return;
    }

    final updated = await Navigator.of(context).push<CulturalRecord>(
      MaterialPageRoute(
        builder: (_) => CulturalRecordEditorScreen(
          module: module,
          initialRecord: record,
        ),
      ),
    );
    if (updated != null && mounted) {
      setState(() => _culturalRecord = updated);
    }
  }

  /// Siapkan audio/video untuk destinasi yang sedang tampil.
  Future<void> _prepare() async {
    final d = _dest;
    _preparedVideoUrl = d.videoUrl;
    final isYoutubeVideo = _youtubeVideoId(d.videoUrl) != null;
    await _video?.dispose();
    _video = null;
    final previousYoutubePlayer = _youtubePlayer;
    _youtubePlayer = null;
    _youtubeWebController = null;
    if (previousYoutubePlayer != null) {
      unawaited(previousYoutubePlayer.close());
    }
    setState(() {
      _hasVideo =
          d.videoUrl.trim().isNotEmpty || _available.contains(d.videoAsset);
    });

    if (_hasVideo) {
      final youtubeId = _youtubeVideoId(d.videoUrl);
      if (youtubeId != null) {
        if (kIsWeb) {
          final controller = WebViewController();
          _youtubeWebController = controller;
          try {
            await controller.setJavaScriptMode(JavaScriptMode.unrestricted);
            await controller.setBackgroundColor(Colors.black);
            await controller.loadRequest(
              Uri.https('www.youtube.com', '/embed/$youtubeId', {
                'playsinline': '1',
                'origin': Uri.base.origin,
              }),
            );
          } on Exception catch (error) {
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Video YouTube gagal dimuat: $error')),
              );
            }
          }
          if (!mounted || _youtubeWebController != controller) return;
        } else {
          _youtubePlayer = YoutubePlayerController.fromVideoId(
            videoId: youtubeId,
            params: const YoutubePlayerParams(
              showControls: true,
              showFullscreenButton: true,
              interfaceLanguage: 'id',
            ),
          );
        }
        if (mounted) {
          setState(() {});
        }
        return;
      }

      final trimmedVideoUrl = d.videoUrl.trim();
      final videoUri = Uri.tryParse(trimmedVideoUrl);
      final c = trimmedVideoUrl.isNotEmpty && videoUri != null
          ? VideoPlayerController.networkUrl(videoUri)
          : VideoPlayerController.asset(d.videoAsset);
      _video = c;
      try {
        await c.initialize();
      } catch (_) {
        if (d.videoUrl.isNotEmpty &&
            _available.contains(d.videoAsset) &&
            mounted) {
          await c.dispose();
          final fallback = VideoPlayerController.asset(d.videoAsset);
          _video = fallback;
          try {
            await fallback.initialize();
          } catch (_) {
            if (_video == fallback) {
              _video = null;
              if (mounted) setState(() => _hasVideo = false);
            }
            await fallback.dispose();
            return;
          }
          if (!mounted || _video != fallback) {
            fallback.dispose();
            return;
          }
          fallback.addListener(() {
            if (mounted) setState(() {});
          });
          setState(() {});
          return;
        }
        if (_video == c) {
          _video = null;
          if (mounted) setState(() => _hasVideo = false);
        }
        await c.dispose();
        return;
      }
      if (!mounted || _video != c) {
        c.dispose();
        return;
      }
      c.addListener(() {
        if (mounted) setState(() {});
      });
      setState(() {});
    }
  }

  Future<void> _toggleVideo() async {
    final c = _video;
    if (c == null) return;
    if (c.value.isPlaying) {
      await c.pause();
    } else {
      await c.play();
    }
  }

  Future<void> _move(int delta) async {
    final n = _all.length;
    _index = (_index + delta) % n;
    if (_index < 0) _index += n;
    await _prepare();
  }

  // ---------- Tampilan ----------

  Widget _textSection(String title, String text) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFD9D9D9),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Text(
            text.trim(),
            textAlign: TextAlign.left,
            style: const TextStyle(fontSize: 15, height: 1.5),
          ),
        ],
      ),
    );
  }

  Widget _verificationSection(
    Destination destination, {
    CulturalRecord? record,
  }) {
    final recordStatus = record?.details['verification_status']?.trim();
    final verificationStatus = recordStatus == null || recordStatus.isEmpty
        ? destination.verificationStatus
        : recordStatus;
    final recordSource = record?.details['source_reference']?.trim();
    final sourceReference = recordSource == null || recordSource.isEmpty
        ? destination.sourceReference
        : recordSource;
    final verified = verificationStatus == 'Terverifikasi';
    if (verified) return const SizedBox.shrink();
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: verified ? const Color(0xFFE8F5E9) : const Color(0xFFFFF4D6),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: verified ? const Color(0xFF9CC9A2) : const Color(0xFFE7C96B),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                verified ? Icons.verified_outlined : Icons.info_outline,
                color:
                    verified ? Colors.green.shade800 : const Color(0xFF805B00),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Status verifikasi: ${verificationStatus}',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: verified
                        ? Colors.green.shade800
                        : const Color(0xFF805B00),
                  ),
                ),
              ),
            ],
          ),
          if (sourceReference.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              'Sumber / referensi',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
            ),
            const SizedBox(height: 4),
            SelectableText(sourceReference),
          ],
        ],
      ),
    );
  }

  Widget _culturalRecordSection(CulturalRecord record,
      {required bool isAdmin}) {
    final module = CulturalModule.fromId(record.moduleId);
    if (module == null) return const SizedBox.shrink();
    final details = module.fields
        .where((field) =>
            !(record.moduleId == 'cultural_heritage' &&
                field.key == 'history') &&
            (record.details[field.key] ?? '').trim().isNotEmpty)
        .toList();
    final needsVerification =
        record.details['verification_status'] == 'Perlu verifikasi';
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFDDE3EA)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Informasi ${module.title}',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (isAdmin)
                TextButton.icon(
                  onPressed: () => _editCulturalInfo(record),
                  icon: const Icon(Icons.edit_outlined, size: 18),
                  label: Text('Edit informasi'),
                ),
            ],
          ),
          if (needsVerification) ...[
            const SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.info_outline,
                  size: 18,
                  color: Color(0xFF805B00),
                ),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Entri ini belum diverifikasi. Periksa sumber dan inventaris resmi sebelum menggunakannya sebagai data faktual.',
                    style: TextStyle(
                      color: Color(0xFF805B00),
                      fontSize: 12,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
          ],
          if (record.description.trim().isNotEmpty &&
              record.description.trim() != _dest.description.trim()) ...[
            const SizedBox(height: 12),
            _culturalValue('Catatan katalog', record.description),
          ],
          for (final field in details)
            _culturalValue(
              field.label,
              isTranslatableCulturalField(field.key)
                  ? record.details[field.key]!
                  : record.details[field.key]!,
            ),
          if (record.moduleId != 'cultural_heritage')
            _culturalValue(
              'Status penetapan OPK',
              opkDesignationStatusLabel(
                (record.details['designation_status'] ?? '').trim(),
              ),
            ),
        ],
      ),
    );
  }

  Widget _culturalValue(String label, String value) => Padding(
        padding: const EdgeInsets.only(top: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 4),
            SelectableText(
              value,
              style: const TextStyle(fontSize: 13, height: 1.4),
            ),
          ],
        ),
      );

  bool _requireLogin() {
    final appState = context.read<AppState>();
    if (appState.user != null) return true;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: const Text(
              'Silakan masuk atau daftar untuk menggunakan fitur ini.'),
          action: SnackBarAction(
            label: 'Masuk',
            onPressed: () {
              Navigator.of(context)
                  .push(MaterialPageRoute(builder: (_) => const LoginScreen()));
            },
          ),
        ),
      );
    return false;
  }

  Future<void> _showLocation() async {
    if (_dest.latitude == null || _dest.longitude == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Koordinat lokasi belum tersedia.')),
      );
      return;
    }
    if (!_requireLogin()) return;
    if (!mounted) return;
    final d = _dest;
    final confirmed = await showConfirmationDialog(
      context: context,
      title: 'Buka Google Maps?',
      message: 'Lihat lokasi ${d.name} di Google Maps?',
    );
    if (!confirmed || !mounted) return;

    final opened = await launchUrl(
      googleMapsLocationUri(d),
      mode:
          kIsWeb ? LaunchMode.platformDefault : LaunchMode.externalApplication,
      webOnlyWindowName: '_blank',
    );
    if (!opened && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Google Maps tidak dapat dibuka.')),
      );
    }
  }

  Widget _media(Destination d) {
    final youtubeId = _youtubeVideoId(d.videoUrl);
    if (youtubeId != null) {
      if (kIsWeb) {
        final controller = _youtubeWebController;
        return controller == null
            ? const SizedBox(
                height: 201,
                child: Center(child: CircularProgressIndicator()),
              )
            : ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: _PersistentWebView(controller: controller),
              );
      }
      final controller = _youtubePlayer;
      return controller == null
          ? const SizedBox(
              height: 201,
              child: Center(child: CircularProgressIndicator()),
            )
          : YoutubePlayer(
              controller: controller,
              aspectRatio: 16 / 9,
              keepAlive: true,
            );
    }

    final c = _video;
    if (_hasVideo && c != null && c.value.isInitialized) {
      return Column(
        children: [
          Stack(
            alignment: Alignment.center,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: AspectRatio(
                  aspectRatio: c.value.aspectRatio,
                  child: VideoPlayer(c),
                ),
              ),
              GestureDetector(
                onTap: _toggleVideo,
                child: AnimatedOpacity(
                  opacity: c.value.isPlaying ? 0 : 1,
                  duration: const Duration(milliseconds: 200),
                  child: Container(
                    width: 56,
                    height: 56,
                    decoration: const BoxDecoration(
                        color: Colors.black54, shape: BoxShape.circle),
                    child: const Icon(Icons.play_arrow,
                        color: Colors.white, size: 36),
                  ),
                ),
              ),
            ],
          ),
          VideoProgressIndicator(
            c,
            allowScrubbing: true,
            colors: const VideoProgressColors(playedColor: AppColors.green),
          ),
        ],
      );
    }
    final gallery = _culturalRecord?.imageUrls ?? const <String>[];
    if (gallery.isNotEmpty) {
      return Column(
        children: [
          SizedBox(
            height: 201,
            child: PageView.builder(
              controller: _galleryController,
              itemCount: gallery.length,
              onPageChanged: (index) => setState(() => _galleryIndex = index),
              itemBuilder: (context, index) => DestinationImage(
                url: gallery[index],
                fallbackAsset: d.imageAsset,
                height: 201,
                width: double.infinity,
                radius: 4,
              ),
            ),
          ),
          if (gallery.length > 1)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var index = 0; index < gallery.length; index++)
                    Semantics(
                      button: true,
                      label: 'Tampilkan foto ${index + 1}',
                      child: InkWell(
                        onTap: () => _galleryController.animateToPage(
                          index,
                          duration: const Duration(milliseconds: 250),
                          curve: Curves.easeOut,
                        ),
                        borderRadius: BorderRadius.circular(8),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          width: index == _galleryIndex ? 18 : 7,
                          height: 7,
                          margin: const EdgeInsets.symmetric(horizontal: 3),
                          decoration: BoxDecoration(
                            color: index == _galleryIndex
                                ? AppColors.green
                                : const Color(0xFFB8C4B3),
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
        ],
      );
    }
    return Hero(
      tag: 'destination-image-${d.id}',
      child: DestinationImage(
        url: d.imageUrl,
        fallbackAsset: d.imageAsset,
        height: 201,
        width: double.infinity,
        radius: 4,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final d = _dest;

    return Scaffold(
      appBar: SiteNavigationHeader(title: d.name),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(21, 20, 21, 24),
        children: [
          _media(d),
          _verificationSection(d, record: _culturalRecord),
          const SizedBox(height: 4),
          Row(
            children: [
              GestureDetector(
                onTap: _showLocation,
                child: Row(
                  children: const [
                    Icon(Icons.location_on, size: 22),
                    SizedBox(width: 2),
                    Text('lihat lokasi',
                        style: TextStyle(
                            fontSize: 14, fontWeight: FontWeight.w600)),
                  ],
                ),
              ),
              const Spacer(),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.visibility_outlined, size: 22),
                  const SizedBox(width: 5),
                  Text(
                    '${d.viewCount}',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 20),
          if (d.description.trim().isNotEmpty)
            _textSection('Deskripsi', d.description),
          if (d.history.trim().isNotEmpty)
            _textSection('Cerita / Sejarah', d.history),
          if (_culturalRecord case final record?)
            _culturalRecordSection(record, isAdmin: state.isContentAdmin),
          DestinationRatingSection(destination: d),
          const CopyrightFooter(),
        ],
      ),
    );
  }
}

class _PersistentWebView extends StatefulWidget {
  const _PersistentWebView({required this.controller});

  final WebViewController controller;

  @override
  State<_PersistentWebView> createState() => _PersistentWebViewState();
}

class _PersistentWebViewState extends State<_PersistentWebView>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return AspectRatio(
      aspectRatio: 16 / 9,
      child: WebViewWidget(controller: widget.controller),
    );
  }
}
