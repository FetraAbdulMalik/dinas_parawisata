import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../models/cultural_record.dart';
import '../models/destination.dart';
import '../providers/app_state.dart';
import '../theme.dart';
import '../utils/confirmation_dialog.dart';
import '../utils/cultural_category_icons.dart';
import '../utils/google_maps_route.dart';
import '../widgets/copyright_footer.dart';
import '../widgets/destination_card.dart';
import '../widgets/maplibre_3d_web_stub.dart'
    if (dart.library.html) '../widgets/maplibre_3d_web.dart';
import 'package:pointer_interceptor/pointer_interceptor.dart';
import 'home_screen.dart';

String? mapOpkCategoryForDestination(
  Destination destination,
  CulturalRecord? record,
) {
  final recordCategory = record?.details['opk_category']?.trim();
  if (recordCategory != null &&
      _MapScreenState._opkCategories.contains(recordCategory)) {
    return recordCategory;
  }
  if (record?.moduleId == 'manuscripts') return 'Manuskrip';
  final editorCategory = canonicalDestinationEditorCategory(
    destination.category,
  );
  return editorCategory != null &&
          _MapScreenState._opkCategories.contains(editorCategory)
      ? editorCategory
      : null;
}

class MapScreen extends StatefulWidget {
  final bool isActive;
  final bool isInteractive;

  const MapScreen({
    super.key,
    this.isActive = true,
    this.isInteractive = true,
  });

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  static const double _collapsedSheetSize = 0.34;
  static const String _allGroupId = 'all';
  static const String _heritageGroupId = 'cultural_heritage';
  static const List<String> _heritageClassifications = [
    'Belum diklasifikasikan',
    ...culturalHeritageClassifications,
  ];
  static const List<String> _heritageStatuses =
      culturalHeritageDesignationStatuses;
  static const List<String> _opkCategories = [
    'Tradisi Lisan',
    'Manuskrip',
    'Adat Istiadat',
    'Ritus',
    'Pengetahuan Tradisional',
    'Teknologi Tradisional',
    'Seni',
    'Bahasa',
    'Permainan Rakyat',
    'Olahraga Tradisional',
  ];
  static const List<String> _opkStatuses = ['OPK', 'Ditetapkan WBTB'];

  final DraggableScrollableController _sheetController =
      DraggableScrollableController();
  WebViewController? _webViewController;
  AppState? _observedAppState;
  int? _selectedId;
  String _selectedGroupId = _heritageGroupId;
  String? _selectedHeritageClass;
  String? _selectedOpkCategory;
  String? _selectedStatus;
  int? _lastFocusedCreatedDestinationId;
  int? _lastObservedCreatedDestinationId;
  String? _lastSearchFocusKey;
  String? _lastObservedQuery;
  Timer? _syncDebounce;
  bool _isMapStyleReady = false;
  bool _isConfirmationOpen = false;
  bool _isDropdownOpen = false;
  final String _webMapChannel =
      'guriang-map-${DateTime.now().microsecondsSinceEpoch}';

  @override
  void initState() {
    super.initState();
    _initWebController();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final state = context.read<AppState>();
    if (identical(state, _observedAppState)) return;
    _observedAppState?.removeListener(_handleAppStateChanged);
    _observedAppState = state;
    _lastObservedQuery = state.query.trim();
    _lastObservedCreatedDestinationId = state.lastCreatedDestinationId;
    _lastFocusedCreatedDestinationId = state.lastCreatedDestinationId;
    state.addListener(_handleAppStateChanged);
  }

  @override
  void dispose() {
    _observedAppState?.removeListener(_handleAppStateChanged);
    _syncDebounce?.cancel();
    _sheetController.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant MapScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isActive && !oldWidget.isActive) {
      if (kIsWeb) {
        setState(() {});
      } else {
        unawaited(_sync3DMap(forceFocus: true));
      }
    }
  }

  void _handleAppStateChanged() {
    final state = _observedAppState;
    if (state == null || !mounted) return;

    final query = state.query.trim();
    if (query != _lastObservedQuery) {
      _lastObservedQuery = query;
      _selectedId = null;
      _lastSearchFocusKey = null;
    }

    final createdId = state.lastCreatedDestinationId;
    final isNewlyCreated =
        createdId != null && createdId != _lastObservedCreatedDestinationId;
    _lastObservedCreatedDestinationId = createdId;
    if (isNewlyCreated &&
        state.allDestinations
            .any((destination) => destination.id == createdId)) {
      setState(() => _selectedId = createdId);
      if (kIsWeb) {
        _lastFocusedCreatedDestinationId = createdId;
      } else if (_isMapStyleReady && _webViewController != null) {
        unawaited(_sync3DMap());
      }
      return;
    }

    if (_isMapStyleReady && _webViewController != null) {
      _syncDebounce?.cancel();
      _syncDebounce = Timer(const Duration(milliseconds: 600), () {
        if (mounted) unawaited(_sync3DMap());
      });
    }
  }

  Future<void> _toggleSheet() async {
    if (!_sheetController.isAttached) return;
    final isExpanded = _sheetController.size > 0.35;
    await _sheetController.animateTo(
      isExpanded ? _collapsedSheetSize : 0.65,
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,
    );
  }

  void _initWebController() {
    if (kIsWeb) return;
    _webViewController = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(const Color(0x00000000))
      ..addJavaScriptChannel(
        'MapBridge',
        onMessageReceived: (message) {
          final id = int.tryParse(message.message);
          if (id == null) return;
          final destinations = context.read<AppState>().allDestinations;
          for (final destination in destinations) {
            if (destination.id == id) {
              _openDirections(destination);
              return;
            }
          }
        },
      )
      ..addJavaScriptChannel(
        'MapReady',
        onMessageReceived: (message) {
          if (message.message != 'ready' || _isMapStyleReady) return;
          setState(() => _isMapStyleReady = true);
          unawaited(_sync3DMap());
        },
      )
      ..loadHtmlString(_buildCesium3DHtml());
  }

  Future<void> _sync3DMap({bool forceFocus = false}) async {
    if (!_isMapStyleReady || _webViewController == null) return;
    final state = context.read<AppState>();
    final query = state.query.trim();
    final destinations = _destinationsForSelectedGroup(state);
    final target = _mapFocusTarget(state, destinations);
    final dests = _mapDestinations(
      _destinationsForMap(destinations, target),
      selectedId: target?.id,
    );

    final jsonStr = jsonEncode(dests);
    await _webViewController!.runJavaScript('updateDestinations($jsonStr);');

    if (query.isNotEmpty) {
      if (target == null) return;
      final focusKey = '$query:${target.id}';
      if (!forceFocus && focusKey == _lastSearchFocusKey) return;
      await _webViewController!.runJavaScript(
        'focusDestination(${target.latitude!}, ${target.longitude!});',
      );
      _lastSearchFocusKey = focusKey;
      return;
    }

    _lastSearchFocusKey = null;
    final createdId = state.lastCreatedDestinationId;
    if (createdId != null && createdId != _lastFocusedCreatedDestinationId) {
      Destination? created;
      for (final destination in state.allDestinations) {
        if (destination.id == createdId) {
          created = destination;
          break;
        }
      }
      final latitude = created?.latitude;
      final longitude = created?.longitude;
      if (latitude != null && longitude != null) {
        await _webViewController!.runJavaScript(
          'focusDestination($latitude, $longitude);',
        );
        _lastFocusedCreatedDestinationId = createdId;
        return;
      }
    }
  }

  void _select(Destination d) {
    setState(() => _selectedId = d.id);
    if (context.read<AppState>().query.trim().isNotEmpty) {
      _lastSearchFocusKey = '${context.read<AppState>().query.trim()}:${d.id}';
    }
    if (d.latitude != null && d.longitude != null) {
      _webViewController?.runJavaScript(
        'focusDestination(${d.latitude}, ${d.longitude});',
      );
    }
  }

  Destination? _mapFocusTarget(AppState state, List<Destination> destinations) {
    final query = state.query.trim().toLowerCase();
    if (query.isNotEmpty) {
      for (final destination in destinations) {
        if (_hasCoordinates(destination) &&
            destination.name.trim().toLowerCase() == query) {
          return destination;
        }
      }
      for (final destination in destinations) {
        final name = destination.name.trim().toLowerCase();
        if (_hasCoordinates(destination) && name.startsWith(query)) {
          return destination;
        }
      }
      for (final destination in destinations) {
        if (_hasCoordinates(destination) &&
            destination.name.trim().toLowerCase().contains(query)) {
          return destination;
        }
      }
      for (final destination in destinations) {
        if (_hasCoordinates(destination) &&
            destination.location.trim().toLowerCase().contains(query)) {
          return destination;
        }
      }
      final mappable = destinations.where(_hasCoordinates).toList();
      return mappable.isEmpty ? null : mappable.first;
    }
    for (final destination in destinations) {
      if (destination.id == _selectedId && _hasCoordinates(destination)) {
        return destination;
      }
    }
    return null;
  }

  List<Destination> _destinationsForSelectedGroup(AppState state) {
    final query = state.query.trim().toLowerCase();
    return state.allDestinations.where((destination) {
      final category =
          canonicalCulturalDestinationCategory(destination.category);
      if (category == null) return false;
      final isHeritage = category == 'Cagar Budaya';
      if (_selectedGroupId != _allGroupId &&
          isHeritage != (_selectedGroupId == _heritageGroupId)) {
        return false;
      }
      if (query.isNotEmpty &&
          !destination.name.toLowerCase().contains(query) &&
          !destination.location.toLowerCase().contains(query) &&
          !destination.description.toLowerCase().contains(query) &&
          !destination.history.toLowerCase().contains(query)) {
        return false;
      }

      final record = _recordForDestination(state, destination);
      if (isHeritage) {
        final heritageClass = record?.details['heritage_class']?.trim();
        final storedHeritageClass =
            heritageClass == null || heritageClass.isEmpty
                ? destination.heritageClass.trim()
                : heritageClass;
        final selectedClass = storedHeritageClass.isEmpty
            ? 'Belum diklasifikasikan'
            : storedHeritageClass;
        final recordStatus = record?.details['designation_status']?.trim();
        final status = _normalizedHeritageStatus(
          recordStatus == null || recordStatus.isEmpty
              ? destination.designationStatus
              : recordStatus,
        );
        return (_selectedHeritageClass == null ||
                selectedClass == _selectedHeritageClass) &&
            (_selectedStatus == null || status == _selectedStatus);
      }

      final opkCategory = _opkCategoryFor(destination, record);
      final opkStatus = _opkStatusFor(destination, record);
      return (_selectedOpkCategory == null ||
              opkCategory == _selectedOpkCategory) &&
          (_selectedStatus == null || opkStatus == _selectedStatus);
    }).toList(growable: false);
  }

  CulturalRecord? _recordForDestination(
    AppState state,
    Destination destination,
  ) {
    final normalizedName = destination.name.trim().toLowerCase();
    for (final record in state.culturalRecords) {
      if (record.title.trim().toLowerCase() == normalizedName) return record;
    }
    return null;
  }

  String _normalizedHeritageStatus(String status) =>
      normalizeCulturalHeritageDesignationStatus(status) ?? status.trim();

  String? _opkCategoryFor(
    Destination destination,
    CulturalRecord? record,
  ) =>
      mapOpkCategoryForDestination(destination, record);

  String _opkStatusFor(Destination destination, CulturalRecord? record) {
    final designationStatus = record?.details['designation_status']?.trim();
    if (designationStatus != null && designationStatus.isNotEmpty) {
      return opkDesignationStatusLabel(designationStatus);
    }
    final wbtbStatus = record?.details['wbtb_status'];
    if (wbtbStatus == 'Ditetapkan WBTB' ||
        wbtbStatus == 'Ditetapkan sebagai WBTB Indonesia') {
      return 'Ditetapkan WBTB';
    }
    final destinationStatus = destination.designationStatus.trim();
    return destinationStatus.isEmpty
        ? 'OPK'
        : opkDesignationStatusLabel(destinationStatus);
  }

  void _selectFilter(VoidCallback update) {
    setState(update);
    if (!kIsWeb) unawaited(_sync3DMap());
  }

  List<Destination> _destinationsForMap(
    List<Destination> destinations,
    Destination? target,
  ) {
    final mappable = destinations.where(_hasCoordinates).toList();
    if (target == null ||
        mappable.any((destination) => destination.id == target.id)) {
      return mappable;
    }
    return [...mappable, if (_hasCoordinates(target)) target];
  }

  bool _hasCoordinates(Destination destination) {
    final latitude = destination.latitude;
    final longitude = destination.longitude;
    return latitude != null &&
        longitude != null &&
        latitude.isFinite &&
        longitude.isFinite &&
        latitude >= -90 &&
        latitude <= 90 &&
        longitude >= -180 &&
        longitude <= 180;
  }

  Future<void> _openDirections(Destination destination) async {
    if (!_hasCoordinates(destination)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Koordinat lokasi belum tersedia.')),
      );
      return;
    }
    setState(() => _isConfirmationOpen = true);
    final confirmed = await showConfirmationDialog(
      context: context,
      title: 'Buka Google Maps?',
      message: 'Buka rute ke ${destination.name} di Google Maps?',
    );
    if (mounted) {
      setState(() => _isConfirmationOpen = false);
    }
    if (!confirmed || !mounted) return;

    final uri = googleMapsDirectionsUri(destination);
    final opened = await launchUrl(
      uri,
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

  void _onWebMapMessage(int id) {
    final destinations = context.read<AppState>().allDestinations;
    for (final destination in destinations) {
      if (destination.id == id) {
        _openDirections(destination);
        return;
      }
    }
  }

  bool _isCultureCategory(String category) =>
      isCulturalDestinationCategory(category);

  List<Map<String, Object>> _mapDestinations(
    List<Destination> destinations, {
    int? selectedId,
  }) =>
      destinations
          .where((destination) => _hasCoordinates(destination))
          .map((d) => {
                'id': d.id,
                'name': d.name,
                'category': d.category,
                'lat': d.latitude!,
                'lng': d.longitude!,
                'isCulture': _isCultureCategory(d.category),
                'marker': culturalCategoryMarker(d.category),
                'markerColor':
                    '#${culturalCategoryColor(d.category).toARGB32().toRadixString(16).substring(2)}',
                'isSelected': d.id == selectedId,
              })
          .toList();

  String _buildCesium3DHtml({
    String? webChannel,
    List<Map<String, Object>> initialDestinations = const [],
  }) {
    final channel = webChannel ?? '';
    final initialDestinationsJson =
        jsonEncode(initialDestinations).replaceAll('<', r'\u003C');
    return '''
<!DOCTYPE html>
<html lang="id">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0, maximum-scale=1.0, user-scalable=no">
  <title>SILOKA GARUT 3D Map</title>
  <script src="https://unpkg.com/maplibre-gl@3.6.2/dist/maplibre-gl.js"></script>
  <link href="https://unpkg.com/maplibre-gl@3.6.2/dist/maplibre-gl.css" rel="stylesheet" />
  <style>
    body, html { margin: 0; padding: 0; width: 100%; height: 100%; overflow: hidden; background: #0b1329; font-family: sans-serif; }
    #map { width: 100%; height: 100%; }
    .destination-marker {
      display: flex;
      flex-direction: column;
      align-items: center;
      cursor: pointer;
    }
    .destination-label {
      max-width: 180px;
      margin-bottom: 3px;
      padding: 4px 8px;
      overflow: hidden;
      border: 1px solid rgba(255, 255, 255, 0.9);
      border-radius: 6px;
      background: rgba(15, 23, 42, 0.92);
      box-shadow: 0 2px 8px rgba(0, 0, 0, 0.45);
      color: white;
      font-size: 11px;
      font-weight: 700;
      line-height: 1.3;
      text-align: center;
      text-overflow: ellipsis;
      white-space: nowrap;
      pointer-events: none;
    }
    .custom-marker {
      color: white;
      border-radius: 50%;
      width: 30px;
      height: 30px;
      display: flex;
      align-items: center;
      justify-content: center;
      box-shadow: 0 4px 10px rgba(0,0,0,0.5);
      border: 1px solid white;
      font-size: 15px;
      cursor: pointer;
      transition: transform 0.2s;
    }
    .destination-marker-pin { background: #1b5e20; }
    .culture-marker { background: #7b1fa2; }
    .destination-marker:hover .custom-marker {
      transform: scale(1.3);
      background: #e53935;
    }
    .destination-marker.is-selected .custom-marker {
      width: 42px;
      height: 42px;
      border: 3px solid #ffca28;
      background: #e53935;
      box-shadow: 0 0 0 8px rgba(255, 202, 40, 0.35), 0 4px 14px rgba(0,0,0,0.55);
      font-size: 20px;
    }
    .destination-marker.is-selected .destination-label {
      background: #e53935;
      font-size: 13px;
    }
    .badge-3d {
      position: absolute;
      top: 10px;
      left: 10px;
      background: rgba(15, 23, 42, 0.75);
      backdrop-filter: blur(8px);
      color: #4ade80;
      padding: 6px 12px;
      border-radius: 20px;
      font-size: 11px;
      font-weight: bold;
      letter-spacing: 0.5px;
      border: 1px solid rgba(74, 222, 128, 0.3);
      pointer-events: none;
      z-index: 10;
    }
  </style>
</head>
<body>
  <div class="badge-3d">🌐 TERRAIN + BANGUNAN 3D • GARUT</div>
  <div id="map"></div>

  <script>
    const map = new maplibregl.Map({
      container: 'map',
      customAttribution:
        '<a href="https://github.com/opengeos" target="_blank" rel="noopener noreferrer">OpenGeo (referensi GeoLibre)</a>',
      style: {
        version: 8,
        sources: {
          'osm-tiles': {
            type: 'raster',
            tiles: ['https://tile.openstreetmap.org/{z}/{x}/{y}.png'],
            tileSize: 256,
            attribution: '© OpenStreetMap contributors'
          },
          'buildingSource': {
            type: 'vector',
            url: 'https://tiles.openfreemap.org/planet'
          },
          'terrainSource': {
            type: 'raster-dem',
            tiles: ['https://s3.amazonaws.com/elevation-tiles-prod/terrarium/{z}/{x}/{y}.png'],
            encoding: 'terrarium',
            tileSize: 256,
            maxzoom: 15
          }
        },
        layers: [
          {
            id: 'osm-layer',
            type: 'raster',
            source: 'osm-tiles',
            minzoom: 0,
            maxzoom: 19
          },
          {
            id: '3d-buildings',
            type: 'fill-extrusion',
            source: 'buildingSource',
            'source-layer': 'building',
            minzoom: 14,
            filter: ['!', ['has', 'hide_3d']],
            paint: {
              'fill-extrusion-color': '#d7c7ad',
              'fill-extrusion-height': [
                'to-number',
                ['get', 'render_height'],
                8
              ],
              'fill-extrusion-base': [
                'to-number',
                ['get', 'render_min_height'],
                0
              ],
              'fill-extrusion-opacity': 0.88,
              'fill-extrusion-vertical-gradient': true
            }
          }
        ],
        terrain: {
          source: 'terrainSource',
          exaggeration: 1.8
        },
        sky: {
          'sky-color': '#199EF3',
          'sky-horizon-blend': 0.5,
          'horizon-color': '#ffffff',
          'horizon-fog-blend': 0.5,
          'fog-color': '#0000ff',
          'fog-ground-blend': 0.5
        }
      },
      center: [107.85, -7.2],
      zoom: 10.2,
      pitch: 58,
      bearing: -15,
      maxPitch: 85
    });

    let currentMarkers = [];
    let pendingFocus = null;
    let mapLoaded = false;
    function updateDestinations(dests) {
      currentMarkers.forEach(m => m.remove());
      currentMarkers = [];

      dests.forEach(d => {
        const el = document.createElement('div');
        el.className = 'destination-marker' + (d.isSelected ? ' is-selected' : '');

        const label = document.createElement('div');
        label.className = 'destination-label';
        label.textContent = d.name;
        el.appendChild(label);

        const pin = document.createElement('div');
        pin.className = 'custom-marker ' +
          (d.isCulture ? 'culture-marker' : 'destination-marker-pin');
        pin.style.backgroundColor = d.markerColor;
        pin.textContent = d.marker || (d.isCulture ? '🏛️' : '📍');
        pin.title = d.category || (d.isCulture ? 'Budaya' : 'Destinasi');
        el.appendChild(pin);

        function triggerOpenDirections(id) {
          if (window.MapBridge) {
            MapBridge.postMessage(String(id));
          }
          const msg = JSON.stringify({channel: '$channel', kind: 'destination', id: id});
          try { window.parent.postMessage(msg, '*'); } catch(_) {}
        }

        el.onclick = (e) => {
          e.stopPropagation();
          triggerOpenDirections(d.id);
        };

        const marker = new maplibregl.Marker({ element: el, anchor: 'bottom' })
          .setLngLat([d.lng, d.lat])
          .addTo(map);

        currentMarkers.push(marker);
      });
    }

    function focusDestination(lat, lng, focusKey) {
      if (!Number.isFinite(lat) || !Number.isFinite(lng)) return;
      if (!mapLoaded) {
        pendingFocus = { latitude: lat, longitude: lng, focusKey };
        return false;
      }
      pendingFocus = null;
      map.stop();
      map.resize();
      map.flyTo({
        center: [lng, lat],
        zoom: 16.5,
        pitch: 58,
        bearing: -15,
        curve: 1.9,
        offset: [0, -map.getContainer().clientHeight * 0.12],
        duration: 3200,
        easing: t => t * (2 - t),
        essential: true
      });
      window.lastFocusKey = focusKey;
      window.parent.postMessage(
        JSON.stringify({
          channel: webChannel,
          kind: 'stateApplied',
          focusKey
        }),
        '*'
      );
      return true;
    }

    map.on('load', () => {
      mapLoaded = true;
      if (pendingFocus) {
        const focus = pendingFocus;
        focusDestination(focus.latitude, focus.longitude, focus.focusKey);
      }
      if (window.MapReady) MapReady.postMessage('ready');
    });

    const webChannel = '$channel';
    const initialDestinations = $initialDestinationsJson;
    new ResizeObserver(() => map.resize()).observe(document.getElementById('map'));
    if (webChannel) {
      map.on('load', () => {
        updateDestinations(initialDestinations);
        window.parent.postMessage(
          JSON.stringify({channel: webChannel, kind: 'ready'}),
          '*'
        );
      });
      window.addEventListener('message', event => {
        if (event.source !== window.parent ||
            typeof event.data !== 'string') return;
        let message;
        try {
          message = JSON.parse(event.data);
        } catch (_) {
          return;
        }
        if (message.channel !== webChannel) return;
        if (message.kind === 'state') {
          const stateKey = JSON.stringify(message);
          if (stateKey !== window.lastAppliedState) {
            window.lastAppliedState = stateKey;
            updateDestinations(message.destinations);
          }
          if (message.latitude != null && message.longitude != null &&
              message.focusKey !== window.lastFocusKey) {
            map.stop();
            map.resize();
            if (!focusDestination(
                message.latitude, message.longitude, message.focusKey)) {
              return;
            }
          }
          window.parent.postMessage(
            JSON.stringify({
              channel: webChannel,
              kind: 'stateApplied',
              focusKey: message.focusKey
            }),
            '*'
          );
        }
      });
    }
  </script>
</body>
</html>
''';
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final list = _destinationsForSelectedGroup(state);
    final focusTarget = _mapFocusTarget(state, list);
    final mapDestinations = _destinationsForMap(list, focusTarget);

    return Stack(
      children: [
        Positioned.fill(
          child: kIsWeb
              ? IgnorePointer(
                  ignoring: _isConfirmationOpen ||
                      _isDropdownOpen ||
                      !widget.isInteractive,
                  child: MapLibre3DWebView(
                    key: ValueKey(_webMapChannel),
                    channel: _webMapChannel,
                    destinations: _mapDestinations(
                      mapDestinations,
                      selectedId: focusTarget?.id,
                    ),
                    html: _buildCesium3DHtml(
                      webChannel: _webMapChannel,
                      initialDestinations: _mapDestinations(
                        mapDestinations,
                        selectedId: focusTarget?.id,
                      ),
                    ),
                    selectedLatitude: focusTarget?.latitude,
                    selectedLongitude: focusTarget?.longitude,
                    focusKey:
                        '${state.query.trim()}:${focusTarget?.id}:${widget.isActive}',
                    onDestinationTap: _onWebMapMessage,
                    isInteractive: !_isConfirmationOpen &&
                        !_isDropdownOpen &&
                        widget.isInteractive,
                  ),
                )
              : _webViewController != null
                  ? IgnorePointer(
                      ignoring: _isConfirmationOpen ||
                          _isDropdownOpen ||
                          !widget.isInteractive,
                      child: WebViewWidget(controller: _webViewController!),
                    )
                  : const Center(child: CircularProgressIndicator()),
        ),
        if (mapDestinations.isEmpty)
          Positioned(
            top: 56,
            left: 12,
            child: Material(
              color: Colors.white.withValues(alpha: 0.95),
              borderRadius: BorderRadius.circular(12),
              elevation: 3,
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                child: Text(
                  'Belum ada lokasi berkoordinat pada filter ini.',
                  style: TextStyle(fontSize: 12, color: AppColors.text),
                ),
              ),
            ),
          ),
        Positioned(
          top: 8,
          right: 12,
          child: Material(
            color: Colors.white.withValues(alpha: 0.95),
            borderRadius: BorderRadius.circular(20),
            elevation: 4,
            child: const Padding(
              padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.public, size: 16, color: AppColors.green),
                  SizedBox(width: 5),
                  Text(
                    'PETA 3D + BANGUNAN',
                    style: TextStyle(
                      color: AppColors.green,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        DraggableScrollableSheet(
          controller: _sheetController,
          initialChildSize: _collapsedSheetSize,
          minChildSize: 0.18,
          maxChildSize: 0.75,
          snap: true,
          snapSizes: const [_collapsedSheetSize, 0.75],
          builder: (context, scrollController) => PointerInterceptor(
            child: Material(
              color: Colors.white,
              elevation: 5,
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(16)),
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  InkWell(
                    onTap: _toggleSheet,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                          vertical: 8, horizontal: 16),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            width: 44,
                            height: 5,
                            decoration: BoxDecoration(
                              color: Colors.grey.shade400,
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Icon(
                            _sheetController.isAttached &&
                                    _sheetController.size > 0.35
                                ? Icons.keyboard_arrow_down
                                : Icons.keyboard_arrow_up,
                            size: 20,
                            color: Colors.grey.shade600,
                          ),
                        ],
                      ),
                    ),
                  ),
                  Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 1200),
                      child: SizedBox(
                        width: double.infinity,
                        child: Padding(
                          padding: EdgeInsets.fromLTRB(18, 8, 18, 12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Jelajahi Peta Budaya',
                                style: const TextStyle(
                                  color: AppColors.green,
                                  fontSize: 19,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              SizedBox(height: 3),
                              Text(
                                'Temukan warisan budaya Garut di sekitar Anda.',
                                style: const TextStyle(
                                  color: AppColors.muted,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 1200),
                      child: SizedBox(
                        height: 42,
                        width: double.infinity,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.symmetric(horizontal: 18),
                          itemCount: 3,
                          separatorBuilder: (_, __) => const SizedBox(width: 8),
                          itemBuilder: (context, index) {
                            final String groupId;
                            final String title;
                            if (index == 0) {
                              groupId = _allGroupId;
                              title = 'Semua Kategori';
                            } else if (index == 1) {
                              groupId = _heritageGroupId;
                              title = 'Objek Diduga Cagar Budaya';
                            } else {
                              groupId = 'opk';
                              title = 'Objek Pemajuan Kebudayaan';
                            }
                            final selected = groupId == _selectedGroupId;
                            return ChoiceChip(
                              label: Text(title),
                              selected: selected,
                              showCheckmark: false,
                              selectedColor: AppColors.green,
                              backgroundColor: Colors.white,
                              labelStyle: TextStyle(
                                color: selected ? Colors.white : AppColors.text,
                                fontSize: 12,
                                fontWeight: selected
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                              ),
                              onSelected: (_) {
                                if (selected) return;
                                _selectFilter(() {
                                  _selectedGroupId = groupId;
                                  _selectedId = null;
                                  _lastSearchFocusKey = null;
                                  _selectedHeritageClass = null;
                                  _selectedOpkCategory = null;
                                  _selectedStatus = null;
                                });
                              },
                            );
                          },
                        ),
                      ),
                    ),
                  ),
                  Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 1200),
                      child: SizedBox(
                        width: double.infinity,
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(18, 8, 18, 4),
                          child: Wrap(
                            spacing: 10,
                            runSpacing: 8,
                            children: _selectedGroupId == _heritageGroupId
                                ? [
                                    _MapFilterDropdown(
                                      hint: 'Klasifikasi',
                                      value: _selectedHeritageClass,
                                      options: _heritageClassifications,
                                      onMenuStateChange: (isOpen) => setState(
                                          () => _isDropdownOpen = isOpen),
                                      onChanged: (value) => _selectFilter(
                                        () => _selectedHeritageClass = value,
                                      ),
                                    ),
                                    _MapFilterDropdown(
                                      hint: 'Status penetapan',
                                      value: _selectedStatus,
                                      options: _heritageStatuses,
                                      onMenuStateChange: (isOpen) => setState(
                                          () => _isDropdownOpen = isOpen),
                                      onChanged: (value) => _selectFilter(
                                        () => _selectedStatus = value,
                                      ),
                                    ),
                                  ]
                                : _selectedGroupId == 'opk'
                                    ? [
                                        _MapFilterDropdown(
                                          hint: 'Kategori OPK',
                                          value: _selectedOpkCategory,
                                          options: _opkCategories,
                                          onMenuStateChange: (isOpen) =>
                                              setState(() =>
                                                  _isDropdownOpen = isOpen),
                                          onChanged: (value) => _selectFilter(
                                            () => _selectedOpkCategory = value,
                                          ),
                                        ),
                                        _MapFilterDropdown(
                                          hint: 'Status penetapan OPK',
                                          value: _selectedStatus,
                                          options: _opkStatuses,
                                          onMenuStateChange: (isOpen) =>
                                              setState(() =>
                                                  _isDropdownOpen = isOpen),
                                          onChanged: (value) => _selectFilter(
                                            () => _selectedStatus = value,
                                          ),
                                        ),
                                      ]
                                    : [
                                        _MapFilterDropdown(
                                          hint: 'Klasifikasi CB',
                                          value: _selectedHeritageClass,
                                          options: _heritageClassifications,
                                          onMenuStateChange: (isOpen) =>
                                              setState(() =>
                                                  _isDropdownOpen = isOpen),
                                          onChanged: (value) => _selectFilter(
                                            () =>
                                                _selectedHeritageClass = value,
                                          ),
                                        ),
                                        _MapFilterDropdown(
                                          hint: 'Kategori OPK',
                                          value: _selectedOpkCategory,
                                          options: _opkCategories,
                                          onMenuStateChange: (isOpen) =>
                                              setState(() =>
                                                  _isDropdownOpen = isOpen),
                                          onChanged: (value) => _selectFilter(
                                            () => _selectedOpkCategory = value,
                                          ),
                                        ),
                                      ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Expanded(
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final contentWidth =
                            constraints.maxWidth.clamp(0.0, 1200.0).toDouble();
                        return ListView(
                          controller: scrollController,
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.only(bottom: 12),
                          children: [
                            for (final d in list)
                              Center(
                                child: SizedBox(
                                  width: contentWidth,
                                  child: DestinationCard(
                                    destination: d,
                                    showFavoriteButton: false,
                                    trailing: IconButton(
                                      tooltip: 'Buka rute di Google Maps',
                                      onPressed: () => _openDirections(d),
                                      icon: const Icon(Icons.directions,
                                          color: AppColors.green),
                                    ),
                                    onTap: () {
                                      openDetail(context, d);
                                      _select(d);
                                    },
                                  ),
                                ),
                              ),
                            if (list.isEmpty)
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 24,
                                  vertical: 28,
                                ),
                                child: Column(
                                  children: [
                                    Icon(
                                      Icons.map_outlined,
                                      size: 36,
                                      color: Colors.grey.shade500,
                                    ),
                                    const SizedBox(height: 8),
                                    const Text(
                                      'Tidak ada destinasi yang cocok.',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    const Text(
                                      'Coba ubah kategori atau hapus filter yang dipilih.',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        color: AppColors.muted,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            Center(
                              child: SizedBox(
                                width: contentWidth,
                                child: const CopyrightFooter(),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _MapFilterDropdown extends StatelessWidget {
  final String hint;
  final String? value;
  final List<String> options;
  final ValueChanged<String?> onChanged;
  final ValueChanged<bool>? onMenuStateChange;

  const _MapFilterDropdown({
    required this.hint,
    required this.value,
    required this.options,
    required this.onChanged,
    this.onMenuStateChange,
  });

  @override
  Widget build(BuildContext context) => PointerInterceptor(
        child: Theme(
          data: Theme.of(context).copyWith(
            hoverColor: Colors.transparent,
            splashColor: Colors.transparent,
            highlightColor: Colors.transparent,
          ),
          child: PopupMenuButton<String>(
            tooltip: hint,
            color: Colors.white,
            elevation: 8,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: const BorderSide(color: Color(0xFFE2E8F0)),
            ),
            constraints: const BoxConstraints(minWidth: 160, maxHeight: 320),
            onOpened: () => onMenuStateChange?.call(true),
            onCanceled: () => onMenuStateChange?.call(false),
            onSelected: (newValue) {
              onMenuStateChange?.call(false);
              onChanged(newValue.isEmpty ? null : newValue);
            },
            itemBuilder: (context) => [
              PopupMenuItem<String>(
                value: '',
                height: 38,
                child: PointerInterceptor(
                  child: SizedBox(
                    width: double.infinity,
                    child: Text(
                      'Semua $hint',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight:
                            value == null ? FontWeight.w700 : FontWeight.normal,
                        color: value == null ? AppColors.green : AppColors.text,
                      ),
                    ),
                  ),
                ),
              ),
              ...options.map(
                (option) => PopupMenuItem<String>(
                  value: option,
                  height: 38,
                  child: PointerInterceptor(
                    child: SizedBox(
                      width: double.infinity,
                      child: Text(
                        option,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: value == option
                              ? FontWeight.w700
                              : FontWeight.normal,
                          color: value == option
                              ? AppColors.green
                              : AppColors.text,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color:
                      value != null ? AppColors.green : const Color(0xFFD8DFE8),
                  width: value != null ? 1.4 : 1.0,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 160),
                    child: Text(
                      value ?? hint,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        color: value != null ? AppColors.green : AppColors.text,
                        fontWeight:
                            value != null ? FontWeight.w600 : FontWeight.normal,
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Icon(
                    Icons.arrow_drop_down,
                    size: 20,
                    color:
                        value != null ? AppColors.green : Colors.grey.shade600,
                  ),
                ],
              ),
            ),
          ),
        ),
      );
}
