import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/destination_model.dart';

class MapLaunchResult {
  final bool success;
  final String message;
  final Uri? uri;

  const MapLaunchResult({
    required this.success,
    required this.message,
    this.uri,
  });
}

typedef ExternalUrlLauncher = Future<bool> Function(Uri uri, {LaunchMode mode});
typedef ClipboardWriter = Future<void> Function(String text);

/// Layanan peluncuran Google Maps eksternal (HTTPS Maps URLs universal tanpa API key)
/// serta penyalinan koordinat ke clipboard.
class MapLauncherService {
  final ExternalUrlLauncher _urlLauncher;
  final ClipboardWriter _clipboardWriter;

  MapLauncherService({
    ExternalUrlLauncher? urlLauncher,
    ClipboardWriter? clipboardWriter,
  }) : _urlLauncher = urlLauncher ?? _defaultLaunchUrl,
       _clipboardWriter = clipboardWriter ?? _defaultCopyToClipboard;

  static Future<bool> _defaultLaunchUrl(
    Uri uri, {
    LaunchMode mode = LaunchMode.externalApplication,
  }) {
    return launchUrl(uri, mode: mode);
  }

  static Future<void> _defaultCopyToClipboard(String text) {
    return Clipboard.setData(ClipboardData(text: text));
  }

  /// Membangun URI pencarian Google Maps hanya dengan koordinat destinasi.
  Uri? buildSearchUri(DestinationModel destination) {
    if (!destination.hasValidCoordinates) return null;
    return Uri.https('www.google.com', '/maps/search/', <String, String>{
      'api': '1',
      'query': '${destination.latitude},${destination.longitude}',
    });
  }

  /// Membangun URI petunjuk arah Google Maps hanya dengan tujuan destinasi
  /// (tidak mengirim lokasi pengguna sebagai origin).
  Uri? buildDirectionsUri(DestinationModel destination) {
    if (!destination.hasValidCoordinates) return null;
    return Uri.https('www.google.com', '/maps/dir/', <String, String>{
      'api': '1',
      'destination': '${destination.latitude},${destination.longitude}',
    });
  }

  Future<MapLaunchResult> openSearch(DestinationModel destination) {
    final Uri? uri = buildSearchUri(destination);
    if (uri == null) {
      return Future<MapLaunchResult>.value(
        const MapLaunchResult(
          success: false,
          message: 'Koordinat destinasi tidak valid untuk membuka peta.',
        ),
      );
    }
    return open(
      uri,
      successMessage:
          'Meneruskan ke Google Maps atau peramban untuk menampilkan lokasi...',
    );
  }

  Future<MapLaunchResult> openDirections(DestinationModel destination) {
    final Uri? uri = buildDirectionsUri(destination);
    if (uri == null) {
      return Future<MapLaunchResult>.value(
        const MapLaunchResult(
          success: false,
          message: 'Koordinat destinasi tidak valid untuk petunjuk arah.',
        ),
      );
    }
    return open(
      uri,
      successMessage:
          'Meneruskan ke Google Maps atau peramban untuk petunjuk arah...',
    );
  }

  Future<MapLaunchResult> open(
    Uri uri, {
    String successMessage = 'Membuka tautan peta eksternal...',
  }) async {
    try {
      final bool launched = await _urlLauncher(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched) {
        return MapLaunchResult(
          success: false,
          uri: uri,
          message: 'Tidak dapat membuka peta. Salin koordinat atau coba lagi.',
        );
      }
      return MapLaunchResult(success: true, uri: uri, message: successMessage);
    } catch (_) {
      return MapLaunchResult(
        success: false,
        uri: uri,
        message: 'Tidak dapat membuka peta. Salin koordinat atau coba lagi.',
      );
    }
  }

  Future<bool> copyCoordinates(DestinationModel destination) async {
    if (!destination.hasValidCoordinates) return false;
    try {
      await _clipboardWriter(
        '${destination.latitude}, ${destination.longitude}',
      );
      return true;
    } catch (_) {
      return false;
    }
  }
}
