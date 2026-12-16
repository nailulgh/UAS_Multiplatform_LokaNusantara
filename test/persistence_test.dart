import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uts_aplikasi_rekomendasi_destinasi_wisata_kuliner_lokal/models/itinerary_note_model.dart';
import 'package:uts_aplikasi_rekomendasi_destinasi_wisata_kuliner_lokal/models/location_reference_model.dart';
import 'package:uts_aplikasi_rekomendasi_destinasi_wisata_kuliner_lokal/services/persistence_service.dart';

class _FailingWritePrefs implements SharedPreferences {
  final SharedPreferences _inner;
  bool failAllWrites = true;

  _FailingWritePrefs(this._inner);

  @override
  Future<bool> setStringList(String key, List<String> value) async {
    if (failAllWrites) return false;
    return _inner.setStringList(key, value);
  }

  @override
  Future<bool> setBool(String key, bool value) async {
    if (failAllWrites) return false;
    return _inner.setBool(key, value);
  }

  @override
  Future<bool> setString(String key, String value) async {
    if (failAllWrites) return false;
    return _inner.setString(key, value);
  }

  @override
  Future<bool> setDouble(String key, double value) async =>
      failAllWrites ? false : _inner.setDouble(key, value);

  @override
  Future<bool> setInt(String key, int value) async =>
      failAllWrites ? false : _inner.setInt(key, value);

  @override
  Future<bool> remove(String key) async =>
      failAllWrites ? false : _inner.remove(key);

  @override
  Future<bool> clear() async => failAllWrites ? false : _inner.clear();

  @override
  // ignore: deprecated_member_use
  Future<bool> commit() async => _inner.commit();

  @override
  bool containsKey(String key) => _inner.containsKey(key);

  @override
  Object? get(String key) => _inner.get(key);

  @override
  bool? getBool(String key) => _inner.getBool(key);

  @override
  double? getDouble(String key) => _inner.getDouble(key);

  @override
  int? getInt(String key) => _inner.getInt(key);

  @override
  Set<String> getKeys() => _inner.getKeys();

  @override
  String? getString(String key) => _inner.getString(key);

  @override
  List<String>? getStringList(String key) => _inner.getStringList(key);

  @override
  Future<void> reload() => _inner.reload();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDir;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('loka_persist_test_');
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  tearDown(() async {
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  PersistenceService makeService({
    SharedPreferencesProvider? prefsProvider,
    FileFaultHook? onBeforeTempWrite,
    FileFaultHook? onBeforeRename,
    DirectoryProvider? directoryProvider,
  }) {
    return PersistenceService(
      prefsProvider: prefsProvider,
      directoryProvider: directoryProvider ?? () async => tempDir,
      onBeforeTempWrite: onBeforeTempWrite,
      onBeforeRename: onBeforeRename,
    );
  }

  group('U07 - SharedPreferences Favorites & Failure Rollback', () {
    test(
      'seeds default favorites only once and persists empty list []',
      () async {
        final PersistenceService service = makeService();
        final List<String> defaults = <String>['dest_01', 'dest_02', 'dest_01'];

        final List<String> initial = await service.loadFavoriteIds(defaults);
        expect(initial, <String>['dest_01', 'dest_02']);

        // Hapus semua favorit
        await service.setFavoriteStatus('dest_01', false);
        await service.setFavoriteStatus('dest_02', false);

        // Reload berikutnya TIDAK boleh re-seed ke default!
        final List<String> afterClear = await service.loadFavoriteIds(defaults);
        expect(afterClear, isEmpty);
      },
    );

    test(
      'throws StorageException on write failure without corrupting state',
      () async {
        SharedPreferences.setMockInitialValues(<String, Object>{
          PersistenceService.keyFavoriteIds: <String>['dest_01'],
          PersistenceService.keyInitializedFavorites: true,
        });
        final SharedPreferences basePrefs =
            await SharedPreferences.getInstance();
        final _FailingWritePrefs failingPrefs = _FailingWritePrefs(basePrefs);
        final PersistenceService service = makeService(
          prefsProvider: () async => failingPrefs,
        );

        await expectLater(
          service.setFavoriteStatus('dest_02', true),
          throwsA(isA<StorageException>()),
        );

        // State committed tetap ['dest_01']
        final List<String> loaded = await service.loadFavoriteIds(<String>[
          'dest_01',
        ]);
        expect(loaded, <String>['dest_01']);
      },
    );
  });

  group('U08 - Location Reference Migration, Corrupt Guard & Clear', () {
    test(
      'migrates legacy 4 keys as manualReference and removes legacy keys',
      () async {
        SharedPreferences.setMockInitialValues(<String, Object>{
          PersistenceService.keyUserDistrict: 'Batu',
          PersistenceService.keyUserCity: 'Kota Wisata Batu',
          PersistenceService.keyUserLat: -7.8712,
          PersistenceService.keyUserLng: 112.5273,
        });
        final PersistenceService service = makeService();

        final LocationLoadResult result = await service.loadLocationReference();
        expect(result.isCorrupt, isFalse);
        expect(result.migratedFromLegacy, isTrue);
        expect(result.reference.source, LocationSource.manualReference);
        expect(result.reference.isDevice, isFalse);
        expect(result.reference.latitude, closeTo(-7.8712, 1e-6));
        expect(result.reference.longitude, closeTo(112.5273, 1e-6));

        final SharedPreferences prefs = await SharedPreferences.getInstance();
        expect(
          prefs.containsKey(PersistenceService.keyLocationReferenceV2),
          isTrue,
        );
        expect(prefs.containsKey(PersistenceService.keyUserDistrict), isFalse);
        expect(prefs.containsKey(PersistenceService.keyUserLat), isFalse);
      },
    );

    test('corrupt v2 falls back temporarily without overwriting or resurrecting legacy', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        PersistenceService.keyLocationReferenceV2: '{corrupt-json',
        PersistenceService.keyUserDistrict: 'Batu',
        PersistenceService.keyUserCity: 'Kota Batu',
        PersistenceService.keyUserLat: -7.8712,
        PersistenceService.keyUserLng: 112.5273,
      });
      final PersistenceService service = makeService();

      final LocationLoadResult result = await service.loadLocationReference();
      expect(result.isCorrupt, isTrue);
      expect(result.reference.source, LocationSource.defaultReference);

      // Corrupt key tidak ditimpa diam-diam
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      expect(
        prefs.getString(PersistenceService.keyLocationReferenceV2),
        '{corrupt-json',
      );
    });

    test(
      'clearLocationReference removes v2 and legacy without touching favorites',
      () async {
        final PersistenceService service = makeService();
        await service.saveFavoriteIds(<String>['dest_01']);
        await service.saveLocationReference(
          LocationReferenceModel(
            source: LocationSource.device,
            label: 'Lokasi perangkat',
            latitude: -7.95,
            longitude: 112.61,
            capturedAt: DateTime.now().toUtc().toIso8601String(),
            accuracyMeters: 12.0,
          ),
        );

        await service.clearLocationReference();
        final LocationLoadResult reloaded = await service
            .loadLocationReference();
        expect(reloaded.reference.source, LocationSource.defaultReference);
        expect(reloaded.reference.isDevice, isFalse);

        final List<String> favs = await service.loadFavoriteIds(<String>[]);
        expect(favs, <String>['dest_01']);
      },
    );
  });

  group('U09 & U10 - File Notes CRUD, Migration, Corrupt & Atomic Fail Injection', () {
    test(
      'fresh absent file initializes empty {} with no fake seed notes',
      () async {
        final PersistenceService service = makeService();
        final NotesLoadResult loaded = await service.loadAllNotes();
        expect(loaded.isCorrupt, isFalse);
        expect(loaded.notes, isEmpty);

        final File notesFile = File(loaded.filePath);
        expect(await notesFile.exists(), isTrue);
        expect(await notesFile.readAsString(), '{}');
      },
    );

    test(
      'CRUD two separate notes preserves all fields independently',
      () async {
        final PersistenceService service = makeService();
        const ItineraryNoteModel note1 = ItineraryNoteModel(
          destinationId: 'dest_01',
          destinationName: 'Taman Nasional Bromo Tengger Semeru',
          plannedDate: '2026-12-20',
          noteText: 'Bawa jaket tebal',
          updatedAt: '2026-12-16T08:00:00Z',
        );
        const ItineraryNoteModel note5 = ItineraryNoteModel(
          destinationId: 'dest_05',
          destinationName: 'Bakso President Malang (Pinggir Rel)',
          plannedDate: '2026-12-21',
          noteText: 'Pesan bakso bakar',
          updatedAt: '2026-12-16T09:00:00Z',
        );

        await service.writeNoteToFile(note1);
        await service.writeNoteToFile(note5);

        final Map<String, ItineraryNoteModel> both = await service
            .readAllNotesFromFile();
        expect(both.length, 2);
        expect(both['dest_01']!.noteText, 'Bawa jaket tebal');
        expect(both['dest_05']!.plannedDate, '2026-12-21');

        await service.writeNoteToFile(
          note1.copyWith(noteText: 'Bawa jaket & sarung tangan'),
        );
        await service.deleteNoteFromFile('dest_05');

        final Map<String, ItineraryNoteModel> after = await service
            .readAllNotesFromFile();
        expect(after.length, 1);
        expect(after['dest_01']!.noteText, 'Bawa jaket & sarung tangan');
        expect(after['dest_05'], isNull);
      },
    );

    test('migrates dest-001/dest-005 idempotently with byte-identical backup & preserves unknown/conflict', () async {
      final File notesFile = File(
        '${tempDir.path}${Platform.pathSeparator}${PersistenceService.localNotesFileName}',
      );
      final Map<String, dynamic> legacyPayload = <String, dynamic>{
        'dest-001': <String, dynamic>{
          'destination_id': 'dest-001',
          'destination_name': 'Taman Nasional Gunung Bromo',
          'planned_date': '25 Oktober 2026',
          'note_text': 'Berangkat pagi',
          'updated_at': '16 Okt 2026, 08:00 WIB',
          'custom_attr': 'keep_me',
        },
        'dest-005': <String, dynamic>{
          'destination_id': 'dest-005',
          'destination_name': 'Bakso President Malang',
          'planned_date': '26 Oktober 2026',
          'note_text': 'Bakso bakar pedas',
          'updated_at': '16 Okt 2026, 09:15 WIB',
        },
        'dest_05': <String, dynamic>{
          'destination_id': 'dest_05',
          'destination_name': 'Bakso President Malang (Pinggir Rel)',
          'planned_date': '2026-12-22',
          'note_text': 'Catatan baru canonical',
          'updated_at': '2026-12-16T07:00:00Z',
        },
        'unknown_99': <String, dynamic>{
          'destination_id': 'unknown_99',
          'destination_name': 'Lokasi Khusus',
          'planned_date': 'Belum ditentukan',
          'note_text': 'Pertahankan non-destruktif',
          'updated_at': '2026-12-16T07:00:00Z',
        },
      };
      final String originalBytes = const JsonEncoder.withIndent('  ')
          .convert(legacyPayload);
      await notesFile.writeAsString(originalBytes, flush: true);

      final PersistenceService service = makeService();
      final NotesLoadResult first = await service.loadAllNotes(
        canonicalCatalogIds: <String>{'dest_01', 'dest_05'},
      );

      expect(first.migrated, isTrue);
      expect(first.hasMigrationBackup, isTrue);
      // dest-001 termigrasi ke dest_01
      expect(first.notes['dest_01']?.noteText, 'Berangkat pagi');
      expect(first.notes['dest_01']?.extraFields['custom_attr'], 'keep_me');
      // dest-005 konflik dengan dest_05 -> canonical dipertahankan, conflict dicatat
      expect(first.notes['dest_05']?.noteText, 'Catatan baru canonical');
      expect(first.conflictIds, <String>['dest-005']);
      expect(first.unmappedIds, <String>['unknown_99']);

      // Backup byte-identik dengan original
      final File backup = File(
        '${tempDir.path}${Platform.pathSeparator}${PersistenceService.migrationBackupFileName}',
      );
      expect(await backup.readAsString(), originalBytes);

      // Idempotent pada load kedua
      final NotesLoadResult second = await service.loadAllNotes(
        canonicalCatalogIds: <String>{'dest_01', 'dest_05'},
      );
      expect(second.migrated, isFalse);
      expect(second.rawEntries.containsKey('dest-005'), isTrue);
      expect(second.rawEntries.containsKey('unknown_99'), isTrue);
    });

    test('corrupt JSON is never overwritten and rejects normal writes', () async {
      final File notesFile = File(
        '${tempDir.path}${Platform.pathSeparator}${PersistenceService.localNotesFileName}',
      );
      await notesFile.writeAsString('{broken-json', flush: true);

      final PersistenceService service = makeService();
      final NotesLoadResult loaded = await service.loadAllNotes();
      expect(loaded.isCorrupt, isTrue);
      expect(await notesFile.readAsString(), '{broken-json');

      await expectLater(
        service.writeNoteToFile(
          const ItineraryNoteModel(
            destinationId: 'dest_01',
            destinationName: 'Bromo',
            plannedDate: '2026-12-20',
            noteText: 'Test',
            updatedAt: '2026-12-16T08:00:00Z',
          ),
        ),
        throwsA(isA<CorruptNotesException>()),
      );
      expect(await notesFile.readAsString(), '{broken-json');
    });

    test(
      'atomic write failure during rename keeps original note intact',
      () async {
        final PersistenceService healthy = makeService();
        await healthy.writeNoteToFile(
          const ItineraryNoteModel(
            destinationId: 'dest_01',
            destinationName: 'Bromo',
            plannedDate: '2026-12-20',
            noteText: 'Original text',
            updatedAt: '2026-12-16T08:00:00Z',
          ),
        );

        final PersistenceService failingRename = makeService(
          onBeforeRename: (_) async {
            throw const FileSystemException('Simulated rename I/O error');
          },
        );

        await expectLater(
          failingRename.writeNoteToFile(
            const ItineraryNoteModel(
              destinationId: 'dest_01',
              destinationName: 'Bromo',
              plannedDate: '2026-12-21',
              noteText: 'Overwritten text',
              updatedAt: '2026-12-16T09:00:00Z',
            ),
          ),
          throwsA(isA<StorageException>()),
        );

        final Map<String, ItineraryNoteModel> recovered = await healthy
            .readAllNotesFromFile();
        expect(recovered['dest_01']?.noteText, 'Original text');
      },
    );

    test('throws StorageException when documents directory fails (no systemTemp fallback)', () async {
      final PersistenceService brokenDir = makeService(
        directoryProvider: () async => throw Exception('No documents dir'),
      );

      await expectLater(
        brokenDir.loadAllNotes(),
        throwsA(isA<StorageException>()),
      );
    });

    test('resetAllPersistenceData preserves unrelated prefs keys and resets app keys', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'unrelated_external_key': 'keep_this',
      });
      final PersistenceService service = makeService();
      await service.saveFavoriteIds(<String>['dest_01']);
      await service.saveLastCategory('Wisata Alam');
      await service.writeNoteToFile(
        const ItineraryNoteModel(
          destinationId: 'dest_01',
          destinationName: 'Bromo',
          plannedDate: '2026-12-20',
          noteText: 'Will reset',
          updatedAt: '2026-12-16T08:00:00Z',
        ),
      );

      final ResetResult res = await service.resetAllPersistenceData(
        defaultFavoriteIds: <String>['dest_01', 'dest_02'],
      );
      expect(res.isFullSuccess, isTrue);

      final SharedPreferences prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('unrelated_external_key'), 'keep_this');
      expect(await service.loadFavoriteIds(<String>[]), <String>[
        'dest_01',
        'dest_02',
      ]);
      expect(await service.loadLastCategory(), 'Semua');
      expect((await service.readAllNotesFromFile()), isEmpty);
    });
  });
}
