import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uts_aplikasi_rekomendasi_destinasi_wisata_kuliner_lokal/controllers/app_controller.dart';
import 'package:uts_aplikasi_rekomendasi_destinasi_wisata_kuliner_lokal/main.dart';
import 'package:uts_aplikasi_rekomendasi_destinasi_wisata_kuliner_lokal/models/destination_model.dart';
import 'package:uts_aplikasi_rekomendasi_destinasi_wisata_kuliner_lokal/models/itinerary_note_model.dart';
import 'package:uts_aplikasi_rekomendasi_destinasi_wisata_kuliner_lokal/services/persistence_service.dart';
import 'package:uts_aplikasi_rekomendasi_destinasi_wisata_kuliner_lokal/views/detail_page.dart';
import 'package:uts_aplikasi_rekomendasi_destinasi_wisata_kuliner_lokal/views/home_page.dart';
import 'package:uts_aplikasi_rekomendasi_destinasi_wisata_kuliner_lokal/views/saved_page.dart';
import 'package:uts_aplikasi_rekomendasi_destinasi_wisata_kuliner_lokal/widgets/destination_image.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDir;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('loka_flow_test_');
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  tearDown(() async {
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  Future<AppController> buildController({FileFaultHook? onBeforeRename}) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final PersistenceService persistence = PersistenceService(
      prefsProvider: () async => prefs,
      directoryProvider: () async => tempDir,
      onBeforeRename: onBeforeRename,
    );
    final AppController controller = AppController(
      persistenceService: persistence,
    );
    return controller;
  }

  group(
    'U13 - Cross-tab Favorites Sync, Explicit Undo & Detail Note Error Draft',
    () {
      testWidgets(
        'favorite removal & explicit Undo in Disimpan stays synced across tabs',
        (WidgetTester tester) async {
          final AppController controller = await buildController();
          await tester.runAsync(() => controller.initialize());

          await tester.pumpWidget(LokaNusantaraApp(controller: controller));
          await tester.pump(const Duration(milliseconds: 300));

          expect(controller.favoriteCount, 9);

          // Buka tab Disimpan
          await tester.tap(
            find
                .descendant(
                  of: find.byType(BottomNavigationBar),
                  matching: find.text('Disimpan'),
                )
                .last,
          );
          await tester.pump(const Duration(milliseconds: 300));

          expect(find.text('9 Favorit • 0 Catatan'), findsOneWidget);

          // Hapus favorit pertama pada Disimpan
          await tester.tap(
            find
                .descendant(
                  of: find.byType(SavedPage),
                  matching: find.byTooltip('Hapus dari favorit'),
                )
                .first,
          );
          await tester.pump();
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 100)),
          );
          await tester.pump(const Duration(milliseconds: 500));
          await tester.pump(const Duration(milliseconds: 500));

          expect(controller.favoriteCount, 8);
          expect(find.text('8 Favorit • 0 Catatan'), findsOneWidget);
          expect(find.text('BATAL'), findsOneWidget);

          // Undo eksplisit
          await tester.ensureVisible(find.text('BATAL'));
          await tester.tap(find.text('BATAL'));
          await tester.pump();
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 100)),
          );
          await tester.pump(const Duration(milliseconds: 500));

          expect(controller.favoriteCount, 9);
          expect(find.text('9 Favorit • 0 Catatan'), findsOneWidget);
        },
      );

      testWidgets(
        'Detail note write failure keeps dialog open and preserves draft',
        (WidgetTester tester) async {
          bool shouldFailRename = false;
          final AppController controller = await buildController(
            onBeforeRename: (_) async {
              if (shouldFailRename) {
                throw const FileSystemException('Simulated write failure');
              }
            },
          );
          await tester.runAsync(() => controller.initialize());
          shouldFailRename = true;
          final DestinationModel dest = controller.destinations.first;

          await tester.pumpWidget(
            AppControllerScope(
              controller: controller,
              child: MaterialApp(
                onGenerateRoute: (_) => MaterialPageRoute<void>(
                  settings: RouteSettings(
                    name: DetailPage.routeName,
                    arguments: dest,
                  ),
                  builder: (_) => const DetailPage(),
                ),
              ),
            ),
          );
          await tester.pump(const Duration(milliseconds: 200));

          final Finder writeBtn = find.text('Tulis Catatan Kunjungan');
          await tester.ensureVisible(writeBtn);
          await tester.pump();
          await tester.tap(writeBtn);
          await tester.pumpAndSettle();

          await tester.enterText(
            find.byType(TextField).last,
            'Draft penting jangan hilang',
          );
          await tester.pump();
          await tester.ensureVisible(find.text('Simpan'));
          await tester.tap(find.text('Simpan'));
          for (int i = 0; i < 60; i++) {
            await tester.pump(const Duration(milliseconds: 16));
            if (find
                .text('Perubahan catatan belum tersimpan. Coba lagi.')
                .evaluate()
                .isNotEmpty) {
              break;
            }
            await tester.runAsync(
              () => Future<void>.delayed(const Duration(milliseconds: 5)),
            );
          }

          // Dialog tetap terbuka dan draft masih utuh!
          expect(find.text('Tulis Catatan Kunjungan'), findsWidgets);
          expect(find.text('Draft penting jangan hilang'), findsOneWidget);
          expect(
            find.text('Perubahan catatan belum tersimpan. Coba lagi.'),
            findsOneWidget,
          );
        },
      );
    },
  );

  group(
    'U14 - Small Screen 320dp, Text Scale 1.3x, Empty Filter & Image Fallback',
    () {
      testWidgets(
        'renders all 4 tabs at 320dp width and 1.3x text scale without overflow error',
        (WidgetTester tester) async {
          tester.view.physicalSize = const Size(320, 640);
          tester.view.devicePixelRatio = 1.0;
          addTearDown(() {
            tester.view.resetPhysicalSize();
            tester.view.resetDevicePixelRatio();
          });

          final AppController controller = await buildController();
          await tester.runAsync(() => controller.initialize());

          await tester.pumpWidget(
            AppControllerScope(
              controller: controller,
              child: MaterialApp(
                builder: (context, child) => MediaQuery(
                  data: MediaQuery.of(context)
                      .copyWith(textScaler: const TextScaler.linear(1.3)),
                  child: child!,
                ),
                home: const HomePage(),
              ),
            ),
          );
          await tester.pump(const Duration(milliseconds: 300));
          expect(tester.takeException(), isNull);

          for (final String tabLabel in <String>[
            'Eksplor',
            'Disimpan',
            'Akun',
          ]) {
            await tester.tap(find.text(tabLabel));
            await tester.pump(const Duration(milliseconds: 200));
            expect(
              tester.takeException(),
              isNull,
              reason: 'Overflow/exception on tab $tabLabel at 320dp x 1.3x',
            );
          }

          await tester.tap(
            find
                .descendant(
                  of: find.byType(BottomNavigationBar),
                  matching: find.text('Disimpan'),
                )
                .last,
          );
          await tester.pump(const Duration(milliseconds: 200));
          await tester.tap(find.textContaining('Catatan ('));
          await tester.pump(const Duration(milliseconds: 200));
          expect(
            tester.takeException(),
            isNull,
            reason:
                'Overflow/exception on SavedPage Catatan segment 320dp x 1.3x',
          );
        },
      );

      testWidgets(
        'Beranda no-match search shows empty state with Reset filter',
        (WidgetTester tester) async {
          final AppController controller = await buildController();
          await tester.runAsync(() => controller.initialize());

          await tester.pumpWidget(LokaNusantaraApp(controller: controller));
          await tester.pump(const Duration(milliseconds: 300));

          await tester.enterText(
            find.byType(TextField).first,
            'destinasi_tidak_ada_xyz',
          );
          await tester.pump();

          expect(find.text('Tidak ada destinasi yang cocok.'), findsOneWidget);
          expect(find.text('Reset filter'), findsAtLeastNWidgets(1));

          await tester.tap(find.text('Reset filter').last);
          await tester.pump();
          expect(find.text('Destinasi Populer ⭐'), findsOneWidget);
        },
      );

      testWidgets(
        'DestinationImage renders fallback placeholder on empty URL',
        (WidgetTester tester) async {
          await tester.pumpWidget(
            const MaterialApp(
              home: Scaffold(
                body: DestinationImage(imageUrl: '', width: 120, height: 120),
              ),
            ),
          );
          expect(find.text('Foto tidak tersedia'), findsOneWidget);
        },
      );
    },
  );

  group('P1 - Saved Notes Segment (FR-11) & Home Nearby Section (FR-12)', () {
    testWidgets(
      'FR-11: SavedPage Catatan segment lists noted non-favorite destination and empty state CTA',
      (WidgetTester tester) async {
        final AppController controller = await buildController();
        await tester.runAsync(() => controller.initialize());

        // dest_03 Museum Angkut tidak termasuk favorit default (dest_01,02,04,05,08,09,11,13,16)
        final DestinationModel nonFav = controller.destinations.firstWhere(
          (d) => d.id == 'dest_03',
        );
        expect(nonFav.isFavorite, isFalse);

        await tester.pumpWidget(LokaNusantaraApp(controller: controller));
        await tester.pump(const Duration(milliseconds: 300));

        await tester.tap(find.text('Disimpan'));
        await tester.pump(const Duration(milliseconds: 200));
        await tester.tap(find.text('Catatan (0)'));
        await tester.pump(const Duration(milliseconds: 200));

        expect(find.text('Belum Ada Catatan Perjalanan'), findsOneWidget);
        expect(find.text('Jelajahi Destinasi'), findsOneWidget);

        await tester.runAsync(
          () => controller.saveNote(
            ItineraryNoteModel(
              destinationId: nonFav.id,
              destinationName: nonFav.name,
              plannedDate: '2026-12-20',
              noteText: 'Cek koleksi mobil klasik',
              updatedAt: '2026-12-17T12:00:00Z',
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 200));

        expect(find.text('Catatan (1)'), findsOneWidget);
        expect(find.text(nonFav.name), findsAtLeastNWidgets(1));
        expect(find.textContaining('Cek koleksi mobil klasik'), findsOneWidget);
      },
    );

    testWidgets(
      'FR-12: HomePage nearby section renders max 3 items and Lihat di Eksplor activates Terdekat',
      (WidgetTester tester) async {
        final AppController controller = await buildController();
        await tester.runAsync(() => controller.initialize());

        await tester.pumpWidget(LokaNusantaraApp(controller: controller));
        await tester.pump(const Duration(milliseconds: 300));

        expect(find.text('Terdekat dari acuan Anda'), findsOneWidget);
        expect(find.text('Lihat di Eksplor'), findsOneWidget);
        // Klojen default top-1 is Kopi Lonceng (357 m)
        expect(find.text('357 m'), findsOneWidget);

        await tester.ensureVisible(find.text('Lihat di Eksplor'));
        await tester.tap(find.text('Lihat di Eksplor'));
        await tester.pump(const Duration(milliseconds: 300));

        // CategoryPage active with Terdekat sort (first item shows 357 m)
        expect(find.text('Eksplor Wisata & Kuliner'), findsOneWidget);
        expect(find.textContaining('357 m'), findsAtLeastNWidgets(1));
      },
    );
  });
}
