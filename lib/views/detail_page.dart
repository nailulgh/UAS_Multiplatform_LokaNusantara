import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../controllers/app_controller.dart';
import '../models/destination_model.dart';
import '../models/itinerary_note_model.dart';
import '../services/map_launcher_service.dart';
import '../theme/app_colors.dart';
import '../widgets/location_picker_sheet.dart';

class DetailPage extends StatefulWidget {
  const DetailPage({super.key});

  static const String routeName = '/detail';

  @override
  State<DetailPage> createState() => _DetailPageState();
}

class _DetailPageState extends State<DetailPage> {
  int _selectedGalleryIndex = 0;
  bool _isFavoriteBusy = false;

  DestinationModel? _resolveItem(AppController controller) {
    final Object? args = ModalRoute.of(context)?.settings.arguments;
    if (args is DestinationModel) {
      return controller.destinationById(args.id) ?? args;
    }
    if (args is String) {
      return controller.destinationById(args);
    }
    return null;
  }

  Future<void> _toggleFavorite(
    AppController controller,
    DestinationModel item,
  ) async {
    if (_isFavoriteBusy) return;
    setState(() {
      _isFavoriteBusy = true;
    });
    try {
      final ActionResult result = await controller.toggleFavorite(item.id);
      if (!mounted) return;
      final bool isFavNow = controller.isFavorite(item.id);

      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            result.success
                ? (isFavNow
                      ? '${item.name} disimpan ke favorit.'
                      : '${item.name} dihapus dari favorit.')
                : (result.message ?? 'Perubahan belum tersimpan. Coba lagi.'),
          ),
          backgroundColor: result.success
              ? AppColors.primaryTeal
              : AppColors.dangerRed,
          duration: const Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isFavoriteBusy = false;
        });
      }
    }
  }

  Future<void> _showNoteEditorDialog(
    AppController controller,
    DestinationModel item,
    ItineraryNoteModel? existingNote,
  ) async {
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => _NoteEditorDialog(
        item: item,
        existingNote: existingNote,
        onSave: (note) => controller.saveNote(note),
      ),
    );
  }

  Future<void> _confirmAndDeleteNote(
    AppController controller,
    DestinationModel item,
  ) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Catatan Kunjungan'),
        content: Text('Hapus catatan rencana kunjungan untuk ${item.name}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.dangerRed,
              foregroundColor: Colors.white,
            ),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;
    final ActionResult result = await controller.deleteNote(item.id);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          result.success
              ? 'Catatan berhasil dihapus.'
              : (result.message ?? 'Gagal menghapus catatan.'),
        ),
        backgroundColor: result.success ? null : AppColors.dangerRed,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _copyCoordinates(
    AppController controller,
    DestinationModel item,
  ) async {
    final bool ok = await controller.mapLauncher.copyCoordinates(item);
    if (!mounted) return;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? 'Koordinat berhasil disalin ke clipboard.'
              : 'Gagal menyalin koordinat.',
        ),
        backgroundColor: ok ? AppColors.primaryTeal : AppColors.dangerRed,
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _openMapsAction(
    AppController controller,
    DestinationModel item, {
    required bool directions,
  }) async {
    final MapLaunchResult res = directions
        ? await controller.mapLauncher.openDirections(item)
        : await controller.mapLauncher.openSearch(item);
    if (!mounted) return;

    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    if (res.success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${res.message} (Peta eksternal membutuhkan koneksi internet bila offline.)',
          ),
          duration: const Duration(seconds: 3),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(res.message),
          backgroundColor: AppColors.dangerRed,
          duration: const Duration(seconds: 4),
          behavior: SnackBarBehavior.floating,
          action: SnackBarAction(
            label: 'Salin Koordinat',
            textColor: Colors.white,
            onPressed: () => _copyCoordinates(controller, item),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppController controller = AppControllerScope.of(context);
    final DestinationModel? item = _resolveItem(controller);

    if (item == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Detail Destinasi')),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.info_outline,
                size: 48,
                color: AppColors.textMuted,
              ),
              const SizedBox(height: 12),
              const Text('Data destinasi tidak ditemukan.'),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Kembali'),
              ),
            ],
          ),
        ),
      );
    }

    final List<String> activeGallery = item.gallery.isNotEmpty
        ? item.gallery
        : <String>[item.imageUrl];
    final int safeIndex = _selectedGalleryIndex < activeGallery.length
        ? _selectedGalleryIndex
        : 0;
    final bool isFavorite = controller.isFavorite(item.id);
    final ItineraryNoteModel? note = controller.noteFor(item.id);

    return Scaffold(
      backgroundColor: AppColors.backgroundLight,
      body: Stack(
        children: [
          SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildHeroBanner(activeGallery, safeIndex),
                Transform.translate(
                  offset: const Offset(0, -24),
                  child: Container(
                    decoration: const BoxDecoration(
                      color: AppColors.surfaceWhite,
                      borderRadius: BorderRadius.only(
                        topLeft: Radius.circular(24),
                        topRight: Radius.circular(24),
                      ),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20.0,
                      vertical: 24.0,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildCategoryAndPriceRow(item),
                        const SizedBox(height: 12),
                        Text(
                          item.name,
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary,
                            letterSpacing: -0.3,
                            height: 1.3,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(
                              Icons.location_on,
                              size: 16,
                              color: AppColors.primaryTeal,
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                item.address,
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: AppColors.textMuted,
                                  height: 1.4,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),
                        _buildQuickStatBadges(item),
                        const SizedBox(height: 24),
                        if (activeGallery.length > 1) ...[
                          _buildGalleryThumbnails(activeGallery, safeIndex),
                          const SizedBox(height: 24),
                        ],
                        const Text(
                          'Tentang Destinasi',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          item.description,
                          style: const TextStyle(
                            fontSize: 14,
                            height: 1.65,
                            color: AppColors.textMuted,
                          ),
                        ),
                        const SizedBox(height: 24),
                        if (item.facilities.isNotEmpty) ...[
                          _buildFacilitiesSection(item),
                          const SizedBox(height: 24),
                        ],
                        _buildLocalFileNoteSection(controller, item, note),
                        const SizedBox(height: 24),
                        _buildGpsMapCard(controller, item),
                        const SizedBox(height: 110),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          _buildFloatingTopBar(controller, item, isFavorite),
          _buildBottomActionBar(controller, item),
        ],
      ),
    );
  }

  Widget _buildLocalFileNoteSection(
    AppController controller,
    DestinationModel item,
    ItineraryNoteModel? note,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.amberBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.accentAmber.withValues(alpha: 0.45),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppColors.accentAmber.withValues(alpha: 0.18),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.folder_special_rounded,
                        color: AppColors.amberDark,
                        size: 18,
                      ),
                    ),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Catatan Rencana Kunjungan',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          Text(
                            'Tersimpan lokal di perangkat',
                            style: TextStyle(
                              fontSize: 11,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              if (note != null && !controller.isNotesCorrupt)
                IconButton(
                  onPressed: () => _confirmAndDeleteNote(controller, item),
                  icon: const Icon(
                    Icons.delete_outline,
                    color: AppColors.favoriteRed,
                    size: 20,
                  ),
                  tooltip: 'Hapus Catatan',
                ),
            ],
          ),
          const SizedBox(height: 12),
          if (controller.isNotesCorrupt)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.surfaceWhite,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.dangerRed),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    controller.notesError ??
                        'Catatan tidak dapat dibaca. Data asli dipertahankan.',
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppColors.dangerRed,
                    ),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: () => controller.reloadNotes(),
                    icon: const Icon(Icons.refresh, size: 16),
                    label: const Text('Coba Lagi'),
                  ),
                ],
              ),
            )
          else if (note == null)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.surfaceWhite,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.borderSubtle),
              ),
              child: const Text(
                'Belum ada catatan rencana kunjungan untuk destinasi ini.',
                style: TextStyle(
                  fontSize: 12.5,
                  color: AppColors.textMuted,
                  height: 1.4,
                ),
              ),
            )
          else
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.surfaceWhite,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.borderSubtle),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.event_available_rounded,
                        size: 14,
                        color: AppColors.primaryTeal,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'Jadwal: ${note.formatPlannedDateDisplay()}',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primaryDark,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    note.noteText,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textPrimary,
                      height: 1.45,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Diperbarui: ${note.formatUpdatedAtDisplay()}',
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: controller.isNotesCorrupt
                  ? null
                  : () => _showNoteEditorDialog(controller, item, note),
              icon: Icon(
                note == null ? Icons.note_add_outlined : Icons.edit_outlined,
                size: 16,
                color: Colors.white,
              ),
              label: Text(
                note == null
                    ? 'Tulis Catatan Kunjungan'
                    : 'Edit Catatan Kunjungan',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 12.5,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFD97706),
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                elevation: 0,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeroBanner(List<String> gallery, int safeIndex) {
    return Stack(
      children: [
        Image.network(
          gallery[safeIndex],
          height: 330,
          width: double.infinity,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) => Container(
            height: 330,
            color: AppColors.primaryLight,
            child: const Center(
              child: Text(
                'Foto tidak tersedia',
                style: TextStyle(color: AppColors.primaryDark),
              ),
            ),
          ),
        ),
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          height: 100,
          child: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.black.withValues(alpha: 0.45),
                  Colors.transparent,
                ],
              ),
            ),
          ),
        ),
        Positioned(
          bottom: 36,
          right: 16,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.65),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.camera_alt, color: Colors.white, size: 13),
                const SizedBox(width: 5),
                Text(
                  '${safeIndex + 1}/${gallery.length} Foto',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildFloatingTopBar(
    AppController controller,
    DestinationModel item,
    bool isFavorite,
  ) {
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildCircleButton(
                tooltip: 'Kembali',
                icon: Icons.arrow_back_ios_new,
                iconSize: 18,
                onTap: () => Navigator.pop(context),
              ),
              _buildCircleButton(
                tooltip: isFavorite
                    ? 'Hapus dari favorit'
                    : 'Simpan ke favorit',
                icon: isFavorite ? Icons.favorite : Icons.favorite_border,
                iconColor: isFavorite
                    ? AppColors.favoriteRed
                    : AppColors.textPrimary,
                iconSize: 20,
                onTap: _isFavoriteBusy
                    ? null
                    : () => _toggleFavorite(controller, item),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCircleButton({
    required String tooltip,
    required IconData icon,
    required VoidCallback? onTap,
    Color iconColor = AppColors.textPrimary,
    double iconSize = 18,
  }) {
    return Material(
      color: AppColors.surfaceWhite.withValues(alpha: 0.92),
      shape: const CircleBorder(),
      elevation: 2,
      child: IconButton(
        tooltip: tooltip,
        onPressed: onTap,
        icon: Icon(icon, color: iconColor, size: iconSize),
      ),
    );
  }

  Widget _buildCategoryAndPriceRow(DestinationModel item) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.primaryLight,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              item.category.toUpperCase(),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                color: AppColors.primaryDark,
                letterSpacing: 0.5,
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          item.formattedPrice,
          style: const TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.bold,
            color: AppColors.primaryTeal,
          ),
        ),
      ],
    );
  }

  Widget _buildQuickStatBadges(DestinationModel item) {
    return Row(
      children: [
        Expanded(
          child: _buildBadgeCard(
            icon: Icons.star_rounded,
            iconColor: AppColors.accentAmber,
            title: '${item.rating} / 5.0',
            subtitle: '${item.reviewCount} ulasan',
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _buildBadgeCard(
            icon: Icons.access_time_filled_rounded,
            iconColor: AppColors.primaryTeal,
            title: 'Jam Buka',
            subtitle: item.openHours,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _buildBadgeCard(
            icon: Icons.explore,
            iconColor: AppColors.tertiaryTerracotta,
            title: item.district,
            subtitle: item.city,
          ),
        ),
      ],
    );
  }

  Widget _buildBadgeCard({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      decoration: BoxDecoration(
        color: AppColors.backgroundLight,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Column(
        children: [
          Icon(icon, color: iconColor, size: 22),
          const SizedBox(height: 6),
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 10, color: AppColors.textMuted),
          ),
        ],
      ),
    );
  }

  Widget _buildGalleryThumbnails(List<String> gallery, int safeIndex) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Galeri Foto',
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.bold,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 64,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: gallery.length,
            itemBuilder: (context, index) {
              final bool isSelected = safeIndex == index;
              return Padding(
                padding: const EdgeInsets.only(right: 10.0),
                child: InkWell(
                  onTap: () {
                    setState(() {
                      _selectedGalleryIndex = index;
                    });
                  },
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: isSelected
                            ? AppColors.primaryTeal
                            : AppColors.borderSubtle,
                        width: isSelected ? 2.5 : 1,
                      ),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.network(
                        gallery[index],
                        width: 80,
                        height: 64,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) => Container(
                          width: 80,
                          height: 64,
                          color: AppColors.primaryLight,
                          child: const Icon(
                            Icons.broken_image_outlined,
                            size: 24,
                            color: AppColors.primaryTeal,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildFacilitiesSection(DestinationModel item) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Fasilitas & Layanan',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: item.facilities.map((fac) {
            return Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.backgroundLight,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.borderSubtle),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.check_circle_outline,
                    size: 14,
                    color: AppColors.primaryTeal,
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      fac,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildGpsMapCard(AppController controller, DestinationModel item) {
    final String distanceText = controller.formattedDistanceTo(item);
    final String sourceLabel = controller.locationReference.sourceDisplayLabel;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.primaryLight.withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.primaryTeal.withValues(alpha: 0.25),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.primaryTeal.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.near_me,
                  color: AppColors.primaryDark,
                  size: 18,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Jarak $distanceText',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primaryDark,
                      ),
                    ),
                    Text(
                      'Jarak garis lurus dari $sourceLabel',
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              TextButton(
                onPressed: () => LocationPickerSheet.show(context),
                child: const Text(
                  'Ubah acuan',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primaryTeal,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.surfaceWhite,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.borderSubtle),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Koordinat destinasi:',
                        style: TextStyle(
                          fontSize: 10,
                          color: AppColors.textMuted,
                        ),
                      ),
                      Text(
                        '${item.latitude.toStringAsFixed(6)}, ${item.longitude.toStringAsFixed(6)}',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          fontFamily: 'monospace',
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Salin koordinat',
                  icon: const Icon(
                    Icons.copy,
                    size: 18,
                    color: AppColors.primaryTeal,
                  ),
                  onPressed: () => _copyCoordinates(controller, item),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () =>
                  _openMapsAction(controller, item, directions: false),
              icon: const Icon(
                Icons.map_outlined,
                size: 16,
                color: AppColors.primaryDark,
              ),
              label: const Text(
                'Buka di Google Maps',
                style: TextStyle(
                  color: AppColors.primaryDark,
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
              ),
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: AppColors.primaryTeal),
                minimumSize: const Size(double.infinity, 48),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomActionBar(
    AppController controller,
    DestinationModel item,
  ) {
    return Positioned(
      bottom: 0,
      left: 0,
      right: 0,
      child: SafeArea(
        top: false,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          decoration: const BoxDecoration(
            color: AppColors.surfaceWhite,
            border: Border(
              top: BorderSide(color: AppColors.borderSubtle, width: 1),
            ),
          ),
          child: Row(
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Biaya / Tiket',
                    style: TextStyle(fontSize: 11, color: AppColors.textMuted),
                  ),
                  Text(
                    item.formattedPrice,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primaryDark,
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 20),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () =>
                      _openMapsAction(controller, item, directions: true),
                  icon: const Icon(
                    Icons.navigation_rounded,
                    color: Colors.white,
                  ),
                  label: const Text(
                    'Petunjuk Arah',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryTeal,
                    minimumSize: const Size(0, 48),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    elevation: 0,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NoteEditorDialog extends StatefulWidget {
  final DestinationModel item;
  final ItineraryNoteModel? existingNote;
  final Future<ActionResult> Function(ItineraryNoteModel note) onSave;

  const _NoteEditorDialog({
    required this.item,
    required this.existingNote,
    required this.onSave,
  });

  @override
  State<_NoteEditorDialog> createState() => _NoteEditorDialogState();
}

class _NoteEditorDialogState extends State<_NoteEditorDialog> {
  late final TextEditingController _dateCtrl;
  late final TextEditingController _noteCtrl;
  bool _isSaving = false;
  String? _errorText;
  late final bool _hadOversizedLegacy;

  @override
  void initState() {
    super.initState();
    final String initialDate = widget.existingNote?.plannedDate ?? '';
    _dateCtrl = TextEditingController(
      text: initialDate == ItineraryNoteModel.unspecifiedDateLabel
          ? ''
          : initialDate,
    );
    final String existingText = widget.existingNote?.noteText ?? '';
    _hadOversizedLegacy =
        existingText.length > ItineraryNoteModel.maxNoteLength;
    _noteCtrl = TextEditingController(text: existingText);
  }

  @override
  void dispose() {
    _dateCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final DateTime now = DateTime.now();
    final DateTime initial = DateTime.tryParse(_dateCtrl.text.trim()) ?? now;
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: initial.isBefore(DateTime(2020)) ? now : initial,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );
    if (picked != null && mounted) {
      setState(() {
        _dateCtrl.text = DateFormat('yyyy-MM-dd').format(picked);
      });
    }
  }

  Future<void> _submit() async {
    if (_isSaving) return;
    final String noteText = _noteCtrl.text.trim();
    if (noteText.isEmpty) {
      setState(() {
        _errorText = 'Isi catatan tidak boleh kosong.';
      });
      return;
    }

    final bool unchangedLegacyLong =
        _hadOversizedLegacy &&
        widget.existingNote != null &&
        noteText == widget.existingNote!.noteText.trim();
    if (!unchangedLegacyLong &&
        noteText.length > ItineraryNoteModel.maxNoteLength) {
      setState(() {
        _errorText =
            'Catatan maksimal ${ItineraryNoteModel.maxNoteLength} karakter (saat ini ${noteText.length}).';
      });
      return;
    }

    setState(() {
      _isSaving = true;
      _errorText = null;
    });

    final String dateText = _dateCtrl.text.trim();
    final ItineraryNoteModel note = ItineraryNoteModel(
      destinationId: widget.item.id,
      destinationName: widget.item.name,
      plannedDate: dateText.isEmpty
          ? ItineraryNoteModel.unspecifiedDateLabel
          : dateText,
      noteText: noteText,
      updatedAt: DateTime.now().toUtc().toIso8601String(),
      extraFields:
          widget.existingNote?.extraFields ?? const <String, dynamic>{},
    );

    final ActionResult res = await widget.onSave(note);
    if (!mounted) return;

    if (res.success) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Catatan berhasil disimpan.'),
          backgroundColor: AppColors.primaryTeal,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } else {
      // Tetap buka dialog & pertahankan draft bila gagal menulis
      setState(() {
        _isSaving = false;
        _errorText = res.message ?? 'Perubahan belum tersimpan. Coba lagi.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      title: Row(
        children: [
          const Icon(Icons.edit_note_rounded, color: AppColors.primaryTeal),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              widget.existingNote == null
                  ? 'Tulis Catatan Kunjungan'
                  : 'Edit Catatan Kunjungan',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Destinasi: ${widget.item.name}',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.primaryDark,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _dateCtrl,
              enabled: !_isSaving,
              decoration: InputDecoration(
                labelText: 'Rencana Tanggal (Opsional)',
                hintText: ItineraryNoteModel.unspecifiedDateLabel,
                prefixIcon: IconButton(
                  tooltip: 'Pilih tanggal',
                  icon: const Icon(Icons.calendar_today, size: 18),
                  onPressed: _isSaving ? null : _pickDate,
                ),
                suffixIcon: _dateCtrl.text.isNotEmpty
                    ? IconButton(
                        tooltip: 'Kosongkan tanggal',
                        icon: const Icon(Icons.clear, size: 18),
                        onPressed: _isSaving
                            ? null
                            : () {
                                setState(() {
                                  _dateCtrl.clear();
                                });
                              },
                      )
                    : null,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _noteCtrl,
              enabled: !_isSaving,
              maxLines: 4,
              onChanged: (_) {
                if (_errorText != null) {
                  setState(() {
                    _errorText = null;
                  });
                }
              },
              decoration: InputDecoration(
                labelText: 'Catatan Rencana Kunjungan',
                hintText: 'Tulis rencana perjalanan, perlengkapan, atau kuliner yang ingin dicoba (maks. 1.000 karakter)...',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            if (_errorText != null) ...[
              const SizedBox(height: 8),
              Text(
                _errorText!,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.dangerRed,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSaving ? null : () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
        ElevatedButton.icon(
          onPressed: _isSaving ? null : _submit,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primaryTeal,
            foregroundColor: Colors.white,
          ),
          icon: _isSaving
              ? const SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Icon(Icons.save_outlined, size: 16),
          label: Text(_isSaving ? 'Menyimpan...' : 'Simpan'),
        ),
      ],
    );
  }
}
