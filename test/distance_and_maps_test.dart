import 'package:flutter_test/flutter_test.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:uts_aplikasi_rekomendasi_destinasi_wisata_kuliner_lokal/models/destination_model.dart';
import 'package:uts_aplikasi_rekomendasi_destinasi_wisata_kuliner_lokal/models/location_reference_model.dart';
import 'package:uts_aplikasi_rekomendasi_destinasi_wisata_kuliner_lokal/services/catalog_service.dart';
import 'package:uts_aplikasi_rekomendasi_destinasi_wisata_kuliner_lokal/services/distance_service.dart';
import 'package:uts_aplikasi_rekomendasi_destinasi_wisata_kuliner_lokal/services/map_launcher_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('U03 - DistanceService Haversine & Indonesian Formatting', () {
    test('returns 0 for identical coords, symmetric, non-negative, and null for invalid', () {
      final double? zero = DistanceService.haversineMeters(
        fromLat: -7.9826,
        fromLng: 112.6308,
        toLat: -7.9826,
        toLng: 112.6308,
      );
      expect(zero, 0.0);

      final double? ab = DistanceService.haversineMeters(
        fromLat: -7.9826,
        fromLng: 112.6308,
        toLat: -7.8712,
        toLng: 112.5273,
      );
      final double? ba = DistanceService.haversineMeters(
        fromLat: -7.8712,
        fromLng: 112.5273,
        toLat: -7.9826,
        toLng: 112.6308,
      );
      expect(ab, isNotNull);
      expect(ab!, greaterThan(0));
      expect(ab, closeTo(ba!, 1e-6));

      expect(
        DistanceService.haversineMeters(
          fromLat: double.nan,
          fromLng: 112.63,
          toLat: -7.98,
          toLng: 112.63,
        ),
        isNull,
      );
      expect(
        DistanceService.haversineMeters(
          fromLat: -95.0,
          fromLng: 112.63,
          toLat: -7.98,
          toLng: 112.63,
        ),
        isNull,
      );
    });

    test('formats meter (<1km), comma km (>=1km), and unavailable', () {
      expect(DistanceService.formatDistance(357.2), '357 m');
      expect(DistanceService.formatDistance(999.4), '999 m');
      expect(DistanceService.formatDistance(999.6), '1,0 km');
      expect(DistanceService.formatDistance(1000.0), '1,0 km');
      expect(DistanceService.formatDistance(2440.0), '2,4 km');
      expect(DistanceService.formatDistance(null), 'Jarak tidak tersedia');
    });
  });

  group('U04 - PRD Klojen/Batu Fixture Ranking & Tie-Break', () {
    test(
      'ranks top 3 Klojen and top 3 Batu per PRD fixture tolerances',
      () async {
        final List<DestinationModel> catalog = await CatalogService()
            .loadCatalog();

        final List<DestinationModel> byKlojen =
            List<DestinationModel>.from(catalog)..sort(
              (a, b) => DistanceService.compareByDistance(
                a,
                b,
                LocationReferenceModel.defaultKlojen,
              ),
            );

        expect(byKlojen[0].id, 'dest_16');
        expect(byKlojen[1].id, 'dest_06');
        expect(byKlojen[2].id, 'dest_09');

        expect(
          DistanceService.distanceMeters(
            LocationReferenceModel.defaultKlojen,
            byKlojen[0],
          ),
          closeTo(357.0, 10.0),
        );
        expect(
          DistanceService.distanceMeters(
            LocationReferenceModel.defaultKlojen,
            byKlojen[1],
          ),
          closeTo(413.0, 10.0),
        );
        expect(
          DistanceService.distanceMeters(
            LocationReferenceModel.defaultKlojen,
            byKlojen[2],
          ),
          closeTo(490.0, 10.0),
        );

        final List<DestinationModel> byBatu =
            List<DestinationModel>.from(catalog)..sort(
              (a, b) => DistanceService.compareByDistance(
                a,
                b,
                LocationReferenceModel.manualBatu,
              ),
            );

        expect(byBatu[0].id, 'dest_10');
        expect(byBatu[1].id, 'dest_02');
        expect(byBatu[2].id, 'dest_03');

        expect(
          DistanceService.distanceMeters(
            LocationReferenceModel.manualBatu,
            byBatu[0],
          ),
          closeTo(5.0, 10.0),
        );
        expect(
          DistanceService.distanceMeters(
            LocationReferenceModel.manualBatu,
            byBatu[1],
          ),
          closeTo(1152.0, 15.0),
        );
        expect(
          DistanceService.distanceMeters(
            LocationReferenceModel.manualBatu,
            byBatu[2],
          ),
          closeTo(2021.0, 25.0),
        );
      },
    );

    test('places invalid coordinates last and tie-breaks equal distances by ID ascending', () {
      DestinationModel makeDest(String id, double lat, double lng) {
        return DestinationModel(
          id: id,
          name: id,
          category: 'Wisata Alam',
          categoryId: 'nature',
          ticketPrice: 0,
          formattedPrice: 'Gratis',
          rating: 4.5,
          reviewCount: 10,
          openHours: '08.00',
          address: 'Malang',
          city: 'Kota Malang',
          district: 'Klojen',
          latitude: lat,
          longitude: lng,
          imageUrl: '',
          gallery: const <String>[],
          description: '',
          facilities: const <String>[],
          phone: '',
        );
      }

      final List<DestinationModel> items = <DestinationModel>[
        makeDest('dest_invalid', double.nan, 112.63),
        makeDest('dest_02', -7.9826, 112.6308),
        makeDest('dest_01', -7.9826, 112.6308),
      ];

      items.sort(
        (a, b) => DistanceService.compareByDistance(
          a,
          b,
          LocationReferenceModel.defaultKlojen,
        ),
      );

      expect(items.map((e) => e.id).toList(), <String>[
        'dest_01',
        'dest_02',
        'dest_invalid',
      ]);
    });
  });

  group('U11 - MapLauncherService URIs, Launch Failures & Clipboard', () {
    DestinationModel sampleDest({
      double lat = -7.9424936,
      double lng = 112.9530122,
    }) {
      return DestinationModel(
        id: 'dest_01',
        name: 'Bromo',
        category: 'Wisata Alam',
        categoryId: 'nature',
        ticketPrice: 35000,
        formattedPrice: 'Rp 35.000',
        rating: 4.9,
        reviewCount: 100,
        openHours: '24 Jam',
        address: 'TNBTS',
        city: 'Kabupaten Malang',
        district: 'Poncokusumo',
        latitude: lat,
        longitude: lng,
        imageUrl: '',
        gallery: const <String>[],
        description: '',
        facilities: const <String>[],
        phone: '',
      );
    }

    test('builds destination-only HTTPS search & directions URIs', () {
      final MapLauncherService launcher = MapLauncherService(
        urlLauncher: (_, {mode = LaunchMode.externalApplication}) async => true,
      );
      final DestinationModel dest = sampleDest();

      final Uri? searchUri = launcher.buildSearchUri(dest);
      expect(searchUri, isNotNull);
      expect(searchUri!.scheme, 'https');
      expect(searchUri.host, 'www.google.com');
      expect(searchUri.path, '/maps/search/');
      expect(searchUri.queryParameters['api'], '1');
      expect(searchUri.queryParameters['query'], '-7.9424936,112.9530122');
      expect(searchUri.queryParameters.containsKey('origin'), isFalse);

      final Uri? dirUri = launcher.buildDirectionsUri(dest);
      expect(dirUri, isNotNull);
      expect(dirUri!.path, '/maps/dir/');
      expect(dirUri.queryParameters['api'], '1');
      expect(dirUri.queryParameters['destination'], '-7.9424936,112.9530122');
      expect(dirUri.queryParameters.containsKey('origin'), isFalse);
    });

    test(
      'rejects invalid coordinates and handles false/exception launch safely',
      () async {
        bool called = false;
        final MapLauncherService launcherFalse = MapLauncherService(
          urlLauncher: (uri, {mode = LaunchMode.externalApplication}) async {
            called = true;
            expect(mode, LaunchMode.externalApplication);
            return false;
          },
        );

        final MapLaunchResult invalidRes = await launcherFalse.openSearch(
          sampleDest(lat: double.nan),
        );
        expect(invalidRes.success, isFalse);
        expect(called, isFalse);

        final MapLaunchResult falseRes = await launcherFalse.openDirections(
          sampleDest(),
        );
        expect(called, isTrue);
        expect(falseRes.success, isFalse);

        final MapLauncherService launcherThrow = MapLauncherService(
          urlLauncher: (_, {mode = LaunchMode.externalApplication}) async {
            throw Exception('No activity found');
          },
        );
        final MapLaunchResult exRes = await launcherThrow.openSearch(
          sampleDest(),
        );
        expect(exRes.success, isFalse);
      },
    );

    test(
      'clipboard helper returns true on success and false on error',
      () async {
        String? copiedText;
        final MapLauncherService okLauncher = MapLauncherService(
          clipboardWriter: (text) async {
            copiedText = text;
          },
        );
        expect(await okLauncher.copyCoordinates(sampleDest()), isTrue);
        expect(copiedText, '-7.9424936, 112.9530122');

        final MapLauncherService failLauncher = MapLauncherService(
          clipboardWriter: (_) async =>
              throw Exception('Clipboard unavailable'),
        );
        expect(await failLauncher.copyCoordinates(sampleDest()), isFalse);
      },
    );
  });
}
