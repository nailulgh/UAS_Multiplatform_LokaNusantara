import 'package:intl/intl.dart';

enum LocationSource { defaultReference, manualReference, device }

class LocationReferenceModel {
  static const int currentSchemaVersion = 2;
  static const Duration staleThreshold = Duration(minutes: 30);

  final int schemaVersion;
  final LocationSource source;
  final String label;
  final String? district;
  final String? city;
  final double latitude;
  final double longitude;
  final String? capturedAt;
  final double? accuracyMeters;
  final bool timestampFromOs;

  /// Menandakan apakah posisi perangkat diperoleh pada sesi berjalan saat ini
  /// (tidak dipersistensikan ke disk; setelah relaunch selalu `false`).
  final bool isFromCurrentSession;

  const LocationReferenceModel({
    this.schemaVersion = currentSchemaVersion,
    required this.source,
    required this.label,
    this.district,
    this.city,
    required this.latitude,
    required this.longitude,
    this.capturedAt,
    this.accuracyMeters,
    this.timestampFromOs = true,
    this.isFromCurrentSession = false,
  });

  static const LocationReferenceModel defaultKlojen = LocationReferenceModel(
    schemaVersion: currentSchemaVersion,
    source: LocationSource.defaultReference,
    label: 'Klojen, Kota Malang',
    district: 'Klojen',
    city: 'Kota Malang',
    latitude: -7.9826,
    longitude: 112.6308,
  );

  static const LocationReferenceModel manualKlojen = LocationReferenceModel(
    schemaVersion: currentSchemaVersion,
    source: LocationSource.manualReference,
    label: 'Klojen, Kota Malang',
    district: 'Klojen',
    city: 'Kota Malang',
    latitude: -7.9826,
    longitude: 112.6308,
  );

  static const LocationReferenceModel manualBatu = LocationReferenceModel(
    schemaVersion: currentSchemaVersion,
    source: LocationSource.manualReference,
    label: 'Batu, Kota Batu',
    district: 'Batu',
    city: 'Kota Batu',
    latitude: -7.8712,
    longitude: 112.5273,
  );

  bool get isDevice => source == LocationSource.device;

  bool get isValid {
    if (!latitude.isFinite || !longitude.isFinite) return false;
    if (latitude < -90.0 || latitude > 90.0) return false;
    if (longitude < -180.0 || longitude > 180.0) return false;
    if (accuracyMeters != null &&
        (!accuracyMeters!.isFinite || accuracyMeters! < 0)) {
      return false;
    }
    return label.trim().isNotEmpty;
  }

  DateTime? get capturedAtDateTime {
    final String? raw = capturedAt;
    if (raw == null || raw.trim().isEmpty) return null;
    return DateTime.tryParse(raw)?.toUtc();
  }

  bool isStale({DateTime? now}) {
    if (!isDevice) return false;
    final DateTime? captured = capturedAtDateTime;
    if (captured == null) return true;
    final DateTime referenceNow = (now ?? DateTime.now()).toUtc();
    return referenceNow.difference(captured) > staleThreshold;
  }

  String get formattedCoordinates =>
      '${latitude.toStringAsFixed(4)}, ${longitude.toStringAsFixed(4)}';

  /// Label sumber ringkas untuk header, Eksplor, Detail, dan Akun.
  String get sourceDisplayLabel {
    switch (source) {
      case LocationSource.defaultReference:
      case LocationSource.manualReference:
        return 'Acuan: $label';
      case LocationSource.device:
        return isFromCurrentSession
            ? 'Lokasi perangkat'
            : 'Lokasi perangkat terakhir';
    }
  }

  String get shortChipLabel {
    switch (source) {
      case LocationSource.defaultReference:
      case LocationSource.manualReference:
        return 'Acuan: ${district ?? label}';
      case LocationSource.device:
        return isFromCurrentSession
            ? 'Lokasi perangkat'
            : 'Lokasi perangkat terakhir';
    }
  }

  String? formatCapturedAtLocal() {
    final DateTime? parsed = capturedAtDateTime;
    if (parsed == null) return null;
    return DateFormat('dd MMM yyyy, HH:mm').format(parsed.toLocal());
  }

  String? get formattedAccuracy {
    final double? acc = accuracyMeters;
    if (acc == null || !acc.isFinite || acc < 0) return null;
    return '±${acc.round()} m';
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'schemaVersion': schemaVersion,
      'source': source.name,
      'label': label,
      'district': district,
      'city': city,
      'latitude': latitude,
      'longitude': longitude,
      'capturedAt': capturedAt,
      'accuracyMeters': accuracyMeters,
      'timestampFromOs': timestampFromOs,
    };
  }

  /// Mem-parsing JSON v2 secara ketat; melempar [FormatException] jika corrupt/tidak valid.
  factory LocationReferenceModel.fromJson(Map<String, dynamic> json) {
    final int? version = (json['schemaVersion'] as num?)?.toInt();
    if (version != currentSchemaVersion) {
      throw const FormatException('Versi skema lokasi tidak dikenali.');
    }

    final String? sourceRaw = json['source'] as String?;
    final LocationSource? parsedSource = LocationSource.values
        .where((e) => e.name == sourceRaw)
        .cast<LocationSource?>()
        .firstOrNull;
    if (parsedSource == null) {
      throw const FormatException('Sumber lokasi tidak valid.');
    }

    final num? latNum = json['latitude'] as num?;
    final num? lngNum = json['longitude'] as num?;
    if (latNum == null || lngNum == null) {
      throw const FormatException('Koordinat lokasi tidak lengkap.');
    }

    final double lat = latNum.toDouble();
    final double lng = lngNum.toDouble();
    final String label = (json['label'] as String? ?? '').trim();
    final String? district = (json['district'] as String?)?.trim();
    final String? city = (json['city'] as String?)?.trim();
    final String? capturedAt = (json['capturedAt'] as String?)?.trim();
    final num? accNum = json['accuracyMeters'] as num?;
    final double? acc = accNum?.toDouble();
    final bool tsFromOs = json['timestampFromOs'] as bool? ?? true;

    if (parsedSource == LocationSource.device &&
        capturedAt != null &&
        capturedAt.isNotEmpty &&
        DateTime.tryParse(capturedAt) == null) {
      throw const FormatException('Format timestamp lokasi tidak valid.');
    }

    final LocationReferenceModel model = LocationReferenceModel(
      schemaVersion: version!,
      source: parsedSource,
      label: label,
      district: (district != null && district.isNotEmpty) ? district : null,
      city: (city != null && city.isNotEmpty) ? city : null,
      latitude: lat,
      longitude: lng,
      capturedAt: (capturedAt != null && capturedAt.isNotEmpty)
          ? capturedAt
          : null,
      accuracyMeters: acc,
      timestampFromOs: tsFromOs,
      isFromCurrentSession: false,
    );

    if (!model.isValid) {
      throw const FormatException(
        'Nilai koordinat/akurasi lokasi tidak valid.',
      );
    }

    return model;
  }

  LocationReferenceModel copyWith({
    int? schemaVersion,
    LocationSource? source,
    String? label,
    String? district,
    String? city,
    double? latitude,
    double? longitude,
    String? capturedAt,
    double? accuracyMeters,
    bool? timestampFromOs,
    bool? isFromCurrentSession,
  }) {
    return LocationReferenceModel(
      schemaVersion: schemaVersion ?? this.schemaVersion,
      source: source ?? this.source,
      label: label ?? this.label,
      district: district ?? this.district,
      city: city ?? this.city,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      capturedAt: capturedAt ?? this.capturedAt,
      accuracyMeters: accuracyMeters ?? this.accuracyMeters,
      timestampFromOs: timestampFromOs ?? this.timestampFromOs,
      isFromCurrentSession: isFromCurrentSession ?? this.isFromCurrentSession,
    );
  }
}
