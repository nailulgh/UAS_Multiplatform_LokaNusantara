import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uts_aplikasi_rekomendasi_destinasi_wisata_kuliner_lokal/controllers/app_controller.dart';
import 'package:uts_aplikasi_rekomendasi_destinasi_wisata_kuliner_lokal/models/itinerary_note_model.dart';
import 'package:uts_aplikasi_rekomendasi_destinasi_wisata_kuliner_lokal/models/location_reference_model.dart';
import 'package:uts_aplikasi_rekomendasi_destinasi_wisata_kuliner_lokal/services/location_service.dart';
import 'package:uts_aplikasi_rekomendasi_destinasi_wisata_kuliner_lokal/services/persistence_service.dart';
import 'package:uts_aplikasi_rekomendasi_destinasi_wisata_kuliner_lokal/widgets/location_picker_sheet.dart';

class _FakeLocationPlatformAdapter implements LocationPlatformAdapter {
  bool serviceEnabled = true;
  LocationPermission initialPermission = LocationPermission.whileInUse;
  LocationPermission requestedPermissionResult = LocationPermission.whileInUse;
  int requestPermissionCalls = 0;
  int getCurrentPositionCalls = 0;
  int openAppSettingsCalls = 0;
  int openLocationSettingsCalls = 0;
  Future<LocationFixData> Function(Duration timeLimit)? positionHandler;

  @override
  Future<bool> isLocationServiceEnabled() async => serviceEnabled;

  @override
  Future<LocationPermission> checkPermission() async => initialPermission;

  @override
  Future<LocationPermission> requestPermission() async {
    requestPermissionCalls++;
    initialPermission = requestedPermissionResult;
    return requestedPermissionResult;
  }

  @override
  Future<LocationFixData> getCurrentPosition({
    required Duration timeLimit,
  }) async {
    getCurrentPositionCalls++;
    if (positionHandler != null) {
      return positionHandler!(timeLimit);
    }
    return LocationFixData(
      latitude: -7.9826,
      longitude: 112.6308,
      accuracyMeters: 15.0,
      timestamp: DateTime.utc(2026, 12, 16, 10, 0),
    );
  }

  @override
  Future<bool> openAppSettings() async {
    openAppSettingsCalls++;
    return true;
  }

  @override
  Future<bool> openLocationSettings() async {
    openLocationSettingsCalls++;
    return true;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDir;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('loka_loc_test_');
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  tearDown(() async {
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  group('U05 - LocationService Typed Outcomes & Guards', () {
    test('returns serviceDisabled without requesting permission', () async {
      final _FakeLocationPlatformAdapter adapter =
          _FakeLocationPlatformAdapter()..serviceEnabled = false;
      final LocationService service = LocationService(adapter: adapter);

      final LocationFetchResult res = await service.requestCurrentLocation();
      expect(res.status, LocationFetchStatus.serviceDisabled);
      expect(res.isSuccess, isFalse);
      expect(adapter.requestPermissionCalls, 0);
      expect(adapter.getCurrentPositionCalls, 0);
    });

    test('requests permission once when denied and handles denied', () async {
      final _FakeLocationPlatformAdapter adapter =
          _FakeLocationPlatformAdapter()
            ..initialPermission = LocationPermission.denied
            ..requestedPermissionResult = LocationPermission.denied;
      final LocationService service = LocationService(adapter: adapter);

      final LocationFetchResult res = await service.requestCurrentLocation();
      expect(res.status, LocationFetchStatus.denied);
      expect(adapter.requestPermissionCalls, 1);
      expect(adapter.getCurrentPositionCalls, 0);
    });

    test('handles deniedForever without permission loop', () async {
      final _FakeLocationPlatformAdapter adapter =
          _FakeLocationPlatformAdapter()
            ..initialPermission = LocationPermission.deniedForever;
      final LocationService service = LocationService(adapter: adapter);

      final LocationFetchResult res = await service.requestCurrentLocation();
      expect(res.status, LocationFetchStatus.deniedForever);
      expect(adapter.requestPermissionCalls, 0);
    });

    test('returns valid device LocationReferenceModel on grant (including approximate)', () async {
      final _FakeLocationPlatformAdapter adapter =
          _FakeLocationPlatformAdapter()
            ..initialPermission = LocationPermission.denied
            ..requestedPermissionResult = LocationPermission.whileInUse
            ..positionHandler = (_) async => LocationFixData(
              latitude: -7.8712,
              longitude: 112.5273,
              accuracyMeters: 450.0,
              timestamp: DateTime.utc(2026, 12, 16, 11, 30),
            );
      final LocationService service = LocationService(adapter: adapter);

      final LocationFetchResult res = await service.requestCurrentLocation();
      expect(res.isSuccess, isTrue);
      expect(res.reference!.source, LocationSource.device);
      expect(res.reference!.latitude, -7.8712);
      expect(res.reference!.longitude, 112.5273);
      expect(res.reference!.accuracyMeters, 450.0);
      expect(res.reference!.timestampFromOs, isTrue);
      expect(res.reference!.isFromCurrentSession, isTrue);
    });

    test('handles timeout and MissingPluginException safely', () async {
      final _FakeLocationPlatformAdapter timeoutAdapter =
          _FakeLocationPlatformAdapter()
            ..positionHandler = (_) =>
                Future<LocationFixData>.error(TimeoutException('timed out'));
      final LocationFetchResult timeoutRes = await LocationService(
        adapter: timeoutAdapter,
      ).requestCurrentLocation();
      expect(timeoutRes.status, LocationFetchStatus.timeout);

      final _FakeLocationPlatformAdapter missingAdapter =
          _FakeLocationPlatformAdapter()
            ..positionHandler = (_) => Future<LocationFixData>.error(
              MissingPluginException('no plugin'),
            );
      final LocationFetchResult missingRes = await LocationService(
        adapter: missingAdapter,
      ).requestCurrentLocation();
      expect(missingRes.status, LocationFetchStatus.unavailableOrError);
    });
  });

  group('U06 - AppController Location Concurrency, Token & Lifecycle', () {
    test(
      'does not auto-request GPS on initialize and guards double tap',
      () async {
        final SharedPreferences prefs = await SharedPreferences.getInstance();
        final Completer<LocationFixData> gate = Completer<LocationFixData>();
        final _FakeLocationPlatformAdapter adapter =
            _FakeLocationPlatformAdapter()
              ..positionHandler = (_) => gate.future;

        final AppController controller = AppController(
          persistenceService: PersistenceService(
            prefsProvider: () async => prefs,
            directoryProvider: () async => tempDir,
          ),
          locationService: LocationService(adapter: adapter),
        );
        await controller.initialize();
        expect(adapter.getCurrentPositionCalls, 0);
        expect(
          controller.locationReference.source,
          LocationSource.defaultReference,
        );

        final Future<LocationFetchResult> first = controller
            .requestDeviceLocation();
        expect(controller.isLocationBusy, isTrue);
        await Future<void>.delayed(Duration.zero);

        final LocationFetchResult second = await controller
            .requestDeviceLocation();
        expect(second.isSuccess, isFalse);
        expect(adapter.getCurrentPositionCalls, 1);

        gate.complete(
          LocationFixData(
            latitude: -7.9826,
            longitude: 112.6308,
            accuracyMeters: 12.0,
            timestamp: DateTime.utc(2026, 12, 16, 12, 0),
          ),
        );
        final LocationFetchResult firstRes = await first;
        expect(firstRes.isSuccess, isTrue);
        expect(controller.isLocationBusy, isFalse);
        expect(controller.locationReference.isDevice, isTrue);
      },
    );

    test(
      'manual selection while GPS in flight supersedes stale GPS result',
      () async {
        final SharedPreferences prefs = await SharedPreferences.getInstance();
        final Completer<LocationFixData> gate = Completer<LocationFixData>();
        final _FakeLocationPlatformAdapter adapter =
            _FakeLocationPlatformAdapter()
              ..positionHandler = (_) => gate.future;

        final AppController controller = AppController(
          persistenceService: PersistenceService(
            prefsProvider: () async => prefs,
            directoryProvider: () async => tempDir,
          ),
          locationService: LocationService(adapter: adapter),
        );
        await controller.initialize();

        final Future<LocationFetchResult> inflightGps = controller
            .requestDeviceLocation();

        // Pengguna memilih Batu manual saat GPS masih loading
        final ActionResult manualRes = await controller.selectManualLocation(
          LocationReferenceModel.manualBatu,
        );
        expect(manualRes.success, isTrue);

        // GPS akhirnya selesai dengan koordinat lain -> harus diabaikan
        gate.complete(
          LocationFixData(
            latitude: -7.9826,
            longitude: 112.6308,
            accuracyMeters: 10.0,
            timestamp: DateTime.utc(2026, 12, 16, 12, 5),
          ),
        );
        final LocationFetchResult gpsRes = await inflightGps;
        expect(gpsRes.isSuccess, isFalse);
        expect(
          controller.locationReference.source,
          LocationSource.manualReference,
        );
        expect(controller.locationReference.district, 'Batu');
      },
    );

    test('refreshAll preserves current-session device label and notesCount counts canonical notes only', () async {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final PersistenceService persistence = PersistenceService(
        prefsProvider: () async => prefs,
        directoryProvider: () async => tempDir,
      );
      final _FakeLocationPlatformAdapter adapter =
          _FakeLocationPlatformAdapter();

      final AppController controller = AppController(
        persistenceService: persistence,
        locationService: LocationService(adapter: adapter),
      );
      await controller.initialize();

      final LocationFetchResult gpsRes = await controller
          .requestDeviceLocation();
      expect(gpsRes.isSuccess, isTrue);
      expect(controller.locationReference.isFromCurrentSession, isTrue);
      expect(
        controller.locationReference.sourceDisplayLabel,
        'Lokasi perangkat',
      );

      await controller.refreshAll();
      expect(controller.locationReference.isFromCurrentSession, isTrue);
      expect(
        controller.locationReference.sourceDisplayLabel,
        'Lokasi perangkat',
      );

      await controller.saveNote(
        const ItineraryNoteModel(
          destinationId: 'dest_01',
          destinationName: 'Taman Nasional Bromo Tengger Semeru',
          plannedDate: '2026-12-20',
          noteText: 'Catatan kanonik',
          updatedAt: '2026-12-17T10:00:00Z',
        ),
      );
      await controller.saveNote(
        const ItineraryNoteModel(
          destinationId: 'unmapped_999',
          destinationName: 'Unmapped',
          plannedDate: 'Belum ditentukan',
          noteText: 'Catatan non-katalog',
          updatedAt: '2026-12-17T10:00:00Z',
        ),
      );
      final StorageDiagnostics? diag = await controller.loadDiagnostics();
      expect(controller.notesCount, 1);
      expect(diag?.notesCount, 1);
      expect(controller.unmappedNoteIds, contains('unmapped_999'));
    });

    test('resetAllData guards concurrent calls', () async {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final AppController controller = AppController(
        persistenceService: PersistenceService(
          prefsProvider: () async => prefs,
          directoryProvider: () async => tempDir,
        ),
        locationService: LocationService(
          adapter: _FakeLocationPlatformAdapter(),
        ),
      );
      await controller.initialize();

      final Future<ResetResult> firstReset = controller.resetAllData();
      final ResetResult concurrentReset = await controller.resetAllData();
      expect(concurrentReset.isFullSuccess, isFalse);
      expect(concurrentReset.preferencesError, isNotNull);

      final ResetResult firstRes = await firstReset;
      expect(firstRes.isFullSuccess, isTrue);
    });
  });

  group('U12 - LocationPickerSheet Widget States', () {
    testWidgets(
      'shows loading, deniedForever Settings CTA, and manual fallback',
      (WidgetTester tester) async {
        final SharedPreferences prefs = await SharedPreferences.getInstance();
        final _FakeLocationPlatformAdapter adapter =
            _FakeLocationPlatformAdapter()
              ..initialPermission = LocationPermission.deniedForever;

        final AppController controller = AppController(
          persistenceService: PersistenceService(
            prefsProvider: () async => prefs,
            directoryProvider: () async => tempDir,
          ),
          locationService: LocationService(adapter: adapter),
        );
        await tester.runAsync(() => controller.initialize());

        await tester.pumpWidget(
          AppControllerScope(
            controller: controller,
            child: const MaterialApp(
              home: Scaffold(body: LocationPickerSheet()),
            ),
          ),
        );

        await tester.tap(find.text('Gunakan lokasi perangkat'));
        await tester.pumpAndSettle();

        expect(
          find.text('Aktifkan izin lokasi melalui pengaturan aplikasi.'),
          findsOneWidget,
        );
        expect(find.text('Buka pengaturan'), findsOneWidget);

        await tester.tap(find.text('Buka pengaturan'));
        await tester.pump();
        expect(adapter.openAppSettingsCalls, 1);

        // Fallback manual ke Batu
        final Finder batuTile = find.text('Acuan: Batu, Kota Batu');
        await tester.ensureVisible(batuTile);
        await tester.pump();
        await tester.tap(batuTile);
        await tester.pump(const Duration(milliseconds: 200));
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)),
        );
        await tester.pump();
        expect(controller.locationReference.district, 'Batu');
      },
    );
  });
}
