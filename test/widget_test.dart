import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uts_aplikasi_rekomendasi_destinasi_wisata_kuliner_lokal/controllers/app_controller.dart';
import 'package:uts_aplikasi_rekomendasi_destinasi_wisata_kuliner_lokal/main.dart';
import 'package:uts_aplikasi_rekomendasi_destinasi_wisata_kuliner_lokal/models/itinerary_note_model.dart';
import 'package:uts_aplikasi_rekomendasi_destinasi_wisata_kuliner_lokal/services/persistence_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDir;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('loka_widget_test_');
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  tearDown(() async {
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  test(
    'PersistenceService smoke - isolated temp dir CRUD & favorites',
    () async {
      final PersistenceService service = PersistenceService(
        directoryProvider: () async => tempDir,
      );

      final List<String> initialFavs = await service.loadFavoriteIds(<String>[
        'dest_01',
        'dest_02',
      ]);
      expect(initialFavs, <String>['dest_01', 'dest_02']);

      final bool toggled = await service.toggleFavoriteId('dest_03');
      expect(toggled, isTrue);

      const ItineraryNoteModel testNote = ItineraryNoteModel(
        destinationId: 'dest_01',
        destinationName: 'Taman Nasional Bromo Tengger Semeru',
        plannedDate: '2026-12-20',
        noteText: 'Uji simpan catatan ke file JSON lokal.',
        updatedAt: '2026-12-16T08:00:00Z',
      );
      await service.writeNoteToFile(testNote);
      final ItineraryNoteModel? readBack = await service.readNoteForDestination(
        'dest_01',
      );
      expect(readBack, isNotNull);
      expect(readBack!.destinationName, 'Taman Nasional Bromo Tengger Semeru');
      expect(readBack.noteText, 'Uji simpan catatan ke file JSON lokal.');
    },
  );

  testWidgets('App smoke test - loads LokaNusantaraApp and 16 destinations', (
    WidgetTester tester,
  ) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final PersistenceService service = PersistenceService(
      prefsProvider: () async => prefs,
      directoryProvider: () async => tempDir,
    );
    final AppController controller = AppController(persistenceService: service);
    await tester.runAsync(() => controller.initialize());

    await tester.pumpWidget(LokaNusantaraApp(controller: controller));
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.byType(LokaNusantaraApp), findsOneWidget);
    expect(controller.destinations.length, 16);
    expect(controller.favoriteCount, 9);
    expect(find.text('Jelajahi Malang Raya'), findsOneWidget);
  });
}
