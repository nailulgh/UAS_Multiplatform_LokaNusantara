import 'dart:async';

import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';

import '../models/location_reference_model.dart';

enum LocationFetchStatus {
  success,
  serviceDisabled,
  denied,
  deniedForever,
  timeout,
  unavailableOrError,
  saveFailed,
}

class LocationFixData {
  final double latitude;
  final double longitude;
  final double? accuracyMeters;
  final DateTime? timestamp;

  const LocationFixData({
    required this.latitude,
    required this.longitude,
    this.accuracyMeters,
    this.timestamp,
  });
}

class LocationFetchResult {
  final LocationFetchStatus status;
  final LocationReferenceModel? reference;
  final String message;

  const LocationFetchResult({
    required this.status,
    this.reference,
    required this.message,
  });

  bool get isSuccess =>
      status == LocationFetchStatus.success && reference != null;
}

abstract class LocationPlatformAdapter {
  Future<bool> isLocationServiceEnabled();
  Future<LocationPermission> checkPermission();
  Future<LocationPermission> requestPermission();
  Future<LocationFixData> getCurrentPosition({required Duration timeLimit});
  Future<bool> openAppSettings();
  Future<bool> openLocationSettings();
}

class GeolocatorPlatformAdapter implements LocationPlatformAdapter {
  const GeolocatorPlatformAdapter();

  @override
  Future<bool> isLocationServiceEnabled() {
    return Geolocator.isLocationServiceEnabled();
  }

  @override
  Future<LocationPermission> checkPermission() {
    return Geolocator.checkPermission();
  }

  @override
  Future<LocationPermission> requestPermission() {
    return Geolocator.requestPermission();
  }

  @override
  Future<LocationFixData> getCurrentPosition({
    required Duration timeLimit,
  }) async {
    final Position position = await Geolocator.getCurrentPosition(
      locationSettings: LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: timeLimit,
      ),
    );
    return LocationFixData(
      latitude: position.latitude,
      longitude: position.longitude,
      accuracyMeters: position.accuracy,
      timestamp: position.timestamp,
    );
  }

  @override
  Future<bool> openAppSettings() {
    return Geolocator.openAppSettings();
  }

  @override
  Future<bool> openLocationSettings() {
    return Geolocator.openLocationSettings();
  }
}

/// Layanan lokasi foreground LokaNusantara 2.0 menggunakan geolocator.
/// Tidak pernah mengisi koordinat simulasi pada jalur produksi.
class LocationService {
  static const Duration defaultPositionTimeout = Duration(seconds: 15);

  final LocationPlatformAdapter _adapter;
  final Duration positionTimeout;
  final DateTime Function() _now;

  LocationService({
    LocationPlatformAdapter? adapter,
    this.positionTimeout = defaultPositionTimeout,
    DateTime Function()? now,
  }) : _adapter = adapter ?? const GeolocatorPlatformAdapter(),
       _now = now ?? DateTime.now;

  /// Mengambil posisi perangkat satu kali secara foreground:
  /// 1. Cek layanan lokasi OS.
  /// 2. Cek izin; bila denied, minta izin sekali melalui dialog OS.
  /// 3. Ambil posisi dengan timeout 15 detik pada pengambilan posisi saja.
  /// 4. Validasi nilai finite dan rentang geografis.
  Future<LocationFetchResult> requestCurrentLocation() async {
    try {
      final bool serviceEnabled = await _adapter.isLocationServiceEnabled();
      if (!serviceEnabled) {
        return const LocationFetchResult(
          status: LocationFetchStatus.serviceDisabled,
          message: 'Layanan lokasi perangkat belum aktif.',
        );
      }

      LocationPermission permission = await _adapter.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await _adapter.requestPermission();
      }

      if (permission == LocationPermission.denied) {
        return const LocationFetchResult(
          status: LocationFetchStatus.denied,
          message: 'Izin lokasi ditolak. Anda tetap dapat menjelajah dengan titik acuan.',
        );
      }

      if (permission == LocationPermission.deniedForever) {
        return const LocationFetchResult(
          status: LocationFetchStatus.deniedForever,
          message: 'Aktifkan izin lokasi melalui pengaturan aplikasi.',
        );
      }

      if (permission == LocationPermission.unableToDetermine) {
        return const LocationFetchResult(
          status: LocationFetchStatus.unavailableOrError,
          message:
              'Status izin lokasi tidak dapat ditentukan pada perangkat ini.',
        );
      }

      // Granted (whileInUse atau always yang sudah diberikan sebelumnya)
      final LocationFixData fix = await _adapter.getCurrentPosition(
        timeLimit: positionTimeout,
      );

      if (!fix.latitude.isFinite ||
          !fix.longitude.isFinite ||
          fix.latitude < -90.0 ||
          fix.latitude > 90.0 ||
          fix.longitude < -180.0 ||
          fix.longitude > 180.0) {
        return const LocationFetchResult(
          status: LocationFetchStatus.unavailableOrError,
          message: 'Koordinat lokasi dari perangkat tidak valid.',
        );
      }

      final double? acc =
          (fix.accuracyMeters != null &&
              fix.accuracyMeters!.isFinite &&
              fix.accuracyMeters! >= 0)
          ? fix.accuracyMeters
          : null;

      final bool hasOsTimestamp = fix.timestamp != null;
      final DateTime effectiveTimestamp = (fix.timestamp ?? _now()).toUtc();

      final LocationReferenceModel reference = LocationReferenceModel(
        schemaVersion: LocationReferenceModel.currentSchemaVersion,
        source: LocationSource.device,
        label: 'Lokasi perangkat',
        district: null,
        city: null,
        latitude: fix.latitude,
        longitude: fix.longitude,
        capturedAt: effectiveTimestamp.toIso8601String(),
        accuracyMeters: acc,
        timestampFromOs: hasOsTimestamp,
        isFromCurrentSession: true,
      );

      return LocationFetchResult(
        status: LocationFetchStatus.success,
        reference: reference,
        message: 'Lokasi perangkat berhasil diperbarui.',
      );
    } on TimeoutException {
      return const LocationFetchResult(
        status: LocationFetchStatus.timeout,
        message: 'Lokasi belum diperoleh. Coba lagi di area dengan sinyal lokasi lebih baik.',
      );
    } on LocationServiceDisabledException {
      return const LocationFetchResult(
        status: LocationFetchStatus.serviceDisabled,
        message: 'Layanan lokasi perangkat belum aktif.',
      );
    } on PermissionDeniedException {
      return const LocationFetchResult(
        status: LocationFetchStatus.denied,
        message: 'Izin lokasi ditolak. Anda tetap dapat menjelajah dengan titik acuan.',
      );
    } on MissingPluginException {
      return const LocationFetchResult(
        status: LocationFetchStatus.unavailableOrError,
        message: 'Layanan lokasi tidak tersedia di lingkungan ini.',
      );
    } catch (_) {
      return const LocationFetchResult(
        status: LocationFetchStatus.unavailableOrError,
        message: 'Gagal mengambil lokasi perangkat. Silakan coba lagi atau pilih acuan manual.',
      );
    }
  }

  Future<bool> openAppSettings() async {
    try {
      return await _adapter.openAppSettings();
    } catch (_) {
      return false;
    }
  }

  Future<bool> openLocationSettings() async {
    try {
      return await _adapter.openLocationSettings();
    } catch (_) {
      return false;
    }
  }
}
