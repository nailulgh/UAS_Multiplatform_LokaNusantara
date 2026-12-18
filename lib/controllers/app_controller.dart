import 'package:flutter/material.dart';

import '../models/destination_model.dart';
import '../models/itinerary_note_model.dart';
import '../models/location_reference_model.dart';
import '../services/catalog_service.dart';
import '../services/distance_service.dart';
import '../services/location_service.dart';
import '../services/map_launcher_service.dart';
import '../services/persistence_service.dart';

class ActionResult {
  final bool success;
  final String? message;

  const ActionResult.ok([this.message]) : success = true;
  const ActionResult.fail(this.message) : success = false;
}

/// Pemilik state tunggal aplikasi (katalog, favorit, kategori Beranda,
/// referensi lokasi, dan catatan kunjungan) yang terhubung ke PersistenceService.
class AppController extends ChangeNotifier {
  final CatalogService _catalogService;
  final PersistenceService _persistenceService;
  final LocationService _locationService;
  final MapLauncherService mapLauncher;

  bool _isDisposed = false;
  bool _isInitialized = false;
  bool _isLoadingCatalog = true;
  bool _isResetting = false;
  bool _isLocationBusy = false;
  int _locationGeneration = 0;
  String? _catalogError;

  List<DestinationModel> _catalog = <DestinationModel>[];
  Set<String> _favoriteIds = <String>{};
  String _homeCategory = 'Semua';

  LocationReferenceModel _locationReference =
      LocationReferenceModel.defaultKlojen;
  bool _isLocationCorrupt = false;
  String? _locationError;
  LocationFetchResult? _lastLocationResult;

  Map<String, ItineraryNoteModel> _notes = <String, ItineraryNoteModel>{};
  bool _isNotesCorrupt = false;
  String? _notesError;
  List<String> _conflictAliasIds = const <String>[];
  List<String> _unmappedNoteIds = const <String>[];

  int _imageRetryEpoch = 0;

  AppController({
    CatalogService? catalogService,
    PersistenceService? persistenceService,
    LocationService? locationService,
    MapLauncherService? mapLauncherService,
  }) : _catalogService = catalogService ?? CatalogService(),
       _persistenceService = persistenceService ?? PersistenceService(),
       _locationService = locationService ?? LocationService(),
       mapLauncher = mapLauncherService ?? MapLauncherService();

  bool get isInitialized => _isInitialized;
  bool get isLoadingCatalog => _isLoadingCatalog;
  bool get isResetting => _isResetting;
  bool get isLocationBusy => _isLocationBusy;
  String? get catalogError => _catalogError;

  List<DestinationModel> get destinations =>
      List<DestinationModel>.unmodifiable(_catalog);
  Set<String> get canonicalIds => _catalog.map((e) => e.id).toSet();
  Set<String> get favoriteIds => Set<String>.unmodifiable(_favoriteIds);
  int get favoriteCount => _catalog.where((d) => d.isFavorite).length;
  String get homeCategory => _homeCategory;

  LocationReferenceModel get locationReference => _locationReference;
  bool get isLocationCorrupt => _isLocationCorrupt;
  String? get locationError => _locationError;
  LocationFetchResult? get lastLocationResult => _lastLocationResult;

  Map<String, ItineraryNoteModel> get notes =>
      Map<String, ItineraryNoteModel>.unmodifiable(_notes);
  int get notesCount => _catalog.isEmpty
      ? _notes.length
      : _notes.keys.where((id) => canonicalIds.contains(id)).length;
  bool get isNotesCorrupt => _isNotesCorrupt;
  String? get notesError => _notesError;
  List<String> get conflictAliasIds => _conflictAliasIds;
  List<String> get unmappedNoteIds => _unmappedNoteIds;

  int get imageRetryEpoch => _imageRetryEpoch;

  DestinationModel? destinationById(String id) {
    for (final DestinationModel item in _catalog) {
      if (item.id == id) return item;
    }
    return null;
  }

  ItineraryNoteModel? noteFor(String destinationId) => _notes[destinationId];

  bool isFavorite(String destinationId) => _favoriteIds.contains(destinationId);

  double? distanceTo(DestinationModel destination) =>
      DistanceService.distanceMeters(_locationReference, destination);

  String formattedDistanceTo(DestinationModel destination) =>
      DistanceService.formatDistance(distanceTo(destination));

  void _safeNotify() {
    if (!_isDisposed) {
      notifyListeners();
    }
  }

  /// Inisialisasi tunggal saat startup: memuat katalog terlebih dahulu,
  /// lalu memuat SharedPreferences dan file catatan secara terisolasi.
  Future<void> initialize({bool forceReloadCatalog = false}) async {
    if (_isInitialized && !forceReloadCatalog) return;

    _isLoadingCatalog = true;
    _catalogError = null;
    _safeNotify();

    try {
      final List<DestinationModel> loadedCatalog = await _catalogService
          .loadCatalog(forceReload: forceReloadCatalog);
      if (_isDisposed) return;

      _catalog = loadedCatalog;
      _isLoadingCatalog = false;
      _catalogError = null;
    } catch (e) {
      if (_isDisposed) return;
      _isLoadingCatalog = false;
      _catalogError = 'Gagal memuat katalog destinasi. Silakan coba lagi.';
      _safeNotify();
      return;
    }

    await reloadPersistenceData();
    if (_isDisposed) return;
    _isInitialized = true;
    _safeNotify();
  }

  Future<void> refreshAll() async {
    _imageRetryEpoch++;
    await initialize(forceReloadCatalog: true);
  }

  Future<void> reloadPersistenceData() async {
    if (_catalog.isEmpty) return;

    final List<String> defaultFavs = _catalog
        .where((e) => e.isFavorite)
        .map((e) => e.id)
        .toList();

    try {
      final List<String> savedFavs = await _persistenceService.loadFavoriteIds(
        defaultFavs,
      );
      if (_isDisposed) return;
      _favoriteIds = savedFavs.toSet();
      _syncFavoriteFlags();
    } catch (_) {
      // Pertahankan state favorit sebelumnya jika pembacaan prefs gagal
    }

    try {
      final String savedCategory = await _persistenceService.loadLastCategory();
      if (_isDisposed) return;
      _homeCategory = savedCategory;
    } catch (_) {}

    final int locGenBefore = _locationGeneration;
    final LocationReferenceModel previousRef = _locationReference;
    try {
      final LocationLoadResult locRes = await _persistenceService
          .loadLocationReference();
      if (_isDisposed) return;
      if (locGenBefore == _locationGeneration) {
        final bool keepCurrentSession =
            !locRes.isCorrupt &&
            previousRef.isDevice &&
            previousRef.isFromCurrentSession &&
            locRes.reference.isDevice &&
            locRes.reference.latitude == previousRef.latitude &&
            locRes.reference.longitude == previousRef.longitude &&
            locRes.reference.capturedAt == previousRef.capturedAt;
        _locationReference = keepCurrentSession
            ? locRes.reference.copyWith(isFromCurrentSession: true)
            : locRes.reference;
        _isLocationCorrupt = locRes.isCorrupt;
        _locationError = locRes.errorMessage;
      }
    } catch (_) {
      if (_isDisposed) return;
      if (locGenBefore == _locationGeneration) {
        _locationReference = LocationReferenceModel.defaultKlojen;
        _isLocationCorrupt = true;
        _locationError = 'Gagal membaca preferensi lokasi tersimpan.';
      }
    }

    await reloadNotes();
    _safeNotify();
  }

  Future<void> reloadNotes() async {
    try {
      final NotesLoadResult notesRes = await _persistenceService.loadAllNotes(
        canonicalCatalogIds: canonicalIds,
      );
      if (_isDisposed) return;
      _notes = notesRes.notes;
      _isNotesCorrupt = notesRes.isCorrupt;
      _notesError = notesRes.errorMessage;
      _conflictAliasIds = notesRes.conflictIds;
      _unmappedNoteIds = notesRes.unmappedIds;
    } catch (e) {
      if (_isDisposed) return;
      _notesError = 'Gagal membaca berkas catatan kunjungan lokal.';
    }
    _safeNotify();
  }

  void _syncFavoriteFlags() {
    _catalog = _catalog
        .map(
          (item) => item.copyWith(isFavorite: _favoriteIds.contains(item.id)),
        )
        .toList();
  }

  Future<ActionResult> toggleFavorite(String destinationId) async {
    try {
      final bool committed = await _persistenceService.toggleFavoriteId(
        destinationId,
      );
      if (_isDisposed) return const ActionResult.fail('Controller ditutup.');

      if (committed) {
        _favoriteIds.add(destinationId);
      } else {
        _favoriteIds.remove(destinationId);
      }
      _syncFavoriteFlags();
      _safeNotify();
      return const ActionResult.ok();
    } catch (e) {
      return const ActionResult.fail(
        'Perubahan favorit belum tersimpan. Coba lagi.',
      );
    }
  }

  Future<ActionResult> setFavorite(
    String destinationId,
    bool isFavorite,
  ) async {
    try {
      final bool committed = await _persistenceService.setFavoriteStatus(
        destinationId,
        isFavorite,
      );
      if (_isDisposed) return const ActionResult.fail('Controller ditutup.');

      if (committed) {
        _favoriteIds.add(destinationId);
      } else {
        _favoriteIds.remove(destinationId);
      }
      _syncFavoriteFlags();
      _safeNotify();
      return const ActionResult.ok();
    } catch (e) {
      return const ActionResult.fail(
        'Perubahan favorit belum tersimpan. Coba lagi.',
      );
    }
  }

  Future<ActionResult> setHomeCategory(String category) async {
    final String previous = _homeCategory;
    try {
      await _persistenceService.saveLastCategory(category);
      if (_isDisposed) return const ActionResult.fail('Controller ditutup.');
      _homeCategory = category;
      _safeNotify();
      return const ActionResult.ok();
    } catch (e) {
      _homeCategory = previous;
      _safeNotify();
      return const ActionResult.fail(
        'Filter kategori belum tersimpan. Coba lagi.',
      );
    }
  }

  Future<ActionResult> saveNote(ItineraryNoteModel note) async {
    try {
      await _persistenceService.writeNoteToFile(
        note,
        canonicalCatalogIds: canonicalIds,
      );
      await reloadNotes();
      if (_isDisposed) return const ActionResult.fail('Controller ditutup.');
      return const ActionResult.ok('Catatan berhasil disimpan.');
    } on CorruptNotesException catch (e) {
      return ActionResult.fail(e.message);
    } catch (e) {
      return const ActionResult.fail(
        'Perubahan catatan belum tersimpan. Coba lagi.',
      );
    }
  }

  Future<ActionResult> deleteNote(String destinationId) async {
    try {
      await _persistenceService.deleteNoteFromFile(
        destinationId,
        canonicalCatalogIds: canonicalIds,
      );
      await reloadNotes();
      if (_isDisposed) return const ActionResult.fail('Controller ditutup.');
      return const ActionResult.ok('Catatan berhasil dihapus.');
    } on CorruptNotesException catch (e) {
      return ActionResult.fail(e.message);
    } catch (e) {
      return const ActionResult.fail(
        'Catatan gagal dihapus dari berkas lokal. Coba lagi.',
      );
    }
  }

  Future<ActionResult> selectManualLocation(
    LocationReferenceModel manualRef,
  ) async {
    final int gen = ++_locationGeneration;
    try {
      await _persistenceService.saveLocationReference(manualRef);
      if (_isDisposed || gen != _locationGeneration) {
        return const ActionResult.fail('Operasi lokasi digantikan.');
      }
      _locationReference = manualRef;
      _isLocationCorrupt = false;
      _locationError = null;
      _lastLocationResult = null;
      _safeNotify();
      return const ActionResult.ok();
    } catch (e) {
      return const ActionResult.fail(
        'Lokasi acuan belum tersimpan. Coba lagi.',
      );
    }
  }

  Future<ActionResult> clearSavedLocation() async {
    final int gen = ++_locationGeneration;
    try {
      await _persistenceService.clearLocationReference();
      if (_isDisposed || gen != _locationGeneration) {
        return const ActionResult.fail('Operasi lokasi digantikan.');
      }
      _locationReference = LocationReferenceModel.defaultKlojen;
      _isLocationCorrupt = false;
      _locationError = null;
      _lastLocationResult = null;
      _safeNotify();
      return const ActionResult.ok(
        'Lokasi tersimpan dihapus. Kembali ke acuan Klojen.',
      );
    } catch (e) {
      return const ActionResult.fail(
        'Gagal menghapus lokasi tersimpan. Coba lagi.',
      );
    }
  }

  /// Mengambil lokasi perangkat satu kali atas permintaan pengguna.
  /// Tidak dipanggil saat startup; dilindungi busy gate & token generasi.
  Future<LocationFetchResult> requestDeviceLocation() async {
    if (_isLocationBusy) {
      return const LocationFetchResult(
        status: LocationFetchStatus.unavailableOrError,
        message: 'Mengambil lokasi perangkat…',
      );
    }

    _isLocationBusy = true;
    final int requestGen = ++_locationGeneration;
    _safeNotify();

    try {
      final LocationFetchResult fetchRes = await _locationService
          .requestCurrentLocation();
      if (_isDisposed) {
        return const LocationFetchResult(
          status: LocationFetchStatus.unavailableOrError,
          message: 'Controller ditutup.',
        );
      }

      // Bila pengguna sudah memilih manual/clear/reset selama GPS berjalan,
      // abaikan hasil GPS lama agar tidak menimpa pilihan terbaru.
      if (requestGen != _locationGeneration) {
        return const LocationFetchResult(
          status: LocationFetchStatus.unavailableOrError,
          message: 'Pembaruan lokasi dibatalkan karena acuan telah diubah.',
        );
      }

      if (!fetchRes.isSuccess) {
        _lastLocationResult = fetchRes;
        return fetchRes;
      }

      final LocationReferenceModel newRef = fetchRes.reference!;
      try {
        await _persistenceService.saveLocationReference(newRef);
      } catch (_) {
        const LocationFetchResult saveFail = LocationFetchResult(
          status: LocationFetchStatus.saveFailed,
          message: 'Perubahan belum tersimpan. Coba lagi.',
        );
        if (!_isDisposed && requestGen == _locationGeneration) {
          _lastLocationResult = saveFail;
        }
        return saveFail;
      }

      if (_isDisposed || requestGen != _locationGeneration) {
        return const LocationFetchResult(
          status: LocationFetchStatus.unavailableOrError,
          message: 'Pembaruan lokasi digantikan oleh pilihan acuan terbaru.',
        );
      }

      _locationReference = newRef;
      _isLocationCorrupt = false;
      _locationError = null;
      _lastLocationResult = fetchRes;
      return fetchRes;
    } finally {
      _isLocationBusy = false;
      _safeNotify();
    }
  }

  void clearLocationFeedback() {
    _lastLocationResult = null;
    _safeNotify();
  }

  Future<bool> openAppSettings() => _locationService.openAppSettings();

  Future<bool> openLocationSettings() =>
      _locationService.openLocationSettings();

  Future<StorageDiagnostics?> loadDiagnostics() async {
    try {
      return await _persistenceService.getStorageDiagnostics(
        canonicalCatalogIds: canonicalIds,
      );
    } catch (_) {
      return null;
    }
  }

  Future<ResetResult> resetAllData() async {
    if (_isResetting) {
      return const ResetResult(
        preferencesResetOk: false,
        notesResetOk: false,
        preferencesError: 'Proses reset sedang berlangsung.',
        notesError: 'Proses reset sedang berlangsung.',
      );
    }

    _isResetting = true;
    _locationGeneration++;
    _safeNotify();

    try {
      // Muat ulang katalog bersih untuk memastikan default favorit asli dari JSON
      List<DestinationModel> freshCatalog = _catalog;
      try {
        freshCatalog = await _catalogService.loadCatalog(forceReload: true);
      } catch (_) {
        // Fallback ke katalog in-memory bila reload aset gagal
      }
      final List<String> defaults = freshCatalog
          .where((e) => e.isFavorite)
          .map((e) => e.id)
          .toList();

      final ResetResult result = await _persistenceService
          .resetAllPersistenceData(defaultFavoriteIds: defaults);
      if (_isDisposed) return result;

      if (result.preferencesResetOk) {
        _catalog = freshCatalog;
        _favoriteIds = defaults.toSet();
        _syncFavoriteFlags();
        _homeCategory = 'Semua';
        _locationReference = LocationReferenceModel.defaultKlojen;
        _isLocationCorrupt = false;
        _locationError = null;
      }

      if (result.notesResetOk) {
        _notes = <String, ItineraryNoteModel>{};
        _isNotesCorrupt = false;
        _notesError = null;
        _conflictAliasIds = const <String>[];
        _unmappedNoteIds = const <String>[];
      } else {
        await reloadNotes();
      }

      _safeNotify();
      return result;
    } finally {
      _isResetting = false;
      _safeNotify();
    }
  }

  @override
  void dispose() {
    _isDisposed = true;
    super.dispose();
  }
}

class AppControllerScope extends InheritedNotifier<AppController> {
  const AppControllerScope({
    super.key,
    required AppController controller,
    required super.child,
  }) : super(notifier: controller);

  static AppController of(BuildContext context) {
    final AppControllerScope? scope = context
        .dependOnInheritedWidgetOfExactType<AppControllerScope>();
    assert(scope != null, 'AppControllerScope tidak ditemukan di widget tree.');
    return scope!.notifier!;
  }

  static AppController? maybeOf(BuildContext context) {
    return context
        .dependOnInheritedWidgetOfExactType<AppControllerScope>()
        ?.notifier;
  }
}
