import 'dart:math' as math;

import '../models/destination_model.dart';
import '../models/location_reference_model.dart';

/// Layanan murni perhitungan jarak Haversine (radius Bumi 6.371 km)
/// dan pengurutan destinasi terdekat dari acuan aktif.
abstract final class DistanceService {
  static const double earthRadiusMeters = 6371000.0;

  static bool _isValidCoord(double lat, double lng) {
    return lat.isFinite &&
        lng.isFinite &&
        lat >= -90.0 &&
        lat <= 90.0 &&
        lng >= -180.0 &&
        lng <= 180.0;
  }

  /// Menghitung jarak garis lurus dalam meter antara dua titik koordinat.
  /// Mengembalikan `null` jika salah satu koordinat tidak valid (tidak diubah jadi 0).
  static double? haversineMeters({
    required double fromLat,
    required double fromLng,
    required double toLat,
    required double toLng,
  }) {
    if (!_isValidCoord(fromLat, fromLng) || !_isValidCoord(toLat, toLng)) {
      return null;
    }

    final double lat1Rad = _degToRad(fromLat);
    final double lat2Rad = _degToRad(toLat);
    final double dLat = _degToRad(toLat - fromLat);
    final double dLng = _degToRad(toLng - fromLng);

    final double sinHalfLat = math.sin(dLat / 2.0);
    final double sinHalfLng = math.sin(dLng / 2.0);

    final double a =
        (sinHalfLat * sinHalfLat) +
        (math.cos(lat1Rad) * math.cos(lat2Rad) * sinHalfLng * sinHalfLng);
    final double clampedA = a.clamp(0.0, 1.0);
    final double c =
        2.0 * math.atan2(math.sqrt(clampedA), math.sqrt(1.0 - clampedA));
    return earthRadiusMeters * c;
  }

  static double? distanceMeters(
    LocationReferenceModel reference,
    DestinationModel destination,
  ) {
    if (!reference.isValid || !destination.hasValidCoordinates) {
      return null;
    }
    return haversineMeters(
      fromLat: reference.latitude,
      fromLng: reference.longitude,
      toLat: destination.latitude,
      toLng: destination.longitude,
    );
  }

  /// Memformat jarak ke format lokal Indonesia (`357 m` atau `2,4 km`).
  static String formatDistance(double? meters) {
    if (meters == null || !meters.isFinite || meters < 0) {
      return 'Jarak tidak tersedia';
    }
    if (meters < 1000.0) {
      return '${meters.round()} m';
    }
    final double km = meters / 1000.0;
    return '${km.toStringAsFixed(1).replaceAll('.', ',')} km';
  }

  /// Komparator deterministik berdasarkan angka jarak mentah (meter) ascending,
  /// koordinat invalid (`null`) di bagian akhir, tie-break berdasarkan ID ascending.
  static int compareByDistance(
    DestinationModel a,
    DestinationModel b,
    LocationReferenceModel reference,
  ) {
    final double? distA = distanceMeters(reference, a);
    final double? distB = distanceMeters(reference, b);

    if (distA == null && distB == null) {
      return a.id.compareTo(b.id);
    }
    if (distA == null) return 1;
    if (distB == null) return -1;

    final int cmp = distA.compareTo(distB);
    return cmp != 0 ? cmp : a.id.compareTo(b.id);
  }

  static double _degToRad(double degrees) => degrees * (math.pi / 180.0);
}
