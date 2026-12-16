import 'package:flutter/material.dart';

import '../controllers/app_controller.dart';
import '../theme/app_colors.dart';

/// Komponen gambar destinasi dengan fallback offline konsisten dan dukungan
/// muat ulang ketika `imageRetryEpoch` pada [AppController] bertambah.
class DestinationImage extends StatelessWidget {
  final String imageUrl;
  final double? width;
  final double? height;
  final BoxFit fit;
  final bool showFallbackLabel;

  const DestinationImage({
    super.key,
    required this.imageUrl,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.showFallbackLabel = true,
  });

  @override
  Widget build(BuildContext context) {
    final int retryEpoch =
        AppControllerScope.maybeOf(context)?.imageRetryEpoch ?? 0;

    if (imageUrl.trim().isEmpty) {
      return _buildPlaceholder();
    }

    return Image.network(
      imageUrl,
      key: ValueKey<String>('$imageUrl#$retryEpoch'),
      width: width,
      height: height,
      fit: fit,
      loadingBuilder: (context, child, loadingProgress) {
        if (loadingProgress == null) return child;
        return Container(
          width: width,
          height: height,
          color: AppColors.primaryLight.withValues(alpha: 0.35),
          child: const Center(
            child: SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: AppColors.primaryTeal,
              ),
            ),
          ),
        );
      },
      errorBuilder: (context, error, stackTrace) => _buildPlaceholder(),
    );
  }

  Widget _buildPlaceholder() {
    return Container(
      width: width,
      height: height,
      color: AppColors.primaryLight,
      padding: const EdgeInsets.all(6),
      child: Center(
        child: showFallbackLabel
            ? const Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.image_not_supported_outlined,
                    color: AppColors.primaryDark,
                    size: 22,
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Foto tidak tersedia',
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 10.5,
                      color: AppColors.primaryDark,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              )
            : const Icon(
                Icons.image_not_supported_outlined,
                color: AppColors.primaryDark,
                size: 20,
              ),
      ),
    );
  }
}
