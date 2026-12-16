import 'package:flutter/material.dart';

import '../controllers/app_controller.dart';
import '../models/location_reference_model.dart';
import '../services/location_service.dart';
import '../theme/app_colors.dart';

/// Bottom sheet reusable untuk memilih lokasi perangkat (GPS),
/// titik acuan manual (Klojen / Batu), atau menghapus lokasi tersimpan.
class LocationPickerSheet extends StatefulWidget {
  const LocationPickerSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (_) => const LocationPickerSheet(),
    );
  }

  @override
  State<LocationPickerSheet> createState() => _LocationPickerSheetState();
}

class _LocationPickerSheetState extends State<LocationPickerSheet> {
  LocationFetchResult? _feedback;
  String? _manualError;

  Future<void> _handleUseDeviceLocation(AppController controller) async {
    if (controller.isLocationBusy) return;
    setState(() {
      _manualError = null;
    });
    final LocationFetchResult result = await controller.requestDeviceLocation();
    if (!mounted) return;
    setState(() {
      _feedback = result;
    });
    if (result.isSuccess) {
      if (Navigator.canPop(context)) {
        Navigator.pop(context);
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Lokasi perangkat diperbarui (${result.reference!.formattedCoordinates}).',
          ),
          backgroundColor: AppColors.primaryTeal,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _handleSelectManual(
    AppController controller,
    LocationReferenceModel manualRef,
  ) async {
    final ActionResult res = await controller.selectManualLocation(manualRef);
    if (!mounted) return;
    if (res.success) {
      if (Navigator.canPop(context)) {
        Navigator.pop(context);
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Acuan diubah ke ${manualRef.label}.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } else {
      setState(() {
        _manualError = res.message ?? 'Perubahan belum tersimpan. Coba lagi.';
      });
    }
  }

  Future<void> _handleClearLocation(AppController controller) async {
    final ActionResult res = await controller.clearSavedLocation();
    if (!mounted) return;
    if (res.success) {
      if (Navigator.canPop(context)) {
        Navigator.pop(context);
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            res.message ?? 'Lokasi tersimpan dihapus. Kembali ke acuan Klojen.',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } else {
      setState(() {
        _manualError = res.message ?? 'Gagal menghapus lokasi tersimpan.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppController controller = AppControllerScope.of(context);
    final LocationReferenceModel loc = controller.locationReference;
    final bool busy = controller.isLocationBusy;
    final bool hasSavedCustomLocation =
        loc.source != LocationSource.defaultReference ||
        controller.isLocationCorrupt;

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.borderSubtle,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            const SizedBox(height: 14),
            const Text(
              'Pilih lokasi acuan',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Lokasi dipakai untuk menghitung kedekatan destinasi, disimpan secara lokal di perangkat, dan tidak melakukan pelacakan di latar belakang.',
              style: TextStyle(
                fontSize: 12.5,
                color: AppColors.textMuted,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 14),
            _buildCurrentSummaryCard(controller, loc),
            if (busy) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.primaryLight.withValues(alpha: 0.45),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Row(
                  children: [
                    SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.2,
                        color: AppColors.primaryTeal,
                      ),
                    ),
                    SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Mengambil lokasi perangkat…',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primaryDark,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            if (_feedback != null && !_feedback!.isSuccess && !busy) ...[
              const SizedBox(height: 12),
              _buildErrorBanner(controller, _feedback!),
            ],
            if (_manualError != null) ...[
              const SizedBox(height: 12),
              Text(
                _manualError!,
                style: const TextStyle(
                  fontSize: 12.5,
                  color: AppColors.dangerRed,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: busy
                    ? null
                    : () => _handleUseDeviceLocation(controller),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryTeal,
                  foregroundColor: Colors.white,
                  minimumSize: const Size(double.infinity, 48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: const Icon(Icons.my_location_rounded),
                label: const Text(
                  'Gunakan lokasi perangkat',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Pilih titik acuan manual',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            _buildManualTile(
              title: 'Acuan: Klojen, Kota Malang',
              subtitle: '-7.9826, 112.6308',
              selected: !loc.isDevice && loc.district == 'Klojen',
              enabled: !busy,
              onTap: () => _handleSelectManual(
                controller,
                LocationReferenceModel.manualKlojen,
              ),
            ),
            const SizedBox(height: 8),
            _buildManualTile(
              title: 'Acuan: Batu, Kota Batu',
              subtitle: '-7.8712, 112.5273',
              selected: !loc.isDevice && loc.district == 'Batu',
              enabled: !busy,
              onTap: () => _handleSelectManual(
                controller,
                LocationReferenceModel.manualBatu,
              ),
            ),
            if (hasSavedCustomLocation) ...[
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: busy
                      ? null
                      : () => _handleClearLocation(controller),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.dangerRed,
                    side: const BorderSide(color: AppColors.dangerRed),
                    minimumSize: const Size(double.infinity, 48),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: const Icon(Icons.delete_outline),
                  label: const Text('Hapus lokasi tersimpan'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildCurrentSummaryCard(
    AppController controller,
    LocationReferenceModel loc,
  ) {
    final String? updated = loc.formatCapturedAtLocal();
    final String? accuracy = loc.formattedAccuracy;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.backgroundLight,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (controller.isLocationCorrupt)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Text(
                controller.locationError ?? 'Data lokasi tersimpan bermasalah; menggunakan acuan sementara.',
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.dangerRed,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          Text(
            loc.sourceDisplayLabel,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: AppColors.primaryDark,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            'Koordinat: ${loc.formattedCoordinates}${accuracy != null ? ' • Akurasi $accuracy' : ''}',
            style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
          ),
          if (loc.isDevice && updated != null) ...[
            const SizedBox(height: 2),
            Text(
              'Diperbarui: $updated${loc.isStale() ? ' (Perbarui lokasi)' : ''}',
              style: TextStyle(
                fontSize: 11.5,
                color: loc.isStale()
                    ? AppColors.amberDark
                    : AppColors.textMuted,
                fontWeight: loc.isStale() ? FontWeight.w600 : FontWeight.normal,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildErrorBanner(
    AppController controller,
    LocationFetchResult feedback,
  ) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFEF2F2),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.dangerRed.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            feedback.message,
            style: const TextStyle(
              fontSize: 12.5,
              color: AppColors.dangerRed,
              fontWeight: FontWeight.w600,
            ),
          ),
          if (controller.locationReference.isDevice) ...[
            const SizedBox(height: 4),
            const Text(
              'Acuan terakhir yang tersimpan tetap digunakan.',
              style: TextStyle(fontSize: 11.5, color: AppColors.textMuted),
            ),
          ],
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              if (feedback.status == LocationFetchStatus.deniedForever)
                OutlinedButton(
                  onPressed: () => controller.openAppSettings(),
                  child: const Text('Buka pengaturan'),
                ),
              if (feedback.status == LocationFetchStatus.serviceDisabled)
                OutlinedButton(
                  onPressed: () => controller.openLocationSettings(),
                  child: const Text('Buka pengaturan lokasi'),
                ),
              ElevatedButton(
                onPressed: () => _handleUseDeviceLocation(controller),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryTeal,
                  foregroundColor: Colors.white,
                ),
                child: const Text('Coba lagi'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildManualTile({
    required String title,
    required String subtitle,
    required bool selected,
    required bool enabled,
    required VoidCallback onTap,
  }) {
    return Material(
      color: selected
          ? AppColors.primaryLight.withValues(alpha: 0.35)
          : AppColors.surfaceWhite,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          constraints: const BoxConstraints(minHeight: 48),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected ? AppColors.primaryTeal : AppColors.borderSubtle,
            ),
          ),
          child: Row(
            children: [
              Icon(
                selected ? Icons.radio_button_checked : Icons.radio_button_off,
                color: selected ? AppColors.primaryTeal : AppColors.textMuted,
                size: 20,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
