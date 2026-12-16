import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/itinerary_note_model.dart';
import '../models/location_reference_model.dart';
import 'catalog_service.dart';

class StorageException implements Exception {
  final String message;
  final Object? cause;

  const StorageException(this.message, [this.cause]);

  @override
  String toString() => 'StorageException: $message';
}

class CorruptNotesException extends StorageException {
  const CorruptNotesException(super.message, [super.cause]);
}

class LocationLoadResult {
  final LocationReferenceModel reference;
  final bool isCorrupt;
  final bool migratedFromLegacy;
  final String? errorMessage;

  const LocationLoadResult({
    required this.reference,
    this.isCorrupt = false,
    this.migratedFromLegacy = false,
    this.errorMessage,
  });
}

class NotesLoadResult {
  final Map<String, ItineraryNoteModel> notes;
  final Map<String, dynamic> rawEntries;
  final bool isCorrupt;
  final bool migrated;
  final List<String> conflictIds;
  final List<String> unmappedIds;
  final bool hasMigrationBackup;
  final String filePath;
  final int fileSizeBytes;
  final String? errorMessage;

  const NotesLoadResult({
    required this.notes,
    required this.rawEntries,
    required this.isCorrupt,
    required this.migrated,
    required this.conflictIds,
    required this.unmappedIds,
    required this.hasMigrationBackup,
    required this.filePath,
    required this.fileSizeBytes,
    this.errorMessage,
  });
}

class StorageDiagnostics {
  final int favoriteCount;
  final String lastCategory;
  final LocationReferenceModel locationReference;
  final bool locationCorrupt;
  final String notesFileName;
  final String notesFilePath;
  final int notesCount;
  final int totalRawNotesCount;
  final int fileSizeBytes;
  final bool notesCorrupt;
  final List<String> conflictAliasIds;
  final List<String> unmappedNoteIds;
  final int migrationBackupCount;

  const StorageDiagnostics({
    required this.favoriteCount,
    required this.lastCategory,
    required this.locationReference,
    required this.locationCorrupt,
    required this.notesFileName,
    required this.notesFilePath,
    required this.notesCount,
    required this.totalRawNotesCount,
    required this.fileSizeBytes,
    required this.notesCorrupt,
    required this.conflictAliasIds,
    required this.unmappedNoteIds,
    required this.migrationBackupCount,
  });
}

class ResetResult {
  final bool preferencesResetOk;
  final bool notesResetOk;
  final String? preferencesError;
  final String? notesError;

  const ResetResult({
    required this.preferencesResetOk,
    required this.notesResetOk,
    this.preferencesError,
    this.notesError,
  });

  bool get isFullSuccess => preferencesResetOk && notesResetOk;
  bool get isPartialFailure => preferencesResetOk != notesResetOk;
}

typedef SharedPreferencesProvider = Future<SharedPreferences> Function();
typedef DirectoryProvider = Future<Directory> Function();
typedef FileFaultHook = Future<void> Function(File targetOrTempFile);

/// Layanan terpusat Data Persistence LokaNusantara 2.0:
/// 1. SharedPreferences (favorit, kategori Beranda, lokasi/acuan v2 + migrasi legacy).
/// 2. Read & Write Files (catatan_wisata_lokanusantara.json dengan atomic write & migrasi alias).
class PersistenceService {
  static const String keyFavoriteIds = 'pref_favorite_destination_ids';
  static const String keyInitializedFavorites = 'pref_favorites_initialized';
  static const String keyLastCategory = 'pref_last_selected_category';
  static const String keyUserDistrict = 'pref_user_district';
  static const String keyUserCity = 'pref_user_city';
  static const String keyUserLat = 'pref_user_latitude';
  static const String keyUserLng = 'pref_user_longitude';
  static const String keyLocationReferenceV2 = 'pref_location_reference_v2';

  static const String localNotesFileName = 'catatan_wisata_lokanusantara.json';
  static const String migrationBackupFileName =
      'catatan_wisata_lokanusantara.json.migration_backup.json';

  static const Map<String, _AliasRule> _aliasRules = <String, _AliasRule>{
    'dest-001': _AliasRule(
      canonicalId: 'dest_01',
      canonicalName: 'Taman Nasional Bromo Tengger Semeru',
      nameMatchKeyword: 'bromo',
    ),
    'dest-005': _AliasRule(
      canonicalId: 'dest_05',
      canonicalName: 'Bakso President Malang (Pinggir Rel)',
      nameMatchKeyword: 'bakso president',
    ),
  };

  final SharedPreferencesProvider _prefsProvider;
  final DirectoryProvider _directoryProvider;
  final FileFaultHook? onBeforeTempWrite;
  final FileFaultHook? onBeforeRename;

  Future<void>? _prefsQueue;
  Future<void>? _fileQueue;

  PersistenceService({
    SharedPreferencesProvider? prefsProvider,
    DirectoryProvider? directoryProvider,
    this.onBeforeTempWrite,
    this.onBeforeRename,
  }) : _prefsProvider = prefsProvider ?? SharedPreferences.getInstance,
       _directoryProvider =
           directoryProvider ?? getApplicationDocumentsDirectory;

  Future<T> _enqueuePrefs<T>(Future<T> Function() action) {
    final Completer<T> completer = Completer<T>();
    final Future<void> prev = _prefsQueue ?? Future<void>.sync(() {});
    final Future<void> next = prev.then((_) async {
      try {
        final T result = await action();
        if (!completer.isCompleted) completer.complete(result);
      } catch (e, st) {
        if (!completer.isCompleted) completer.completeError(e, st);
      }
    });
    _prefsQueue = next.whenComplete(() {
      if (identical(_prefsQueue, next)) {
        _prefsQueue = null;
      }
    });
    return completer.future;
  }

  Future<T> _enqueueFile<T>(Future<T> Function() action) {
    final Completer<T> completer = Completer<T>();
    final Future<void> prev = _fileQueue ?? Future<void>.sync(() {});
    final Future<void> next = prev.then((_) async {
      try {
        final T result = await action();
        if (!completer.isCompleted) completer.complete(result);
      } catch (e, st) {
        if (!completer.isCompleted) completer.completeError(e, st);
      }
    });
    _fileQueue = next.whenComplete(() {
      if (identical(_fileQueue, next)) {
        _fileQueue = null;
      }
    });
    return completer.future;
  }

  Future<SharedPreferences> _getPrefs() async {
    try {
      return await _prefsProvider();
    } catch (e) {
      throw StorageException('Gagal mengakses SharedPreferences.', e);
    }
  }

  Future<void> _requireBoolWrite(Future<bool> op, String contextLabel) async {
    final bool ok = await op;
    if (!ok) {
      throw StorageException('Operasi penyimpanan gagal ($contextLabel).');
    }
  }

  // ===========================================================================
  // TEKNIK 1: SHARED PREFERENCES
  // ===========================================================================

  /// Memuat daftar ID destinasi favorit; inisialisasi seed default hanya sekali
  /// pada instalasi baru. Daftar kosong `[]` setelah inisialisasi valid.
  Future<List<String>> loadFavoriteIds(List<String> defaultIds) {
    return _enqueuePrefs(() async {
      final SharedPreferences prefs = await _getPrefs();
      final bool isInitialized =
          prefs.getBool(keyInitializedFavorites) ?? false;
      final List<String> dedupDefault = _dedupeIds(defaultIds);

      if (!isInitialized) {
        await _requireBoolWrite(
          prefs.setStringList(keyFavoriteIds, dedupDefault),
          'initFavoriteIds',
        );
        await _requireBoolWrite(
          prefs.setBool(keyInitializedFavorites, true),
          'initFavoritesFlag',
        );
        return dedupDefault;
      }

      final List<String> stored =
          prefs.getStringList(keyFavoriteIds) ?? <String>[];
      return _dedupeIds(stored);
    });
  }

  Future<void> saveFavoriteIds(List<String> favoriteIds) {
    return _enqueuePrefs(() async {
      final SharedPreferences prefs = await _getPrefs();
      final List<String> dedup = _dedupeIds(favoriteIds);
      await _requireBoolWrite(
        prefs.setStringList(keyFavoriteIds, dedup),
        'saveFavoriteIds',
      );
      await _requireBoolWrite(
        prefs.setBool(keyInitializedFavorites, true),
        'saveFavoritesFlag',
      );
    });
  }

  Future<bool> setFavoriteStatus(String destinationId, bool isFavorite) {
    return _enqueuePrefs(() async {
      final SharedPreferences prefs = await _getPrefs();
      final List<String> current = _dedupeIds(
        prefs.getStringList(keyFavoriteIds) ?? <String>[],
      );

      if (isFavorite) {
        if (!current.contains(destinationId)) {
          current.add(destinationId);
        }
      } else {
        current.removeWhere((id) => id == destinationId);
      }

      await _requireBoolWrite(
        prefs.setStringList(keyFavoriteIds, current),
        'setFavoriteStatus',
      );
      await _requireBoolWrite(
        prefs.setBool(keyInitializedFavorites, true),
        'setFavoriteStatusFlag',
      );
      return isFavorite;
    });
  }

  Future<bool> toggleFavoriteId(String destinationId) {
    return _enqueuePrefs(() async {
      final SharedPreferences prefs = await _getPrefs();
      final List<String> current = _dedupeIds(
        prefs.getStringList(keyFavoriteIds) ?? <String>[],
      );
      final bool nextStatus = !current.contains(destinationId);
      if (nextStatus) {
        current.add(destinationId);
      } else {
        current.removeWhere((id) => id == destinationId);
      }
      await _requireBoolWrite(
        prefs.setStringList(keyFavoriteIds, current),
        'toggleFavoriteId',
      );
      await _requireBoolWrite(
        prefs.setBool(keyInitializedFavorites, true),
        'toggleFavoriteFlag',
      );
      return nextStatus;
    });
  }

  Future<void> saveLastCategory(String category) {
    return _enqueuePrefs(() async {
      final SharedPreferences prefs = await _getPrefs();
      final String normalized =
          CatalogService.canonicalCategories.contains(category)
          ? category
          : 'Semua';
      await _requireBoolWrite(
        prefs.setString(keyLastCategory, normalized),
        'saveLastCategory',
      );
    });
  }

  Future<String> loadLastCategory() {
    return _enqueuePrefs(() async {
      final SharedPreferences prefs = await _getPrefs();
      final String saved = prefs.getString(keyLastCategory) ?? 'Semua';
      return CatalogService.canonicalCategories.contains(saved)
          ? saved
          : 'Semua';
    });
  }

  /// Membaca referensi lokasi v2; melakukan migrasi sekali dari 4 key legacy
  /// sebagai `manualReference` bila v2 belum ada. Bila v2 rusak, tidak menimpa
  /// data secara diam-diam dan tidak membangkitkan key legacy.
  Future<LocationLoadResult> loadLocationReference() {
    return _enqueuePrefs(() async {
      final SharedPreferences prefs = await _getPrefs();
      final String? rawV2 = prefs.getString(keyLocationReferenceV2);

      if (rawV2 != null) {
        try {
          final dynamic decoded = json.decode(rawV2);
          if (decoded is! Map<String, dynamic>) {
            throw const FormatException('Lokasi v2 bukan objek JSON.');
          }
          final LocationReferenceModel parsed = LocationReferenceModel.fromJson(
            decoded,
          );
          await _cleanupLegacyLocationKeysBestEffort(prefs);
          return LocationLoadResult(reference: parsed);
        } catch (e) {
          return const LocationLoadResult(
            reference: LocationReferenceModel.defaultKlojen,
            isCorrupt: true,
            errorMessage: 'Data lokasi tersimpan tidak dapat dibaca. Menggunakan acuan sementara Klojen.',
          );
        }
      }

      // Cek 4 key legacy UTS
      final String? legacyDistrict = prefs.getString(keyUserDistrict)?.trim();
      final String? legacyCity = prefs.getString(keyUserCity)?.trim();
      final double? legacyLat = prefs.getDouble(keyUserLat);
      final double? legacyLng = prefs.getDouble(keyUserLng);

      if (legacyLat != null &&
          legacyLng != null &&
          legacyLat.isFinite &&
          legacyLng.isFinite &&
          legacyLat >= -90.0 &&
          legacyLat <= 90.0 &&
          legacyLng >= -180.0 &&
          legacyLng <= 180.0 &&
          legacyDistrict != null &&
          legacyDistrict.isNotEmpty &&
          legacyCity != null &&
          legacyCity.isNotEmpty) {
        final String normalizedCity = legacyCity == 'Kota Wisata Batu'
            ? 'Kota Batu'
            : legacyCity;
        final LocationReferenceModel migrated = LocationReferenceModel(
          schemaVersion: LocationReferenceModel.currentSchemaVersion,
          source: LocationSource.manualReference,
          label: '$legacyDistrict, $normalizedCity',
          district: legacyDistrict,
          city: normalizedCity,
          latitude: legacyLat,
          longitude: legacyLng,
          isFromCurrentSession: false,
        );

        await _requireBoolWrite(
          prefs.setString(
            keyLocationReferenceV2,
            json.encode(migrated.toJson()),
          ),
          'migrateLocationV2',
        );
        await _cleanupLegacyLocationKeysBestEffort(prefs);
        return LocationLoadResult(
          reference: migrated,
          migratedFromLegacy: true,
        );
      }

      // Bersihkan sisa key legacy yang tidak lengkap agar tidak pernah dianggap valid
      await _cleanupLegacyLocationKeysBestEffort(prefs);
      return const LocationLoadResult(
        reference: LocationReferenceModel.defaultKlojen,
      );
    });
  }

  Future<void> saveLocationReference(LocationReferenceModel reference) {
    if (!reference.isValid) {
      throw const StorageException(
        'Referensi lokasi tidak valid untuk disimpan.',
      );
    }
    return _enqueuePrefs(() async {
      final SharedPreferences prefs = await _getPrefs();
      final String encoded = json.encode(reference.toJson());
      await _requireBoolWrite(
        prefs.setString(keyLocationReferenceV2, encoded),
        'saveLocationReference',
      );
      await _cleanupLegacyLocationKeysBestEffort(prefs);
    });
  }

  Future<void> clearLocationReference() {
    return _enqueuePrefs(() async {
      final SharedPreferences prefs = await _getPrefs();
      await _removeLocationKeysStrict(prefs);
    });
  }

  Future<void> _cleanupLegacyLocationKeysBestEffort(
    SharedPreferences prefs,
  ) async {
    for (final String key in const <String>[
      keyUserDistrict,
      keyUserCity,
      keyUserLat,
      keyUserLng,
    ]) {
      if (prefs.containsKey(key)) {
        try {
          await prefs.remove(key);
        } catch (e) {
          debugPrint('Gagal menghapus legacy key $key: $e');
        }
      }
    }
  }

  Future<void> _removeLocationKeysStrict(SharedPreferences prefs) async {
    for (final String key in const <String>[
      keyLocationReferenceV2,
      keyUserDistrict,
      keyUserCity,
      keyUserLat,
      keyUserLng,
    ]) {
      if (prefs.containsKey(key)) {
        await _requireBoolWrite(prefs.remove(key), 'remove_$key');
      }
    }
  }

  // ===========================================================================
  // TEKNIK 2: READ AND WRITE FILES (CATATAN KUNJUNGAN)
  // ===========================================================================

  Future<Directory> _resolveDocumentsDir() async {
    try {
      final Directory dir = await _directoryProvider();
      if (!await dir.exists()) {
        await dir.create(recursive: true);
      }
      return dir;
    } catch (e) {
      throw StorageException(
        'Direktori dokumen aplikasi tidak dapat diakses.',
        e,
      );
    }
  }

  Future<String> getLocalNotesFilePath() async {
    final Directory dir = await _resolveDocumentsDir();
    return '${dir.path}${Platform.pathSeparator}$localNotesFileName';
  }

  Future<NotesLoadResult> loadAllNotes({Set<String>? canonicalCatalogIds}) {
    return _enqueueFile(() async {
      return _loadAllNotesUnlocked(canonicalCatalogIds: canonicalCatalogIds);
    });
  }

  Future<NotesLoadResult> _loadAllNotesUnlocked({
    Set<String>? canonicalCatalogIds,
  }) async {
    final Directory dir = await _resolveDocumentsDir();
    final File file = File(
      '${dir.path}${Platform.pathSeparator}$localNotesFileName',
    );
    final File backupFile = File(
      '${dir.path}${Platform.pathSeparator}$migrationBackupFileName',
    );

    await _cleanupOrphanTempFiles(dir);

    if (!await file.exists()) {
      await _atomicWriteString(file, '{}');
      final int size = await file.length();
      return NotesLoadResult(
        notes: <String, ItineraryNoteModel>{},
        rawEntries: <String, dynamic>{},
        isCorrupt: false,
        migrated: false,
        conflictIds: const <String>[],
        unmappedIds: const <String>[],
        hasMigrationBackup: await backupFile.exists(),
        filePath: file.path,
        fileSizeBytes: size,
      );
    }

    final String rawContent;
    final int initialSize;
    try {
      rawContent = await file.readAsString();
      initialSize = await file.length();
    } catch (e) {
      throw StorageException('Gagal membaca berkas catatan lokal.', e);
    }

    if (rawContent.trim().isEmpty) {
      return NotesLoadResult(
        notes: <String, ItineraryNoteModel>{},
        rawEntries: <String, dynamic>{},
        isCorrupt: true,
        migrated: false,
        conflictIds: const <String>[],
        unmappedIds: const <String>[],
        hasMigrationBackup: await backupFile.exists(),
        filePath: file.path,
        fileSizeBytes: initialSize,
        errorMessage: 'Catatan tidak dapat dibaca karena berkas kosong. Data asli dipertahankan.',
      );
    }

    final dynamic decoded;
    try {
      decoded = json.decode(rawContent);
    } catch (e) {
      return NotesLoadResult(
        notes: <String, ItineraryNoteModel>{},
        rawEntries: <String, dynamic>{},
        isCorrupt: true,
        migrated: false,
        conflictIds: const <String>[],
        unmappedIds: const <String>[],
        hasMigrationBackup: await backupFile.exists(),
        filePath: file.path,
        fileSizeBytes: initialSize,
        errorMessage: 'Catatan tidak dapat dibaca (format JSON rusak). Data asli dipertahankan.',
      );
    }

    if (decoded is! Map<String, dynamic>) {
      return NotesLoadResult(
        notes: <String, ItineraryNoteModel>{},
        rawEntries: <String, dynamic>{},
        isCorrupt: true,
        migrated: false,
        conflictIds: const <String>[],
        unmappedIds: const <String>[],
        hasMigrationBackup: await backupFile.exists(),
        filePath: file.path,
        fileSizeBytes: initialSize,
        errorMessage:
            'Struktur berkas catatan tidak valid. Data asli dipertahankan.',
      );
    }

    // Periksa apakah perlu migrasi alias dest-001 -> dest_01 / dest-005 -> dest_05
    final Map<String, dynamic> workingRaw = Map<String, dynamic>.from(decoded);
    bool didMigrate = false;
    final List<String> conflicts = <String>[];

    for (final MapEntry<String, _AliasRule> entry in _aliasRules.entries) {
      final String aliasKey = entry.key;
      final _AliasRule rule = entry.value;
      if (!workingRaw.containsKey(aliasKey)) continue;

      final dynamic aliasVal = workingRaw[aliasKey];
      if (aliasVal is! Map<String, dynamic>) continue;

      final String destName = (aliasVal['destination_name'] as String? ?? '')
          .toLowerCase();
      if (!destName.contains(rule.nameMatchKeyword)) {
        // Tidak cocok dengan kriteria alias eksplisit -> pertahankan apa adanya
        continue;
      }

      if (workingRaw.containsKey(rule.canonicalId)) {
        // Konflik: kedua entri ada -> pertahankan canonical dan simpan alias tanpa menimpa
        conflicts.add(aliasKey);
        continue;
      }

      // Backup byte-identik sebelum modifikasi migrasi pertama
      if (!await backupFile.exists()) {
        final List<int> originalBytes = await file.readAsBytes();
        await _atomicWriteBytes(backupFile, originalBytes);
      }

      final ItineraryNoteModel parsedAlias = ItineraryNoteModel.fromJson(
        aliasVal,
        fallbackDestinationId: aliasKey,
      );
      final ItineraryNoteModel migratedNote = parsedAlias.copyWith(
        destinationId: rule.canonicalId,
        destinationName: rule.canonicalName,
      );

      workingRaw.remove(aliasKey);
      workingRaw[rule.canonicalId] = migratedNote.toJson();
      didMigrate = true;
    }

    if (didMigrate) {
      const JsonEncoder encoder = JsonEncoder.withIndent('  ');
      await _atomicWriteString(file, encoder.convert(workingRaw));
    }

    // Bangun map UI dari workingRaw tanpa membuang entri unknown/konflik dari rawEntries
    final Map<String, ItineraryNoteModel> notesMap =
        <String, ItineraryNoteModel>{};
    final List<String> unmapped = <String>[];

    workingRaw.forEach((key, value) {
      if (value is Map<String, dynamic>) {
        if (conflicts.contains(key)) {
          // Konflik alias tetap tersimpan di rawEntries/file, tidak menimpa canonical di UI
          return;
        }
        final ItineraryNoteModel parsed = ItineraryNoteModel.fromJson(
          value,
          fallbackDestinationId: key,
        );
        if (canonicalCatalogIds != null && !canonicalCatalogIds.contains(key)) {
          unmapped.add(key);
        }
        notesMap[key] = parsed;
      } else {
        unmapped.add(key);
      }
    });

    final int finalSize = await file.length();
    return NotesLoadResult(
      notes: notesMap,
      rawEntries: workingRaw,
      isCorrupt: false,
      migrated: didMigrate,
      conflictIds: List<String>.unmodifiable(conflicts),
      unmappedIds: List<String>.unmodifiable(unmapped),
      hasMigrationBackup: await backupFile.exists(),
      filePath: file.path,
      fileSizeBytes: finalSize,
    );
  }

  Future<Map<String, ItineraryNoteModel>> readAllNotesFromFile({
    Set<String>? canonicalCatalogIds,
  }) async {
    final NotesLoadResult result = await loadAllNotes(
      canonicalCatalogIds: canonicalCatalogIds,
    );
    if (result.isCorrupt) {
      throw CorruptNotesException(
        result.errorMessage ?? 'Berkas catatan rusak.',
      );
    }
    return result.notes;
  }

  Future<ItineraryNoteModel?> readNoteForDestination(
    String destinationId,
  ) async {
    final Map<String, ItineraryNoteModel> allNotes =
        await readAllNotesFromFile();
    return allNotes[destinationId];
  }

  Future<void> writeNoteToFile(
    ItineraryNoteModel note, {
    Set<String>? canonicalCatalogIds,
  }) {
    return _enqueueFile(() async {
      final NotesLoadResult current = await _loadAllNotesUnlocked(
        canonicalCatalogIds: canonicalCatalogIds,
      );
      if (current.isCorrupt) {
        throw CorruptNotesException(
          current.errorMessage ??
              'Catatan tidak dapat disimpan karena berkas catatan rusak.',
        );
      }

      final Map<String, dynamic> updatedRaw = Map<String, dynamic>.from(
        current.rawEntries,
      );
      updatedRaw[note.destinationId] = note.toJson();

      final File targetFile = File(current.filePath);
      const JsonEncoder encoder = JsonEncoder.withIndent('  ');
      await _atomicWriteString(targetFile, encoder.convert(updatedRaw));
    });
  }

  Future<void> deleteNoteFromFile(
    String destinationId, {
    Set<String>? canonicalCatalogIds,
  }) {
    return _enqueueFile(() async {
      final NotesLoadResult current = await _loadAllNotesUnlocked(
        canonicalCatalogIds: canonicalCatalogIds,
      );
      if (current.isCorrupt) {
        throw CorruptNotesException(
          current.errorMessage ??
              'Catatan tidak dapat dihapus karena berkas catatan rusak.',
        );
      }

      final Map<String, dynamic> updatedRaw = Map<String, dynamic>.from(
        current.rawEntries,
      );
      updatedRaw.remove(destinationId);

      final File targetFile = File(current.filePath);
      const JsonEncoder encoder = JsonEncoder.withIndent('  ');
      await _atomicWriteString(targetFile, encoder.convert(updatedRaw));
    });
  }

  Future<void> _atomicWriteString(File targetFile, String content) async {
    await _atomicWriteBytes(targetFile, utf8.encode(content));
  }

  Future<void> _atomicWriteBytes(File targetFile, List<int> bytes) async {
    final Directory parent = targetFile.parent;
    final String tempPath =
        '${targetFile.path}.tmp.${DateTime.now().microsecondsSinceEpoch}';
    final File tempFile = File(tempPath);

    try {
      if (!await parent.exists()) {
        await parent.create(recursive: true);
      }
      if (onBeforeTempWrite != null) {
        await onBeforeTempWrite!(tempFile);
      }
      await tempFile.writeAsBytes(bytes, flush: true);
      if (onBeforeRename != null) {
        await onBeforeRename!(tempFile);
      }
      await tempFile.rename(targetFile.path);
    } catch (e) {
      if (await tempFile.exists()) {
        try {
          await tempFile.delete();
        } catch (_) {}
      }
      if (e is StorageException) rethrow;
      throw StorageException('Gagal menulis berkas catatan secara aman.', e);
    }
  }

  Future<void> _cleanupOrphanTempFiles(Directory dir) async {
    try {
      await for (final FileSystemEntity entity in dir.list()) {
        if (entity is File) {
          final String name = entity.uri.pathSegments.isNotEmpty
              ? entity.uri.pathSegments.last
              : '';
          if (name.startsWith('$localNotesFileName.tmp.')) {
            await entity.delete();
          }
        }
      }
    } catch (e) {
      debugPrint('Pembersihan file temp tertunda: $e');
    }
  }

  Future<int> _countMigrationBackups(Directory dir) async {
    int count = 0;
    try {
      await for (final FileSystemEntity entity in dir.list()) {
        if (entity is File) {
          final String name = entity.uri.pathSegments.isNotEmpty
              ? entity.uri.pathSegments.last
              : '';
          if (name.startsWith('$localNotesFileName.migration_backup')) {
            count++;
          }
        }
      }
    } catch (_) {}
    return count;
  }

  // ===========================================================================
  // DIAGNOSTIK & RESET TERKONFIRMASI
  // ===========================================================================

  Future<StorageDiagnostics> getStorageDiagnostics({
    Set<String>? canonicalCatalogIds,
  }) async {
    final SharedPreferences prefs = await _getPrefs();
    final List<String> favIds = _dedupeIds(
      prefs.getStringList(keyFavoriteIds) ?? <String>[],
    );
    final String lastCategory = await loadLastCategory();
    final LocationLoadResult locResult = await loadLocationReference();

    final NotesLoadResult notesResult = await loadAllNotes(
      canonicalCatalogIds: canonicalCatalogIds,
    );
    final Directory dir = await _resolveDocumentsDir();
    final int backupCount = await _countMigrationBackups(dir);

    final int canonicalNoteCount = canonicalCatalogIds == null
        ? notesResult.notes.length
        : notesResult.notes.keys
              .where((id) => canonicalCatalogIds.contains(id))
              .length;

    return StorageDiagnostics(
      favoriteCount: favIds.length,
      lastCategory: lastCategory,
      locationReference: locResult.reference,
      locationCorrupt: locResult.isCorrupt,
      notesFileName: localNotesFileName,
      notesFilePath: notesResult.filePath,
      notesCount: canonicalNoteCount,
      totalRawNotesCount: notesResult.rawEntries.length,
      fileSizeBytes: notesResult.fileSizeBytes,
      notesCorrupt: notesResult.isCorrupt,
      conflictAliasIds: notesResult.conflictIds,
      unmappedNoteIds: notesResult.unmappedIds,
      migrationBackupCount: backupCount,
    );
  }

  /// Mereset seluruh data milik LokaNusantara (tanpa memanggil prefs.clear()
  /// terhadap key di luar domain aplikasi). Menangani kegagalan parsial secara jujur.
  Future<ResetResult> resetAllPersistenceData({
    required List<String> defaultFavoriteIds,
  }) async {
    bool prefsOk = false;
    bool notesOk = false;
    String? prefsErr;
    String? notesErr;

    await _enqueuePrefs(() async {
      try {
        final SharedPreferences prefs = await _getPrefs();
        final List<String> dedupDefault = _dedupeIds(defaultFavoriteIds);
        await _requireBoolWrite(
          prefs.setStringList(keyFavoriteIds, dedupDefault),
          'resetFavorites',
        );
        await _requireBoolWrite(
          prefs.setBool(keyInitializedFavorites, true),
          'resetFavoritesFlag',
        );
        await _requireBoolWrite(
          prefs.setString(keyLastCategory, 'Semua'),
          'resetCategory',
        );
        await _removeLocationKeysStrict(prefs);
        prefsOk = true;
      } catch (e) {
        prefsOk = false;
        prefsErr = e.toString();
      }
    });

    await _enqueueFile(() async {
      try {
        final Directory dir = await _resolveDocumentsDir();
        final File targetFile = File(
          '${dir.path}${Platform.pathSeparator}$localNotesFileName',
        );
        await _atomicWriteString(targetFile, '{}');

        // Hapus file backup migrasi & orphan temp yang dikelola aplikasi
        await for (final FileSystemEntity entity in dir.list()) {
          if (entity is File) {
            final String name = entity.uri.pathSegments.isNotEmpty
                ? entity.uri.pathSegments.last
                : '';
            if (name.startsWith('$localNotesFileName.migration_backup') ||
                name.startsWith('$localNotesFileName.tmp.')) {
              await entity.delete();
            }
          }
        }
        notesOk = true;
      } catch (e) {
        notesOk = false;
        notesErr = e.toString();
      }
    });

    return ResetResult(
      preferencesResetOk: prefsOk,
      notesResetOk: notesOk,
      preferencesError: prefsErr,
      notesError: notesErr,
    );
  }

  static List<String> _dedupeIds(List<String> ids) {
    final Set<String> seen = <String>{};
    final List<String> result = <String>[];
    for (final String id in ids) {
      final String trimmed = id.trim();
      if (trimmed.isNotEmpty && seen.add(trimmed)) {
        result.add(trimmed);
      }
    }
    return result;
  }
}

class _AliasRule {
  final String canonicalId;
  final String canonicalName;
  final String nameMatchKeyword;

  const _AliasRule({
    required this.canonicalId,
    required this.canonicalName,
    required this.nameMatchKeyword,
  });
}
