import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:uts_aplikasi_rekomendasi_destinasi_wisata_kuliner_lokal/models/destination_model.dart';
import 'package:uts_aplikasi_rekomendasi_destinasi_wisata_kuliner_lokal/services/catalog_service.dart';

class _InMemoryAssetBundle extends CachingAssetBundle {
  final Map<String, String> files;

  _InMemoryAssetBundle(this.files);

  @override
  Future<ByteData> load(String key) async {
    final String? content = files[key];
    if (content == null) {
      throw Exception('Missing asset $key');
    }
    final Uint8List bytes = Uint8List.fromList(utf8.encode(content));
    return ByteData.sublistView(bytes);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('U01 - CatalogService & Data Integrity', () {
    test(
      'loads canonical 16 destinations with unique IDs and valid coords',
      () async {
        final CatalogService service = CatalogService();
        final List<DestinationModel> items = await service.loadCatalog();

        expect(items.length, 16);

        final Set<String> ids = items.map((e) => e.id).toSet();
        expect(ids.length, 16);
        for (int i = 1; i <= 16; i++) {
          final String expectedId = 'dest_${i.toString().padLeft(2, '0')}';
          expect(
            ids.contains(expectedId),
            isTrue,
            reason: 'Missing $expectedId',
          );
        }

        // Cek distribusi kategori baseline
        expect(items.where((e) => e.category == 'Wisata Alam').length, 3);
        expect(items.where((e) => e.category == 'Budaya & Edukasi').length, 3);
        expect(items.where((e) => e.category == 'Wahana Rekreasi').length, 3);
        expect(
          items.where((e) => e.category == 'Kuliner Legendaris').length,
          5,
        );
        expect(items.where((e) => e.category == 'Kafe & Santai').length, 2);

        // Default favorites = 9
        expect(items.where((e) => e.isFavorite).length, 9);

        for (final DestinationModel d in items) {
          expect(
            d.hasValidCoordinates,
            isTrue,
            reason: 'Invalid coords on ${d.id}',
          );
          expect(d.latitude, isNot(0.0));
          expect(d.longitude, isNot(0.0));
        }
      },
    );

    test(
      'rejects invalid coordinates instead of silently converting to (0,0)',
      () async {
        final String badJson = json.encode([
          {
            'id': 'dest_bad',
            'name': 'Bad Coords',
            'category': 'Wisata Alam',
            'category_id': 'nature',
            'ticket_price': 10000,
            'formatted_price': 'Rp 10.000',
            'rating': 4.5,
            'review_count': 10,
            'open_hours': '08.00',
            'address': 'Malang',
            'city': 'Kota Malang',
            'district': 'Klojen',
            // latitude & longitude missing -> NaN -> invalid
            'image_url': 'https://example.com/a.jpg',
            'description': 'Desc',
            'phone': '0341',
          },
        ]);

        final CatalogService service = CatalogService(
          assetBundle: _InMemoryAssetBundle({
            CatalogService.canonicalAssetPath: badJson,
          }),
        );

        await expectLater(
          service.loadCatalog(),
          throwsA(isA<CatalogLoadException>()),
        );
      },
    );

    test('rejects duplicate destination IDs', () async {
      final Map<String, dynamic> sample = {
        'id': 'dest_01',
        'name': 'Spot A',
        'category': 'Wisata Alam',
        'category_id': 'nature',
        'ticket_price': 10000,
        'formatted_price': 'Rp 10.000',
        'rating': 4.5,
        'review_count': 10,
        'open_hours': '08.00',
        'address': 'Malang',
        'city': 'Kota Malang',
        'district': 'Klojen',
        'latitude': -7.98,
        'longitude': 112.63,
        'image_url': 'https://example.com/a.jpg',
        'description': 'Desc',
        'phone': '0341',
      };
      final CatalogService service = CatalogService(
        assetBundle: _InMemoryAssetBundle({
          CatalogService.canonicalAssetPath: json.encode([sample, sample]),
        }),
      );

      await expectLater(
        service.loadCatalog(),
        throwsA(isA<CatalogLoadException>()),
      );
    });
  });

  group('U02 - Search, Filter & Deterministic Sort', () {
    test('case-insensitive search finds non-popular destination', () async {
      final CatalogService service = CatalogService();
      final List<DestinationModel> items = await service.loadCatalog();

      const String queryRaw = '  candi singosari ';
      final String query = queryRaw.trim().toLowerCase();

      final List<DestinationModel> matched = items.where((item) {
        return item.name.toLowerCase().contains(query) ||
            item.category.toLowerCase().contains(query) ||
            item.district.toLowerCase().contains(query) ||
            item.city.toLowerCase().contains(query);
      }).toList();

      expect(matched.length, 1);
      expect(matched.first.id, 'dest_15');
      expect(matched.first.rating, 4.6); // < 4.7, non-populer di Beranda UTS
    });

    test(
      'Rating >= 4.6 filter includes 4.6 items and sorts deterministically',
      () async {
        final CatalogService service = CatalogService();
        final List<DestinationModel> items = await service.loadCatalog();

        final List<DestinationModel> highRated =
            items.where((e) => e.rating >= 4.6).toList()..sort((a, b) {
              final int ratingCmp = b.rating.compareTo(a.rating);
              if (ratingCmp != 0) return ratingCmp;
              return a.id.compareTo(b.id);
            });

        expect(highRated.length, 16);
        expect(highRated.first.id, 'dest_01');
        expect(highRated.any((e) => e.id == 'dest_15'), isTrue);
      },
    );
  });
}
