import 'package:flutter/material.dart';

import '../controllers/app_controller.dart';
import '../models/location_reference_model.dart';
import '../theme/app_colors.dart';
import 'location_picker_sheet.dart';

/// Banner ringkas sumber acuan jarak, usia lokasi perangkat, dan tombol ubah lokasi.
class LocationReferenceHeader extends StatelessWidget {
  final EdgeInsetsGeometry padding;

  const LocationReferenceHeader({
    super.key,
    this.padding = const EdgeInsets.symmetric(horizontal: 16),
  });

  @override
  Widget build(BuildContext context) {
    final AppController controller = AppControllerScope.of(context);
    final LocationReferenceModel loc = controller.locationReference;
    final bool stale = loc.isStale();
    final String? updatedLocal = loc.formatCapturedAtLocal();
    final String? accuracy = loc.formattedAccuracy;

    final String subtitle = loc.isDevice
        ? <String>[
            if (updatedLocal != null) 'Diperbarui $updatedLocal',
            if (accuracy != null) 'Akurasi $accuracy',
            if (stale) 'Perbarui lokasi',
          ].join(' • ')
        : 'Koordinat acuan ${loc.formattedCoordinates}';

    return Padding(
      padding: padding,
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
        decoration: BoxDecoration(
          color: AppColors.primaryLight.withValues(alpha: 0.35),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: AppColors.primaryTeal.withValues(alpha: 0.25),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Icon(
                    loc.isDevice
                        ? Icons.my_location_rounded
                        : Icons.pin_drop_rounded,
                    size: 18,
                    color: AppColors.primaryDark,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Jarak garis lurus dari ${loc.sourceDisplayLabel}',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primaryDark,
                        ),
                      ),
                      if (subtitle.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          subtitle,
                          style: TextStyle(
                            fontSize: 11,
                            color: stale
                                ? AppColors.amberDark
                                : AppColors.textMuted,
                            fontWeight: stale
                                ? FontWeight.w600
                                : FontWeight.normal,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () => LocationPickerSheet.show(context),
                style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  minimumSize: const Size(48, 36),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                ),
                child: Text(
                  stale ? 'Perbarui' : 'Ubah lokasi',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primaryTeal,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
