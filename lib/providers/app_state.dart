import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../db/database_helper.dart';
import '../models/app_user.dart';
import '../models/cultural_record.dart';
import '../models/digital_book.dart';
import '../models/destination.dart';
import '../models/destination_review.dart';
import '../models/news_event.dart';
import '../services/supabase_service.dart';
import '../utils/password_policy.dart';

class RegistrationResult {
  const RegistrationResult.authenticated()
      : error = null,
        requiresEmailVerification = false;

  const RegistrationResult.emailVerificationRequired()
      : error = null,
        requiresEmailVerification = true;

  const RegistrationResult.failed(this.error)
      : requiresEmailVerification = false;

  final String? error;
  final bool requiresEmailVerification;
}

class AppState extends ChangeNotifier {
  final DatabaseHelper _db = DatabaseHelper.instance;
  final SupabaseService _supabase = SupabaseService.instance;

  bool ready = false;
  bool supabaseReady = false;
  bool isContentAdmin = false;
  String? serviceMessage;
  AppUser? user;
  List<Destination> _all = [];
  List<CulturalRecord> _culturalRecords = [];
  List<NewsEvent> _newsEvents = [];
  List<DigitalBook> _digitalBooks = [];
  Map<int, int> _destinationSearchCounts = {};
  Map<int, (double, int)> _destinationRatingStats = {};
  final Map<int, List<DestinationReview>> _destinationReviews = {};
  final Map<int, DestinationReview> _myDestinationReviews = {};
  final Set<int> _pendingFavoriteIds = {};
  Set<int> favoriteIds = {};
  String category = 'Semua';
  String? cultureType;
  String query = '';
  int? lastCreatedDestinationId;

  List<Destination> get allDestinations => _all;
  List<CulturalRecord> get culturalRecords =>
      List.unmodifiable(_culturalRecords);
  List<CulturalRecord> culturalRecordsFor(String moduleId) => _culturalRecords
      .where((record) => record.moduleId == moduleId)
      .toList(growable: false);
  List<NewsEvent> get newsEvents => List.unmodifiable(_newsEvents);
  List<DigitalBook> get digitalBooks => List.unmodifiable(_digitalBooks);
  List<Destination> get popularDestinations => _sortBySearchCount(_all);
  List<Destination> get destinations => _filter(popularDestinations);
  List<Destination> get favorites => _filter(_sortBySearchCount(
      _all.where((d) => favoriteIds.contains(d.id)).toList()));
  Future<int> recordDestinationView(int destinationId) async {
    final index =
        _all.indexWhere((destination) => destination.id == destinationId);
    if (index < 0) throw StateError('Destinasi tidak ditemukan.');

    final optimisticCount = _all[index].viewCount + 1;
    _all[index] = _all[index].copyWith(viewCount: optimisticCount);
    notifyListeners();

    if (!supabaseReady) return optimisticCount;
    try {
      final count = await _supabase.recordDestinationView(destinationId);
      _all[index] = _all[index].copyWith(viewCount: count);
      notifyListeners();
      return count;
    } on Exception catch (error) {
      serviceMessage = 'Jumlah pembuka destinasi belum sinkron: $error';
      notifyListeners();
      return optimisticCount;
    }
  }

  Future<int> recordNewsEventView(int newsEventId) async {
    final index = _newsEvents.indexWhere((item) => item.id == newsEventId);
    if (index < 0) throw StateError('Berita/event tidak ditemukan.');

    final optimisticCount = _newsEvents[index].viewCount + 1;
    _newsEvents[index] =
        _newsEvents[index].copyWith(viewCount: optimisticCount);
    notifyListeners();

    if (!supabaseReady) return optimisticCount;
    try {
      final count = await _supabase.recordNewsEventView(newsEventId);
      _newsEvents[index] = _newsEvents[index].copyWith(viewCount: count);
      notifyListeners();
      return count;
    } on Exception catch (error) {
      serviceMessage = 'Jumlah pembuka berita belum sinkron: $error';
      notifyListeners();
      return optimisticCount;
    }
  }

  bool get hasSearchStatistics =>
      _destinationSearchCounts.values.any((count) => count > 0);
  List<Destination> get mostSearchedDestinations => _sortBySearchCount(
        _all
            .where((destination) =>
                (_destinationSearchCounts[destination.id] ?? 0) > 0)
            .toList(),
      );
  int searchCountFor(int destinationId) =>
      _destinationSearchCounts[destinationId] ?? 0;
  Map<int, (double, int)> get destinationRatingStats =>
      Map.unmodifiable(_destinationRatingStats);
  (double, int) ratingFor(int destinationId) =>
      _destinationRatingStats[destinationId] ?? (0, 0);
  List<DestinationReview> reviewsFor(int destinationId) =>
      _destinationReviews[destinationId] ?? const [];
  DestinationReview? myReviewFor(int destinationId) =>
      _myDestinationReviews[destinationId];
  String? get currentAuthUserId => _supabase.currentUid;
  bool get canSubmitCloudReview =>
      supabaseReady && _supabase.currentUid != null;
  bool isFavoritePending(int destinationId) =>
      _pendingFavoriteIds.contains(destinationId);

  List<Destination> _sortBySearchCount(List<Destination> destinations) {
    final sorted = List<Destination>.of(destinations);
    sorted.sort((a, b) {
      final bySearchCount = (_destinationSearchCounts[b.id] ?? 0)
          .compareTo(_destinationSearchCounts[a.id] ?? 0);
      return bySearchCount != 0 ? bySearchCount : a.id.compareTo(b.id);
    });
    return sorted;
  }

  List<String> get categories {
    final available = _all.map((d) => d.category).toSet();
    final categories = available
        .where((category) => !isCulturalDestinationCategory(category))
        .toSet();
    if (available.any(isCulturalDestinationCategory)) categories.add('Budaya');
    return ['Semua', ...categories];
  }

  List<Destination> _filter(List<Destination> src) {
    final q = query.trim().toLowerCase();
    return src.where((d) {
      if (category == 'Budaya') {
        if (!isCulturalDestinationCategory(d.category)) return false;
        final selectedCultureCategory = cultureType == null
            ? null
            : canonicalCulturalDestinationCategory(cultureType!);
        if (selectedCultureCategory != null &&
            canonicalCulturalDestinationCategory(d.category) !=
                selectedCultureCategory) {
          return false;
        }
      } else if (category != 'Semua' && d.category != category) {
        return false;
      }
      if (q.isEmpty) return true;
      return d.name.toLowerCase().contains(q) ||
          d.location.toLowerCase().contains(q) ||
          d.description.toLowerCase().contains(q) ||
          d.history.toLowerCase().contains(q);
    }).toList();
  }

  Future<void> init() async {
    await _db.removeNatureDestinations();
    _culturalRecords = await _db.getCulturalRecords();
    _all = (await _db.getDestinations())
        .where((destination) =>
            isCulturalDestinationCategory(destination.category))
        .toList();
    supabaseReady = _supabase.initialized;
    if (supabaseReady) {
      try {
        _culturalRecords = await _supabase.getCulturalRecords();
        await _db.cacheCulturalRecords(_culturalRecords);
      } on PostgrestException catch (error) {
        serviceMessage =
            'Gagal memuat katalog budaya Supabase: ${error.message}';
      } on Exception catch (error) {
        serviceMessage = 'Gagal memuat katalog budaya Supabase: $error';
      }
    }

    if (supabaseReady) {
      try {
        _newsEvents = await _supabase.getNewsEvents();
      } on PostgrestException catch (error) {
        serviceMessage = 'Gagal memuat berita/event: ${error.message}';
      } on Exception catch (error) {
        serviceMessage = 'Gagal memuat berita/event: $error';
      }
    }

    if (supabaseReady) {
      try {
        _digitalBooks = await _supabase.getDigitalBooks();
      } on PostgrestException catch (error) {
        serviceMessage = 'Gagal memuat buku digital: ${error.message}';
      } on Exception catch (error) {
        serviceMessage = 'Gagal memuat buku digital: $error';
      }
    }

    if (supabaseReady) {
      try {
        final remoteDestinations = await _supabase.getDestinations();
        if (remoteDestinations.isNotEmpty) {
          final localImageAssets = {
            for (final destination in _all)
              if (destination.imageAsset.isNotEmpty)
                destination.name: destination.imageAsset,
          };
          _all = remoteDestinations
              .where((destination) =>
                  isCulturalDestinationCategory(destination.category))
              .map((destination) {
            var d = destination.imageAsset.isEmpty &&
                    localImageAssets.containsKey(destination.name)
                ? destination.copyWith(
                    imageAsset: localImageAssets[destination.name])
                : destination;
            final override = DatabaseHelper.activeCoordinates[d.name];
            if (override != null) {
              d = d.copyWith(latitude: override.$1, longitude: override.$2);
            }
            return d;
          }).toList();
          await _db.cacheDestinations(_all);
        }
      } on PostgrestException catch (error) {
        serviceMessage = 'Gagal memuat destinasi Supabase: ${error.message}';
      } on Exception catch (error) {
        serviceMessage = 'Gagal memuat destinasi Supabase: $error';
      }
    } else {
      serviceMessage = _supabase.initializationError;
    }

    if (supabaseReady) {
      try {
        _destinationSearchCounts = await _supabase.getDestinationSearchCounts();
      } on PostgrestException catch (error) {
        serviceMessage =
            'Gagal memuat jumlah pencarian destinasi: ${error.message}';
      } on Exception catch (error) {
        serviceMessage = 'Gagal memuat jumlah pencarian destinasi: $error';
      }
    }

    if (supabaseReady) {
      try {
        _destinationRatingStats = await _supabase.getDestinationRatingStats();
      } on PostgrestException catch (error) {
        serviceMessage = 'Gagal memuat rating destinasi: ${error.message}';
      } on Exception catch (error) {
        serviceMessage = 'Gagal memuat rating destinasi: $error';
      }
    }

    final prefs = await SharedPreferences.getInstance();
    final authUser = _supabase.currentUser;
    if (supabaseReady && authUser != null) {
      user = await _db.cacheSupabaseUser(
        authUid: authUser.id,
        name: _supabaseName(authUser),
        email: authUser.email ?? '',
        avatarUrl: _supabaseAvatarUrl(authUser),
      );
      await prefs.setInt('user_id', user!.id);
      await _loadFavoriteIds(user!);
      await _refreshAdminStatus();
    } else {
      final localId = prefs.getInt('user_id');
      if (localId != null) {
        user = await _db.getUserById(localId);
        if (user != null) await _loadFavoriteIds(user!);
      }
    }
    ready = true;
    notifyListeners();
  }

  String _supabaseName(User authUser) {
    final name = authUser.userMetadata?['full_name'];
    if (name is String && name.trim().isNotEmpty) return name.trim();
    return authUser.email?.split('@').first ?? 'Pengguna';
  }

  String? _supabaseAvatarUrl(User authUser) {
    final avatarUrl = authUser.userMetadata?['avatar_url'];
    return avatarUrl is String && avatarUrl.trim().isNotEmpty
        ? avatarUrl.trim()
        : null;
  }

  Future<void> _startSession(AppUser appUser) async {
    user = appUser;
    await _loadFavoriteIds(appUser);
    category = 'Semua';
    cultureType = null;
    query = '';
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('user_id', appUser.id);
    notifyListeners();
  }

  Future<void> _loadFavoriteIds(AppUser appUser) async {
    final localFavorites = await _db.getFavoriteIds(appUser.id);
    final authUid = appUser.authUid;
    if (authUid == null || !supabaseReady) {
      favoriteIds = localFavorites;
      return;
    }

    try {
      var cloudFavorites = await _supabase.getFavoriteDestinationIds(authUid);
      final localDestinationIds =
          _all.map((destination) => destination.id).toSet();
      final importableFavorites =
          localFavorites.intersection(localDestinationIds);
      if (cloudFavorites.isEmpty && importableFavorites.isNotEmpty) {
        for (final destinationId in importableFavorites) {
          await _supabase.addFavoriteDestination(
            userId: authUid,
            destinationId: destinationId,
          );
        }
        cloudFavorites = importableFavorites;
      }
      favoriteIds = cloudFavorites;
      await _db.replaceFavoriteIds(appUser.id, cloudFavorites);
    } on Exception catch (error) {
      favoriteIds = localFavorites;
      serviceMessage = 'Suka belum dapat disinkronkan ke Supabase: $error';
    }
  }

  Future<void> _refreshAdminStatus() async {
    try {
      final uid = _supabase.currentUid;
      isContentAdmin = uid != null && await _supabase.userIsAdmin(uid);
    } on PostgrestException catch (error) {
      serviceMessage = 'Gagal memeriksa akses administrator: ${error.message}';
    } on Exception catch (error) {
      serviceMessage = 'Gagal memeriksa akses administrator: $error';
    }
  }

  Future<void> _writeSupabaseLog(User authUser, String event) async {
    try {
      await _supabase.logUserEvent(authUser, event);
    } on PostgrestException catch (error) {
      serviceMessage = 'Log aktivitas gagal disimpan: ${error.message}';
      notifyListeners();
    } on Exception catch (error) {
      serviceMessage = 'Log aktivitas gagal disimpan: $error';
      notifyListeners();
    }
  }

  Future<void> _saveSupabaseProfile(
    User authUser,
    String name,
    String event,
  ) async {
    try {
      await _supabase.upsertUserProfile(user: authUser, name: name);
      await _supabase.logUserEvent(authUser, event);
    } on PostgrestException catch (error) {
      serviceMessage =
          'Profil aktif, tetapi sinkronisasi Supabase gagal: ${error.message}';
      notifyListeners();
    } on Exception catch (error) {
      serviceMessage = 'Profil aktif, tetapi sinkronisasi gagal: $error';
      notifyListeners();
    }
  }

  String _authErrorMessage(AuthException error) {
    final message = error.message.toLowerCase();
    if (message.contains('already registered') ||
        message.contains('already been registered')) {
      return 'Email sudah terdaftar.';
    }
    if (message.contains('invalid login credentials')) {
      return 'Email atau kata sandi salah.';
    }
    if (message.contains('password should be at least') ||
        message.contains('weak password')) {
      return 'Kata sandi terlalu lemah.';
    }
    if (message.contains('email not confirmed')) {
      return 'Email belum diverifikasi. Periksa kotak masuk Anda.';
    }
    return 'Supabase gagal memproses akun: ${error.message}';
  }

  Future<String?> login(String email, String password) async {
    final normalizedEmail = email.trim().toLowerCase();
    if (!_supabase.initialized) {
      final localUser = await _db.authenticate(normalizedEmail, password);
      if (localUser == null) {
        return serviceMessage ??
            'Supabase belum dikonfigurasi dan akun ini tidak tersedia secara lokal.';
      }
      if (localUser.authUid != null) {
        return 'Supabase belum tersedia. Periksa koneksi internet lalu coba lagi.';
      }
      await _startSession(localUser);
      serviceMessage =
          'Mode offline: akun ini hanya tersedia di perangkat ini.';
      notifyListeners();
      return null;
    }

    try {
      final response = await _supabase.client.auth.signInWithPassword(
        email: normalizedEmail,
        password: password,
      );
      final authUser = response.user;
      if (authUser == null) return 'Supabase tidak mengembalikan data akun.';
      await _activateSupabaseUser(authUser, event: 'login');
      return null;
    } on AuthException catch (error) {
      if (_isNetworkError(error)) {
        final localUser = await _db.authenticate(normalizedEmail, password);
        if (localUser != null && localUser.authUid == null) {
          await _startSession(localUser);
          serviceMessage =
              'Mode offline: akun dan data hanya tersedia di perangkat ini.';
          notifyListeners();
          return null;
        }
      }

      if (_isInvalidCredentials(error)) {
        final legacyUser = await _db.authenticate(normalizedEmail, password);
        if (legacyUser != null && legacyUser.authUid == null) {
          return _migrateLegacyUser(legacyUser, password);
        }
      }
      return _authErrorMessage(error);
    }
  }

  bool _isNetworkError(AuthException error) =>
      error is AuthRetryableFetchException ||
      error.message.toLowerCase().contains('network');

  bool _isInvalidCredentials(AuthException error) {
    final message = error.message.toLowerCase();
    return message.contains('invalid login credentials') ||
        message.contains('user not found');
  }

  Future<RegistrationResult> register(
    String name,
    String email,
    String password,
  ) async {
    final passwordError = validatePassword(password);
    if (passwordError != null) return RegistrationResult.failed(passwordError);
    if (!_supabase.initialized) {
      return RegistrationResult.failed(
        serviceMessage ??
            'Supabase belum dikonfigurasi. Pendaftaran memerlukan koneksi Supabase.',
      );
    }

    try {
      final response = await _supabase.client.auth.signUp(
        email: email.trim().toLowerCase(),
        password: password,
        data: {'full_name': name.trim()},
      );
      final authUser = response.user;
      if (authUser == null) {
        return const RegistrationResult.failed(
          'Supabase tidak mengembalikan data akun.',
        );
      }
      if (response.session == null) {
        return const RegistrationResult.emailVerificationRequired();
      }
      await _activateSupabaseUser(
        authUser,
        event: 'register',
        nameOverride: name.trim(),
      );
      return const RegistrationResult.authenticated();
    } on AuthException catch (error) {
      return RegistrationResult.failed(_authErrorMessage(error));
    } on StateError catch (error) {
      return RegistrationResult.failed(error.message.toString());
    } on Exception catch (error) {
      return RegistrationResult.failed('Gagal mendaftar ke Supabase: $error');
    }
  }

  Future<String?> resendSignupVerification(String email) async {
    if (!_supabase.initialized) {
      return serviceMessage ??
          'Supabase belum dikonfigurasi. Periksa koneksi lalu coba lagi.';
    }

    try {
      await _supabase.client.auth.resend(
        type: OtpType.signup,
        email: email.trim().toLowerCase(),
      );
      return null;
    } on AuthException catch (error) {
      return _authErrorMessage(error);
    } on Exception catch (error) {
      return 'Gagal meminta ulang email verifikasi: $error';
    }
  }

  Future<String?> _migrateLegacyUser(AppUser localUser, String password) async {
    try {
      final registration = await _supabase.client.auth.signUp(
        email: localUser.email,
        password: password,
        data: {'full_name': localUser.name},
      );
      final registeredUser = registration.user;
      if (registeredUser == null) {
        return 'Supabase tidak mengembalikan data akun.';
      }
      if (registration.session == null) {
        return 'Akun lokal ditemukan dan registrasi Supabase dimulai. '
            'Verifikasi email Anda, lalu masuk kembali.';
      }
      await _db.linkAuthUid(localUser.id, registeredUser.id);
      await _activateSupabaseUser(
        registeredUser,
        event: 'legacy_account_migrated',
        nameOverride: localUser.name,
      );
      return null;
    } on AuthException catch (error) {
      if (!_isInvalidCredentials(error) &&
          !error.message.toLowerCase().contains('already registered')) {
        return _authErrorMessage(error);
      }
    }

    try {
      final loginResponse = await _supabase.client.auth.signInWithPassword(
        email: localUser.email,
        password: password,
      );
      final authUser = loginResponse.user;
      if (authUser == null) return 'Supabase tidak mengembalikan data akun.';
      await _db.linkAuthUid(localUser.id, authUser.id);
      await _activateSupabaseUser(
        authUser,
        event: 'legacy_account_migrated',
        nameOverride: localUser.name,
      );
      return null;
    } on AuthException catch (error) {
      return 'Akun lama tidak dapat dipindahkan otomatis: ${error.message}';
    }
  }

  Future<void> _activateSupabaseUser(
    User authUser, {
    required String event,
    String? nameOverride,
  }) async {
    final name = nameOverride?.trim().isNotEmpty == true
        ? nameOverride!.trim()
        : _supabaseName(authUser);
    final appUser = await _db.cacheSupabaseUser(
      authUid: authUser.id,
      name: name,
      email: authUser.email ?? '',
      avatarUrl: _supabaseAvatarUrl(authUser),
    );
    await _startSession(appUser);
    await _refreshAdminStatus();
    unawaited(_saveSupabaseProfile(authUser, name, event));
  }

  Future<void> logout() async {
    final authUser = _supabase.currentUser;
    if (authUser != null) {
      await _writeSupabaseLog(authUser, 'logout');
      await _supabase.client.auth.signOut();
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('user_id');
    user = null;
    favoriteIds = {};
    isContentAdmin = false;
    serviceMessage = _supabase.initializationError;
    notifyListeners();
  }

  Future<bool> toggleFavorite(int destinationId) async {
    final currentUser = user;
    if (currentUser == null) return false;
    if (!_pendingFavoriteIds.add(destinationId)) return false;

    final removing = favoriteIds.contains(destinationId);
    final authUid = currentUser.authUid;
    favoriteIds = {...favoriteIds};
    if (removing) {
      favoriteIds.remove(destinationId);
    } else {
      favoriteIds.add(destinationId);
    }
    notifyListeners();

    try {
      if (authUid != null) {
        if (!supabaseReady) {
          throw Exception(
            'Supabase tidak tersedia. Suka akun belum diperbarui.',
          );
        }
        if (removing) {
          await _supabase.removeFavoriteDestination(
            userId: authUid,
            destinationId: destinationId,
          );
        } else {
          await _supabase.addFavoriteDestination(
            userId: authUid,
            destinationId: destinationId,
          );
        }
        try {
          await _db.replaceFavoriteIds(currentUser.id, favoriteIds);
        } on Exception catch (error) {
          serviceMessage =
              'Suka tersimpan di Supabase, tetapi cache perangkat gagal diperbarui: $error';
        }
      } else if (removing) {
        await _db.removeFavorite(currentUser.id, destinationId);
      } else {
        await _db.addFavorite(currentUser.id, destinationId);
      }
      return true;
    } on Exception {
      favoriteIds = {...favoriteIds};
      if (removing) {
        favoriteIds.add(destinationId);
      } else {
        favoriteIds.remove(destinationId);
      }
      notifyListeners();
      rethrow;
    } finally {
      _pendingFavoriteIds.remove(destinationId);
      notifyListeners();
    }
  }

  Future<String?> updateName(String name) async {
    final currentUser = user;
    if (currentUser == null) return 'Silakan masuk terlebih dahulu.';
    final normalizedName = name.trim();
    final authUser = _supabase.currentUser;
    if (authUser != null && currentUser.authUid == authUser.id) {
      try {
        await _supabase.client.auth.updateUser(
          UserAttributes(data: {'full_name': normalizedName}),
        );
      } on AuthException catch (error) {
        return _authErrorMessage(error);
      } on Exception catch (error) {
        return 'Gagal memperbarui nama di Supabase: $error';
      }

      await _db.updateName(currentUser.id, normalizedName);
      user = currentUser.copyWith(name: normalizedName);
      notifyListeners();
      try {
        await _supabase.updateUserProfile(
          user: authUser,
          name: normalizedName,
        );
        serviceMessage = null;
      } on PostgrestException catch (error) {
        serviceMessage =
            'Nama akun diperbarui, tetapi profil Supabase gagal disinkronkan: '
            '${error.message}';
      } on Exception catch (error) {
        serviceMessage =
            'Nama akun diperbarui, tetapi profil Supabase gagal disinkronkan: '
            '$error';
      }
      await _writeSupabaseLog(authUser, 'profile_updated');
      notifyListeners();
      return serviceMessage;
    }

    await _db.updateName(currentUser.id, normalizedName);
    user = currentUser.copyWith(name: normalizedName);
    if (currentUser.authUid != null) {
      serviceMessage =
          'Nama tersimpan di perangkat ini. Sinkronkan kembali saat online.';
    }
    notifyListeners();
    return serviceMessage;
  }

  Future<void> updateProfilePhoto({
    required Uint8List bytes,
    required String contentType,
  }) async {
    final currentUser = user;
    if (currentUser == null) {
      throw StateError('Masuk ke akun terlebih dahulu untuk mengubah foto.');
    }

    final authUser = _supabase.currentUser;
    if (currentUser.authUid == null ||
        authUser == null ||
        currentUser.authUid != authUser.id) {
      await _db.updateProfilePhoto(currentUser.id, bytes);
      user = currentUser.copyWith(
        avatarBytes: bytes,
        clearAvatarUrl: true,
      );
      serviceMessage =
          'Foto tersimpan di perangkat ini dan belum disinkronkan ke cloud.';
      notifyListeners();
      return;
    }

    final avatarUrl = await _supabase.uploadProfileAvatar(
      userId: authUser.id,
      bytes: bytes,
      contentType: contentType,
    );
    await _supabase.client.auth.updateUser(
      UserAttributes(data: {'avatar_url': avatarUrl}),
    );

    await _db.updateProfilePhoto(currentUser.id, bytes);
    user = currentUser.copyWith(
      avatarUrl: avatarUrl,
      avatarBytes: bytes,
    );
    serviceMessage = null;
    notifyListeners();
  }

  Future<bool> changePassword(String oldPw, String newPw) async {
    final currentUser = user;
    if (currentUser == null || validatePassword(newPw) != null) return false;
    if (currentUser.authUid != null) {
      try {
        await _supabase.client.auth.signInWithPassword(
          email: currentUser.email,
          password: oldPw,
        );
        await _supabase.client.auth.updateUser(
          UserAttributes(password: newPw),
        );
        await _db.updateLocalPassword(currentUser.id, newPw);
        serviceMessage = null;
        notifyListeners();
        return true;
      } on AuthException catch (error) {
        serviceMessage = _authErrorMessage(error);
        notifyListeners();
        return false;
      }
    }
    final changed = await _db.changePassword(currentUser.id, oldPw, newPw);
    if (changed) {
      serviceMessage = null;
      notifyListeners();
    }
    return changed;
  }

  Future<String?> deleteAccount() async {
    final currentUser = user;
    if (currentUser == null) return null;
    final authUser = _supabase.currentUser;
    final isSupabaseUser = currentUser.authUid != null;
    if (isSupabaseUser &&
        (authUser == null || currentUser.authUid != authUser.id)) {
      return 'Masuk kembali dengan akun ini dan pastikan koneksi internet aktif '
          'sebelum menghapus akun.';
    }
    if (isSupabaseUser) {
      try {
        await _supabase.deleteUserData(authUser!.id);
      } on PostgrestException catch (error) {
        return 'Gagal menghapus data Supabase: ${error.message}';
      } on AuthException catch (error) {
        return _authErrorMessage(error);
      } on StateError catch (error) {
        return error.message.toString();
      } on Exception catch (error) {
        return 'Gagal menghapus akun Supabase: $error';
      }
    }

    Object? cleanupError;
    if (isSupabaseUser) {
      try {
        await _supabase.client.auth.signOut(scope: SignOutScope.local);
      } on Exception catch (error) {
        cleanupError = error;
      }
    }
    try {
      await _db.deleteUser(currentUser.id);
    } on Exception catch (error) {
      cleanupError ??= error;
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('user_id');
    } on Exception catch (error) {
      cleanupError ??= error;
    }
    user = null;
    favoriteIds = {};
    isContentAdmin = false;
    serviceMessage = _supabase.initializationError;
    notifyListeners();
    if (cleanupError != null) {
      return isSupabaseUser
          ? 'Akun berhasil dihapus dari server, tetapi cache perangkat gagal '
              'dibersihkan: $cleanupError'
          : 'Gagal membersihkan akun lokal: $cleanupError';
    }
    return null;
  }

  Future<void> publishLocalDestinations() async {
    if (!supabaseReady || !isContentAdmin) {
      throw StateError('Akun ini tidak memiliki izin mengelola destinasi.');
    }
    final published = await _supabase.uploadDestinationMedia(
      (await _db.getDestinations())
          .where((destination) =>
              isCulturalDestinationCategory(destination.category))
          .toList(),
    );
    await _db.cacheDestinations(published);
    _all = published;
    notifyListeners();
  }

  void _requireDestinationAdmin() {
    if (!supabaseReady || !isContentAdmin) {
      throw Exception('Akun ini tidak memiliki izin mengelola destinasi.');
    }
  }

  Future<void> refreshNewsEvents({bool includeUnpublished = false}) async {
    if (!supabaseReady) {
      throw StateError('Supabase belum tersedia untuk memuat berita/event.');
    }
    _newsEvents = await _supabase.getNewsEvents(
      includeUnpublished: includeUnpublished,
    );
    notifyListeners();
  }

  Future<void> refreshDigitalBooks() async {
    if (!supabaseReady) {
      throw StateError('Supabase belum tersedia untuk memuat buku digital.');
    }
    _digitalBooks = await _supabase.getDigitalBooks();
    notifyListeners();
  }

  Future<void> createDigitalBook({
    required String category,
    required String title,
    required String description,
    required String fileName,
    required Uint8List pdfBytes,
    String? coverFileName,
    Uint8List? coverBytes,
  }) async {
    _requireDestinationAdmin();
    if (!digitalBookCategories.contains(category)) {
      throw const FormatException('Kategori dokumen Nalar tidak valid.');
    }
    final pdfUrl = await _supabase.uploadDigitalBookPdf(
      fileName: fileName,
      bytes: pdfBytes,
    );
    String? coverUrl;
    try {
      if (coverFileName != null && coverBytes != null) {
        coverUrl = await _supabase.uploadDigitalBookCover(
          fileName: coverFileName,
          bytes: coverBytes,
        );
      }
      final created = await _supabase.createDigitalBook(
        DigitalBook(
          id: 0,
          category: category,
          title: title.trim(),
          description: description.trim(),
          pdfUrl: pdfUrl,
          fileName: fileName,
          coverUrl: coverUrl ?? '',
        ),
      );
      _digitalBooks = [created, ..._digitalBooks];
      notifyListeners();
    } on Exception catch (error) {
      final cleanupErrors = <Object>[];
      for (final media in [
        (SupabaseService.digitalBookBucket, pdfUrl),
        if (coverUrl != null)
          (SupabaseService.digitalBookCoverBucket, coverUrl),
      ]) {
        try {
          await _supabase.deleteDestinationMedia(
            bucket: media.$1,
            url: media.$2,
          );
        } on Exception catch (cleanupError) {
          cleanupErrors.add(cleanupError);
        }
      }
      if (cleanupErrors.isNotEmpty) {
        throw StateError(
          'Buku gagal disimpan: $error. '
          'Pembersihan media sementara juga gagal: ${cleanupErrors.join('; ')}',
        );
      }
      rethrow;
    }
  }

  Future<void> updateDigitalBook({
    required DigitalBook book,
    required String category,
    required String title,
    required String description,
    String? replacementFileName,
    Uint8List? replacementPdfBytes,
    String? replacementCoverFileName,
    Uint8List? replacementCoverBytes,
    bool removeCover = false,
  }) async {
    _requireDestinationAdmin();
    if (!digitalBookCategories.contains(category)) {
      throw const FormatException('Kategori dokumen Nalar tidak valid.');
    }
    if ((replacementFileName == null) != (replacementPdfBytes == null)) {
      throw const FormatException('Berkas PDF pengganti tidak lengkap.');
    }
    if ((replacementCoverFileName == null) != (replacementCoverBytes == null)) {
      throw const FormatException('Berkas sampul pengganti tidak lengkap.');
    }
    if (removeCover && replacementCoverBytes != null) {
      throw const FormatException(
        'Pilih sampul baru atau hapus sampul, bukan keduanya.',
      );
    }
    final index = _digitalBooks.indexWhere((item) => item.id == book.id);
    if (index < 0) throw StateError('Buku digital tidak ditemukan.');
    final previous = _digitalBooks[index];
    var updated = DigitalBook(
      id: book.id,
      category: category,
      title: title.trim(),
      description: description.trim(),
      pdfUrl: book.pdfUrl,
      fileName: book.fileName,
      coverUrl: removeCover ? '' : book.coverUrl,
      createdAt: book.createdAt,
    );
    String? uploadedPdfUrl;
    String? uploadedCoverUrl;
    try {
      if (replacementFileName != null && replacementPdfBytes != null) {
        uploadedPdfUrl = await _supabase.uploadDigitalBookPdf(
          fileName: replacementFileName,
          bytes: replacementPdfBytes,
        );
        updated = DigitalBook(
          id: book.id,
          category: category,
          title: title.trim(),
          description: description.trim(),
          pdfUrl: uploadedPdfUrl,
          fileName: replacementFileName,
          coverUrl: removeCover ? '' : book.coverUrl,
          createdAt: book.createdAt,
        );
      }
      if (replacementCoverFileName != null && replacementCoverBytes != null) {
        uploadedCoverUrl = await _supabase.uploadDigitalBookCover(
          fileName: replacementCoverFileName,
          bytes: replacementCoverBytes,
        );
        updated = DigitalBook(
          id: book.id,
          category: category,
          title: title.trim(),
          description: description.trim(),
          pdfUrl: updated.pdfUrl,
          fileName: updated.fileName,
          coverUrl: uploadedCoverUrl,
          createdAt: book.createdAt,
        );
      }
      await _supabase.updateDigitalBook(updated);
    } on Exception catch (error) {
      final cleanupErrors = <Object>[];
      for (final media in [
        if (uploadedPdfUrl != null)
          (SupabaseService.digitalBookBucket, uploadedPdfUrl),
        if (uploadedCoverUrl != null)
          (SupabaseService.digitalBookCoverBucket, uploadedCoverUrl),
      ]) {
        try {
          await _supabase.deleteDestinationMedia(
            bucket: media.$1,
            url: media.$2,
          );
        } on Exception catch (cleanupError) {
          cleanupErrors.add(cleanupError);
        }
      }
      if (cleanupErrors.isNotEmpty) {
        throw StateError(
          'Pembaruan buku gagal: $error. '
          'Pembersihan media sementara juga gagal: ${cleanupErrors.join('; ')}',
        );
      }
      rethrow;
    }
    _digitalBooks[index] = updated;
    notifyListeners();
    if (uploadedPdfUrl != null) {
      await _supabase.deleteDestinationMedia(
        bucket: SupabaseService.digitalBookBucket,
        url: previous.pdfUrl,
      );
    }
    if (uploadedCoverUrl != null || removeCover) {
      if (book.coverUrl.isNotEmpty) {
        await _supabase.deleteDestinationMedia(
          bucket: SupabaseService.digitalBookCoverBucket,
          url: book.coverUrl,
        );
      }
    }
  }

  Future<void> deleteDigitalBook(int id) async {
    _requireDestinationAdmin();
    final index = _digitalBooks.indexWhere((book) => book.id == id);
    if (index < 0) throw StateError('Buku digital tidak ditemukan.');
    final book = _digitalBooks[index];
    await _supabase.deleteDigitalBook(id);
    _digitalBooks.removeAt(index);
    notifyListeners();
    await _supabase.deleteDestinationMedia(
      bucket: SupabaseService.digitalBookBucket,
      url: book.pdfUrl,
    );
    if (book.coverUrl.isNotEmpty) {
      await _supabase.deleteDestinationMedia(
        bucket: SupabaseService.digitalBookCoverBucket,
        url: book.coverUrl,
      );
    }
  }

  Future<void> createNewsEvent(
    NewsEvent draft, {
    Uint8List? imageBytes,
    String? imageFileName,
    Uint8List? audioBytes,
    String? audioFileName,
  }) async {
    _requireDestinationAdmin();
    if ((imageBytes == null) != (imageFileName == null) ||
        (audioBytes == null) != (audioFileName == null)) {
      throw const FormatException('Data foto berita/event tidak lengkap.');
    }
    var created = await _supabase.createNewsEvent(draft);
    String? uploadedImageUrl;
    String? uploadedAudioUrl;
    try {
      if (imageBytes != null && imageFileName != null) {
        uploadedImageUrl = await _supabase.uploadNewsEventImage(
          newsEventId: created.id,
          fileName: imageFileName,
          bytes: imageBytes,
        );
        created = created.copyWith(imageUrl: uploadedImageUrl);
      }
      if (audioBytes != null && audioFileName != null) {
        uploadedAudioUrl = await _supabase.uploadNewsEventAudio(
          newsEventId: created.id,
          fileName: audioFileName,
          bytes: audioBytes,
        );
        created = created.copyWith(audioUrl: uploadedAudioUrl);
      }
      if (uploadedImageUrl != null || uploadedAudioUrl != null) {
        await _supabase.updateNewsEvent(created);
      }
    } on Exception catch (error) {
      try {
        await _supabase.deleteNewsEvent(created.id);
        if (uploadedImageUrl != null) {
          await _supabase.deleteDestinationMedia(
            bucket: SupabaseService.newsEventImageBucket,
            url: uploadedImageUrl,
          );
        }
        if (uploadedAudioUrl != null) {
          await _supabase.deleteDestinationMedia(
            bucket: SupabaseService.newsEventAudioBucket,
            url: uploadedAudioUrl,
          );
        }
      } on Exception catch (cleanupError) {
        throw StateError(
          'Pembuatan berita/event gagal: $error. '
          'Pembersihan data sementara juga gagal: $cleanupError',
        );
      }
      rethrow;
    }
    _newsEvents = [created, ..._newsEvents];
    notifyListeners();
  }

  Future<void> updateNewsEvent(
    NewsEvent updated, {
    Uint8List? imageBytes,
    String? imageFileName,
    Uint8List? audioBytes,
    String? audioFileName,
    bool removeImage = false,
    bool removeAudio = false,
  }) async {
    _requireDestinationAdmin();
    if ((imageBytes == null) != (imageFileName == null) ||
        (audioBytes == null) != (audioFileName == null)) {
      throw const FormatException('Data foto berita/event tidak lengkap.');
    }
    final previousIndex =
        _newsEvents.indexWhere((newsEvent) => newsEvent.id == updated.id);
    if (previousIndex < 0) throw Exception('Berita/event tidak ditemukan.');
    final previous = _newsEvents[previousIndex];
    var saved = updated;
    String? uploadedImageUrl;
    String? uploadedAudioUrl;
    try {
      if (removeImage) {
        saved = updated.copyWith(imageUrl: '');
      } else if (imageBytes != null && imageFileName != null) {
        uploadedImageUrl = await _supabase.uploadNewsEventImage(
          newsEventId: updated.id,
          fileName: imageFileName,
          bytes: imageBytes,
        );
        saved = updated.copyWith(imageUrl: uploadedImageUrl);
      }
      if (removeAudio) {
        saved = saved.copyWith(audioUrl: '');
      } else if (audioBytes != null && audioFileName != null) {
        uploadedAudioUrl = await _supabase.uploadNewsEventAudio(
          newsEventId: updated.id,
          fileName: audioFileName,
          bytes: audioBytes,
        );
        saved = saved.copyWith(audioUrl: uploadedAudioUrl);
      }
      await _supabase.updateNewsEvent(saved);
    } on Exception catch (error) {
      if (uploadedImageUrl != null) {
        try {
          await _supabase.deleteDestinationMedia(
            bucket: SupabaseService.newsEventImageBucket,
            url: uploadedImageUrl,
          );
        } on Exception catch (cleanupError) {
          throw StateError(
            'Pembaruan berita/event gagal: $error. '
            'Pembersihan foto sementara juga gagal: $cleanupError',
          );
        }
      }
      if (uploadedAudioUrl != null) {
        try {
          await _supabase.deleteDestinationMedia(
            bucket: SupabaseService.newsEventAudioBucket,
            url: uploadedAudioUrl,
          );
        } on Exception catch (cleanupError) {
          throw StateError(
            'Pembaruan berita/event gagal: $error. '
            'Pembersihan audio sementara juga gagal: $cleanupError',
          );
        }
      }
      rethrow;
    }
    if ((removeImage || uploadedImageUrl != null) &&
        previous.imageUrl.isNotEmpty) {
      await _supabase.deleteDestinationMedia(
        bucket: SupabaseService.newsEventImageBucket,
        url: previous.imageUrl,
      );
    }
    if ((removeAudio || uploadedAudioUrl != null) &&
        previous.audioUrl.isNotEmpty) {
      await _supabase.deleteDestinationMedia(
        bucket: SupabaseService.newsEventAudioBucket,
        url: previous.audioUrl,
      );
    }
    _newsEvents[previousIndex] = saved;
    notifyListeners();
  }

  Future<void> deleteNewsEvent(int id) async {
    _requireDestinationAdmin();
    final index = _newsEvents.indexWhere((newsEvent) => newsEvent.id == id);
    if (index < 0) throw Exception('Berita/event tidak ditemukan.');
    final existing = _newsEvents[index];
    await _supabase.deleteNewsEvent(id);
    _newsEvents.removeAt(index);
    notifyListeners();
    if (existing.imageUrl.isNotEmpty) {
      await _supabase.deleteDestinationMedia(
        bucket: SupabaseService.newsEventImageBucket,
        url: existing.imageUrl,
      );
    }
    if (existing.audioUrl.isNotEmpty) {
      await _supabase.deleteDestinationMedia(
        bucket: SupabaseService.newsEventAudioBucket,
        url: existing.audioUrl,
      );
    }
  }

  void _validateDestinationName(
    String name, {
    int? excludingId,
    String? unchangedName,
  }) {
    final normalizedName = name.trim().toLowerCase();
    if (unchangedName?.trim().toLowerCase() == normalizedName) return;
    if (_all.any((destination) =>
        destination.id != excludingId &&
        destination.name.trim().toLowerCase() == normalizedName)) {
      throw Exception('Nama destinasi tersebut sudah digunakan.');
    }
  }

  void _validateDestinationCategory(String category) {
    if (!isCulturalDestinationCategory(category)) {
      throw const FormatException(
        'Hanya kategori kebudayaan yang dapat ditambahkan.',
      );
    }
  }

  void _validateDestinationCoordinates(Destination destination) {
    if ((destination.latitude == null) != (destination.longitude == null)) {
      throw const FormatException(
        'Latitude dan longitude harus diisi berpasangan.',
      );
    }
    if (destination.latitude != null &&
        (destination.latitude! < -90 ||
            destination.latitude! > 90 ||
            destination.longitude! < -180 ||
            destination.longitude! > 180)) {
      throw const FormatException('Koordinat GPS tidak valid.');
    }
  }

  void _validateCulturalRecord(CulturalRecord record) {
    if (CulturalModule.fromId(record.moduleId) == null) {
      throw const FormatException('Modul kebudayaan tidak valid.');
    }
    if (record.title.trim().isEmpty) {
      throw const FormatException('Nama / judul wajib diisi.');
    }
    if ((record.latitude == null) != (record.longitude == null)) {
      throw const FormatException(
        'Latitude dan longitude harus diisi berpasangan.',
      );
    }
    if (record.latitude != null &&
        (record.latitude! < -90 ||
            record.latitude! > 90 ||
            record.longitude! < -180 ||
            record.longitude! > 180)) {
      throw const FormatException('Koordinat GPS tidak valid.');
    }
  }

  Future<CulturalRecord> createCulturalRecord(CulturalRecord draft) async {
    _requireDestinationAdmin();
    _validateCulturalRecord(draft);
    final saved = await _supabase.createCulturalRecord(draft);
    await _db.cacheCulturalRecord(saved);
    _culturalRecords = [..._culturalRecords, saved]
      ..sort((a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()));
    notifyListeners();
    return saved;
  }

  Future<void> updateCulturalRecord(CulturalRecord record) async {
    _requireDestinationAdmin();
    _validateCulturalRecord(record);
    await _supabase.updateCulturalRecord(record);
    await _db.cacheCulturalRecord(record);
    final index =
        _culturalRecords.indexWhere((existing) => existing.id == record.id);
    if (index == -1) {
      _culturalRecords = [..._culturalRecords, record];
    } else {
      _culturalRecords[index] = record;
    }
    _culturalRecords.sort(
      (a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()),
    );
    notifyListeners();
  }

  Future<void> deleteCulturalRecord(int id) async {
    _requireDestinationAdmin();
    await _supabase.deleteCulturalRecord(id);
    await _db.deleteCulturalRecord(id);
    _culturalRecords =
        _culturalRecords.where((record) => record.id != id).toList();
    notifyListeners();
  }

  Future<Destination> createDestination(
    Destination draft, {
    Uint8List? imageBytes,
    String? imageFileName,
    Uint8List? audioBytes,
    String? audioFileName,
    Uint8List? videoBytes,
    String? videoFileName,
  }) async {
    _requireDestinationAdmin();
    _validateDestinationName(draft.name);
    _validateDestinationCategory(draft.category);
    _validateDestinationCoordinates(draft);
    if ((imageBytes == null) != (imageFileName == null) ||
        (audioBytes == null) != (audioFileName == null) ||
        (videoBytes == null) != (videoFileName == null)) {
      throw const FormatException('Data media destinasi tidak lengkap.');
    }

    final created = await _supabase.createDestination(draft);
    final uploadedMedia = <(String, String)>[];
    try {
      var saved = created;
      if (imageBytes != null && imageFileName != null) {
        final url = await _supabase.uploadDestinationImage(
          destinationId: created.id,
          fileName: imageFileName,
          bytes: imageBytes,
        );
        uploadedMedia.add((SupabaseService.imageBucket, url));
        saved = saved.copyWith(imageUrl: url);
      }
      if (videoBytes != null && videoFileName != null) {
        final url = await _supabase.uploadDestinationVideo(
          destinationId: created.id,
          fileName: videoFileName,
          bytes: videoBytes,
        );
        uploadedMedia.add((SupabaseService.videoBucket, url));
        saved = saved.copyWith(videoUrl: url);
      }
      if (audioBytes != null && audioFileName != null) {
        final url = await _supabase.uploadDestinationAudio(
          destinationId: created.id,
          fileName: audioFileName,
          bytes: audioBytes,
        );
        uploadedMedia.add((SupabaseService.destinationAudioBucket, url));
        saved = saved.copyWith(audioUrl: url);
      }
      if (saved.imageUrl != created.imageUrl ||
          saved.audioUrl != created.audioUrl ||
          saved.videoUrl != created.videoUrl) {
        await _supabase.updateDestination(saved);
      }
      await _db.cacheDestinations([saved]);
      _all = [..._all, saved];
      category = 'Semua';
      cultureType = null;
      query = '';
      lastCreatedDestinationId = saved.id;
      serviceMessage = null;
      notifyListeners();
      return saved;
    } on Exception catch (error) {
      final cleanupErrors = <String>[];
      for (final media in uploadedMedia) {
        try {
          await _supabase.deleteDestinationMedia(
            bucket: media.$1,
            url: media.$2,
          );
        } on Exception catch (cleanupError) {
          cleanupErrors.add(cleanupError.toString());
        }
      }
      try {
        await _supabase.deleteDestination(created.id);
      } on Exception catch (cleanupError) {
        cleanupErrors.add(cleanupError.toString());
      }
      if (cleanupErrors.isNotEmpty) {
        throw StateError(
          'Pembuatan destinasi gagal: $error. '
          'Pembersihan data sementara juga gagal: ${cleanupErrors.join('; ')}',
        );
      }
      rethrow;
    }
  }

  Future<void> updateDestination(
    Destination updated, {
    Uint8List? imageBytes,
    String? imageFileName,
    Uint8List? audioBytes,
    String? audioFileName,
    Uint8List? videoBytes,
    String? videoFileName,
    bool removeImage = false,
    bool removeAudio = false,
    bool removeVideo = false,
  }) async {
    _requireDestinationAdmin();
    final previousIndex =
        _all.indexWhere((destination) => destination.id == updated.id);
    if (previousIndex < 0) throw Exception('Destinasi tidak ditemukan.');
    final previous = _all[previousIndex];
    _validateDestinationName(
      updated.name,
      excludingId: updated.id,
      unchangedName: previous.name,
    );
    _validateDestinationCategory(updated.category);
    _validateDestinationCoordinates(updated);
    if ((imageBytes == null) != (imageFileName == null) ||
        (audioBytes == null) != (audioFileName == null) ||
        (videoBytes == null) != (videoFileName == null)) {
      throw const FormatException('Data media destinasi tidak lengkap.');
    }

    var saved = updated;
    final uploadedMedia = <(String, String)>[];
    try {
      if (removeImage) {
        saved = saved.copyWith(imageUrl: '', imageAsset: '');
      } else if (imageBytes != null && imageFileName != null) {
        final url = await _supabase.uploadDestinationImage(
          destinationId: updated.id,
          fileName: imageFileName,
          bytes: imageBytes,
        );
        uploadedMedia.add((SupabaseService.imageBucket, url));
        saved = saved.copyWith(imageUrl: url, imageAsset: '');
      }
      if (removeVideo) {
        saved = saved.copyWith(videoUrl: '', videoAsset: '');
      } else if (videoBytes != null && videoFileName != null) {
        final url = await _supabase.uploadDestinationVideo(
          destinationId: updated.id,
          fileName: videoFileName,
          bytes: videoBytes,
        );
        uploadedMedia.add((SupabaseService.videoBucket, url));
        saved = saved.copyWith(videoUrl: url, videoAsset: '');
      }
      if (removeAudio) {
        saved = saved.copyWith(audioUrl: '', audioAsset: '');
      } else if (audioBytes != null && audioFileName != null) {
        final url = await _supabase.uploadDestinationAudio(
          destinationId: updated.id,
          fileName: audioFileName,
          bytes: audioBytes,
        );
        uploadedMedia.add((SupabaseService.destinationAudioBucket, url));
        saved = saved.copyWith(audioUrl: url, audioAsset: '');
      }
      await _supabase.updateDestination(saved);
      try {
        final remoteDestinations = await _supabase.getDestinations();
        for (final destination in remoteDestinations) {
          if (destination.id == saved.id) {
            saved = destination;
            break;
          }
        }
      } on Exception {
        // Keep the successful local update if the post-update refresh fails.
      }
    } on Exception catch (error) {
      final cleanupErrors = <String>[];
      for (final media in uploadedMedia) {
        try {
          await _supabase.deleteDestinationMedia(
            bucket: media.$1,
            url: media.$2,
          );
        } on Exception catch (cleanupError) {
          cleanupErrors.add(cleanupError.toString());
        }
      }
      if (cleanupErrors.isNotEmpty) {
        throw StateError(
          'Pembaruan destinasi gagal: $error. '
          'Pembersihan media sementara juga gagal: ${cleanupErrors.join('; ')}',
        );
      }
      rethrow;
    }

    await _db.cacheDestinations([saved]);
    final index = _all.indexWhere((destination) => destination.id == saved.id);
    if (index < 0) {
      _all = [..._all, saved];
    } else {
      _all = [..._all]..[index] = saved;
    }

    final cleanupErrors = <String>[];
    if (previous.imageUrl.isNotEmpty && previous.imageUrl != saved.imageUrl) {
      try {
        await _supabase.deleteDestinationMedia(
          bucket: SupabaseService.imageBucket,
          url: previous.imageUrl,
        );
      } on Exception catch (error) {
        cleanupErrors.add(error.toString());
      }
    }
    if (previous.videoUrl.isNotEmpty && previous.videoUrl != saved.videoUrl) {
      try {
        await _supabase.deleteDestinationMedia(
          bucket: SupabaseService.videoBucket,
          url: previous.videoUrl,
        );
      } on Exception catch (error) {
        cleanupErrors.add(error.toString());
      }
    }
    if (previous.audioUrl.isNotEmpty && previous.audioUrl != saved.audioUrl) {
      try {
        await _supabase.deleteDestinationMedia(
          bucket: SupabaseService.destinationAudioBucket,
          url: previous.audioUrl,
        );
      } on Exception catch (error) {
        cleanupErrors.add(error.toString());
      }
    }
    serviceMessage = cleanupErrors.isEmpty
        ? null
        : 'Destinasi disimpan, tetapi media lama gagal dibersihkan: '
            '${cleanupErrors.join('; ')}';
    notifyListeners();
  }

  Future<void> deleteDestination(int id) async {
    _requireDestinationAdmin();
    final index = _all.indexWhere((destination) => destination.id == id);
    if (index < 0) throw Exception('Destinasi tidak ditemukan.');
    final destination = _all[index];

    await _supabase.deleteDestination(id);
    await _db.deleteDestination(id);
    _all = _all.where((item) => item.id != id).toList();
    favoriteIds = {...favoriteIds}..remove(id);

    final cleanupErrors = <String>[];
    for (final media in [
      (SupabaseService.imageBucket, destination.imageUrl),
      (SupabaseService.videoBucket, destination.videoUrl),
      (SupabaseService.destinationAudioBucket, destination.audioUrl),
    ]) {
      if (media.$2.isEmpty) continue;
      try {
        await _supabase.deleteDestinationMedia(
          bucket: media.$1,
          url: media.$2,
        );
      } on Exception catch (error) {
        cleanupErrors.add(error.toString());
      }
    }
    serviceMessage = cleanupErrors.isEmpty
        ? null
        : 'Destinasi terhapus, tetapi media lama gagal dibersihkan: '
            '${cleanupErrors.join('; ')}';
    notifyListeners();
  }

  Future<void> updateDestinationPracticalInfo({
    required int destinationId,
    required String openingHours,
    required String ticketPrice,
    required String facilities,
    required String contact,
    required String noSkBupati,
  }) async {
    if (!supabaseReady || !isContentAdmin) {
      throw StateError('Akun ini tidak memiliki izin mengelola destinasi.');
    }
    final index =
        _all.indexWhere((destination) => destination.id == destinationId);
    if (index == -1) {
      throw StateError('Destinasi tidak ditemukan.');
    }

    final updated = _all[index].copyWith(
      openingHours: openingHours.trim(),
      ticketPrice: ticketPrice.trim(),
      facilities: facilities.trim(),
      contact: contact.trim(),
      noSkBupati: noSkBupati.trim(),
      practicalInfoUpdatedAt: DateTime.now().toUtc(),
    );
    await _supabase.updateDestinationPracticalInfo(updated);
    await _db.cacheDestinations([updated]);
    _all[index] = updated;
    notifyListeners();
  }

  Future<void> recordDestinationSearch(int destinationId) async {
    if (!supabaseReady) return;
    final searchCount = await _supabase.recordDestinationSearch(destinationId);
    _destinationSearchCounts[destinationId] = searchCount;
    notifyListeners();
  }

  Future<void> loadDestinationReviews(int destinationId) async {
    if (!supabaseReady) return;
    final reviews = await _supabase.getDestinationReviews(destinationId);
    _destinationReviews[destinationId] = reviews;
    final userId = _supabase.currentUid;
    if (userId != null) {
      final myReview = await _supabase.getUserDestinationReview(
        destinationId: destinationId,
        userId: userId,
      );
      if (myReview == null) {
        _myDestinationReviews.remove(destinationId);
      } else {
        _myDestinationReviews[destinationId] = myReview;
      }
    }
    notifyListeners();
  }

  Future<void> submitDestinationReview({
    required int destinationId,
    required int rating,
    required String review,
  }) async {
    final userId = _supabase.currentUid;
    if (!supabaseReady || userId == null) {
      throw StateError('Masuk dengan akun online untuk memberi rating.');
    }
    if (rating < 1 || rating > 5) {
      throw ArgumentError.value(rating, 'rating', 'Harus antara 1 dan 5.');
    }
    if (review.trim().length > 1000) {
      throw ArgumentError.value(
        review.length,
        'review',
        'Ulasan maksimal 1000 karakter.',
      );
    }

    final savedReview = await _supabase.upsertDestinationReview(
      userId: userId,
      destinationId: destinationId,
      rating: rating,
      review: review.trim(),
    );
    _myDestinationReviews[destinationId] = savedReview;
    _destinationReviews.remove(destinationId);
    _destinationRatingStats = await _supabase.getDestinationRatingStats();
    _destinationReviews[destinationId] =
        await _supabase.getDestinationReviews(destinationId);
    notifyListeners();
  }

  Future<void> deleteDestinationReview(int destinationId) async {
    final userId = _supabase.currentUid;
    if (!supabaseReady || userId == null) {
      throw StateError('Masuk dengan akun online untuk menghapus ulasan.');
    }

    await _supabase.deleteDestinationReview(
      destinationId: destinationId,
      userId: userId,
    );
    _myDestinationReviews.remove(destinationId);
    _destinationReviews[destinationId] = [
      for (final review in _destinationReviews[destinationId] ?? const [])
        if (review.userId != userId) review,
    ];
    notifyListeners();

    try {
      _destinationRatingStats = await _supabase.getDestinationRatingStats();
      _destinationReviews[destinationId] =
          await _supabase.getDestinationReviews(destinationId);
      notifyListeners();
    } on Exception catch (error) {
      throw StateError(
        'Ulasan sudah dihapus, tetapi ringkasan belum berhasil diperbarui: $error',
      );
    }
  }

  void setCategory(String value) {
    category = value;
    cultureType = null;
    notifyListeners();
  }

  void setCultureType(String? type) {
    cultureType = type;
    notifyListeners();
  }

  void setQuery(String value) {
    query = value;
    notifyListeners();
  }
}
