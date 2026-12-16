import 'dart:convert';

import 'package:flutter/services.dart';

import '../models/destination_model.dart';

class CatalogLoadException implements Exception {
  final String message;
  final Object? cause;

  const CatalogLoadException(this.message, [this.cause]);

  @override
  String toString() => 'CatalogLoadException: $message';
}

class CatalogService {
  static const String canonicalAssetPath = 'assets/data/destinations.json';

  static const List<String> canonicalCategories = <String>[
    'Semua',
    'Wisata Alam',
    'Budaya & Edukasi',
    'Wahana Rekreasi',
    'Kuliner Legendaris',
    'Kafe & Santai',
  ];

  final AssetBundle _assetBundle;
  final String assetPath;
  List<DestinationModel>? _cachedCatalog;

  CatalogService({
    AssetBundle? assetBundle,
    this.assetPath = canonicalAssetPath,
  }) : _assetBundle = assetBundle ?? rootBundle;

  /// Memuat katalog destinasi secara asinkron dari sumber tunggal aset JSON
  /// serta memvalidasi keunikan ID, kategori, dan validitas koordinat.
  Future<List<DestinationModel>> loadCatalog({bool forceReload = false}) async {
    if (!forceReload && _cachedCatalog != null) {
      return List<DestinationModel>.from(_cachedCatalog!);
    }

    try {
      final String rawJson = await _assetBundle.loadString(assetPath);
      if (rawJson.trim().isEmpty) {
        throw const CatalogLoadException('Berkas katalog destinasi kosong.');
      }

      final dynamic decoded = json.decode(rawJson);
      if (decoded is! List<dynamic> || decoded.isEmpty) {
        throw const CatalogLoadException(
          'Format katalog destinasi tidak valid atau kosong.',
        );
      }

      final Set<String> seenIds = <String>{};
      final List<DestinationModel> parsed = <DestinationModel>[];

      for (int i = 0; i < decoded.length; i++) {
        final dynamic rawItem = decoded[i];
        if (rawItem is! Map<String, dynamic>) {
          throw CatalogLoadException(
            'Entri katalog indeks $i bukan objek JSON yang valid.',
          );
        }

        final DestinationModel item = DestinationModel.fromJson(rawItem);
        if (item.id.isEmpty) {
          throw CatalogLoadException(
            'Entri katalog indeks $i tidak memiliki ID.',
          );
        }
        if (!seenIds.add(item.id)) {
          throw CatalogLoadException(
            'Ditemukan ID katalog duplikat: ${item.id}.',
          );
        }
        if (item.name.isEmpty) {
          throw CatalogLoadException(
            'Entri katalog ${item.id} tidak memiliki nama.',
          );
        }
        if (!canonicalCategories.contains(item.category) ||
            item.category == 'Semua') {
          throw CatalogLoadException(
            'Kategori tidak dikenali pada ${item.id}: ${item.category}.',
          );
        }
        if (!item.hasValidCoordinates) {
          throw CatalogLoadException(
            'Koordinat destinasi ${item.id} tidak valid atau di luar rentang.',
          );
        }

        parsed.add(item);
      }

      _cachedCatalog = List<DestinationModel>.unmodifiable(parsed);
      return List<DestinationModel>.from(_cachedCatalog!);
    } on CatalogLoadException {
      rethrow;
    } catch (e) {
      throw CatalogLoadException('Gagal memuat katalog destinasi.', e);
    }
  }

  void clearCache() {
    _cachedCatalog = null;
  }
}
