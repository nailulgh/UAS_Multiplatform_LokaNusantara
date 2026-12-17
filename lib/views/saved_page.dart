import 'package:flutter/material.dart';

import '../controllers/app_controller.dart';
import '../models/destination_model.dart';
import '../models/itinerary_note_model.dart';
import '../theme/app_colors.dart';
import '../widgets/destination_image.dart';
import 'category_page.dart';
import 'detail_page.dart';

class SavedPage extends StatefulWidget {
  final VoidCallback? onExploreTap;
  final bool isStandalone;

  const SavedPage({super.key, this.onExploreTap, this.isStandalone = false});

  static const String routeName = '/saved';

  @override
  State<SavedPage> createState() => _SavedPageState();
}

class _SavedPageState extends State<SavedPage> {
  String _selectedFilter = 'Semua';
  String _activeSegment = 'Favorit';

  Future<void> _toggleFavoriteFromNotes(
    AppController controller,
    DestinationModel item,
  ) async {
    final ActionResult result = await controller.toggleFavorite(item.id);
    if (!mounted) return;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          result.success
              ? (controller.isFavorite(item.id)
                    ? '${item.name} ditambahkan ke favorit.'
                    : '${item.name} dihapus dari favorit.')
              : (result.message ?? 'Perubahan belum tersimpan. Coba lagi.'),
        ),
        backgroundColor: result.success ? null : AppColors.dangerRed,
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _handleRemoveBookmark(
    AppController controller,
    DestinationModel item,
  ) async {
    final ActionResult result = await controller.setFavorite(item.id, false);
    if (!mounted) return;

    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    if (!result.success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            result.message ?? 'Perubahan belum tersimpan. Coba lagi.',
          ),
          backgroundColor: AppColors.dangerRed,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${item.name} dihapus dari daftar favorit.'),
        duration: const Duration(seconds: 3),
        behavior: SnackBarBehavior.floating,
        action: SnackBarAction(
          label: 'BATAL',
          textColor: AppColors.accentAmber,
          onPressed: () {
            // Undo eksplisit: kembalikan ke true, bukan toggle buta
            controller.setFavorite(item.id, true);
          },
        ),
      ),
    );
  }

  List<DestinationModel> _filteredList(List<DestinationModel> savedItems) {
    if (_selectedFilter == 'Wisata Alam') {
      return savedItems.where((i) => i.category == 'Wisata Alam').toList();
    } else if (_selectedFilter == 'Kuliner') {
      return savedItems
          .where(
            (i) =>
                i.category == 'Kuliner Legendaris' ||
                i.category == 'Kafe & Santai',
          )
          .toList();
    }
    return savedItems;
  }

  @override
  Widget build(BuildContext context) {
    final AppController controller = AppControllerScope.of(context);
    final List<DestinationModel> savedItems = controller.destinations
        .where((item) => item.isFavorite)
        .toList();
    final List<DestinationModel> notedItems = controller.destinations
        .where((item) => controller.noteFor(item.id) != null)
        .toList();
    final List<DestinationModel> filtered = _filteredList(savedItems);

    final int alamCount = savedItems
        .where((i) => i.category == 'Wisata Alam')
        .length;
    final int kulinerCount = savedItems
        .where(
          (i) =>
              i.category == 'Kuliner Legendaris' ||
              i.category == 'Kafe & Santai',
        )
        .length;

    return Scaffold(
      backgroundColor: AppColors.backgroundLight,
      appBar: AppBar(
        backgroundColor: AppColors.surfaceWhite,
        elevation: 0,
        automaticallyImplyLeading: widget.isStandalone,
        leading: widget.isStandalone
            ? IconButton(
                tooltip: 'Kembali',
                icon: const Icon(
                  Icons.arrow_back_ios_new,
                  color: AppColors.textPrimary,
                  size: 18,
                ),
                onPressed: () => Navigator.pop(context),
              )
            : null,
        title: Column(
          children: [
            const Text(
              'Destinasi Disimpan',
              style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: 17,
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              '${savedItems.length} Favorit • ${notedItems.length} Catatan',
              style: const TextStyle(
                color: AppColors.textMuted,
                fontSize: 11.5,
                fontWeight: FontWeight.normal,
              ),
            ),
          ],
        ),
        centerTitle: true,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(color: AppColors.borderSubtle, height: 1),
        ),
      ),
      body: controller.isLoadingCatalog && controller.destinations.isEmpty
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.primaryTeal),
            )
          : Column(
              children: [
                const SizedBox(height: 12),
                _buildSegmentSwitcher(savedItems.length, notedItems.length),
                const SizedBox(height: 10),
                if (_activeSegment == 'Favorit')
                  Expanded(
                    child: savedItems.isEmpty
                        ? _buildEmptyState()
                        : Column(
                            children: [
                              _buildFilterChips(
                                savedItems.length,
                                alamCount,
                                kulinerCount,
                              ),
                              const SizedBox(height: 8),
                              Expanded(
                                child: filtered.isEmpty
                                    ? _buildEmptyFilterState()
                                    : RefreshIndicator(
                                        color: AppColors.primaryTeal,
                                        onRefresh: controller.refreshAll,
                                        child: ListView.builder(
                                          physics:
                                              const AlwaysScrollableScrollPhysics(),
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 16,
                                            vertical: 8,
                                          ),
                                          itemCount: filtered.length,
                                          itemBuilder: (context, index) {
                                            return _buildSavedCard(
                                              controller,
                                              filtered[index],
                                            );
                                          },
                                        ),
                                      ),
                              ),
                            ],
                          ),
                  )
                else
                  Expanded(
                    child: notedItems.isEmpty
                        ? _buildEmptyNotesState()
                        : RefreshIndicator(
                            color: AppColors.primaryTeal,
                            onRefresh: controller.refreshAll,
                            child: ListView.builder(
                              physics: const AlwaysScrollableScrollPhysics(),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 8,
                              ),
                              itemCount: notedItems.length,
                              itemBuilder: (context, index) {
                                return _buildNotedCard(
                                  controller,
                                  notedItems[index],
                                );
                              },
                            ),
                          ),
                  ),
              ],
            ),
    );
  }

  Widget _buildSegmentSwitcher(int favCount, int noteCount) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: AppColors.surfaceWhite,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.borderSubtle),
        ),
        child: Row(
          children: [
            _buildSegmentButton(
              label: 'Favorit ($favCount)',
              selected: _activeSegment == 'Favorit',
              onTap: () {
                setState(() {
                  _activeSegment = 'Favorit';
                });
              },
            ),
            _buildSegmentButton(
              label: 'Catatan ($noteCount)',
              selected: _activeSegment == 'Catatan',
              onTap: () {
                setState(() {
                  _activeSegment = 'Catatan';
                });
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSegmentButton({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          constraints: const BoxConstraints(minHeight: 40),
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          decoration: BoxDecoration(
            color: selected ? AppColors.primaryTeal : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: selected ? Colors.white : AppColors.textPrimary,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyNotesState() {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 32.0, vertical: 16),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                color: AppColors.amberBg,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.edit_note_rounded,
                size: 58,
                color: AppColors.amberDark,
              ),
            ),
            const SizedBox(height: 18),
            const Text(
              'Belum Ada Catatan Perjalanan',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Buka detail destinasi wisata atau kuliner untuk menulis rencana tanggal dan catatan perjalanan lokal.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                color: AppColors.textMuted,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: () {
                if (widget.onExploreTap != null) {
                  widget.onExploreTap!();
                } else {
                  Navigator.pushNamed(context, CategoryPage.routeName);
                }
              },
              icon: const Icon(Icons.explore_outlined, color: Colors.white),
              label: const Text(
                'Jelajahi Destinasi',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryTeal,
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 12,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                elevation: 0,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNotedCard(AppController controller, DestinationModel item) {
    final ItineraryNoteModel note = controller.noteFor(item.id)!;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: Card(
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AppColors.borderSubtle),
        ),
        color: AppColors.surfaceWhite,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () {
            Navigator.pushNamed(context, DetailPage.routeName, arguments: item);
          },
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: DestinationImage(
                        imageUrl: item.imageUrl,
                        width: 72,
                        height: 72,
                        showFallbackLabel: false,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  item.category.toUpperCase(),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.primaryTeal,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                              ),
                              IconButton(
                                tooltip: item.isFavorite
                                    ? 'Hapus dari favorit'
                                    : 'Simpan ke favorit',
                                constraints: const BoxConstraints(
                                  minWidth: 40,
                                  minHeight: 40,
                                ),
                                padding: EdgeInsets.zero,
                                onPressed: () =>
                                    _toggleFavoriteFromNotes(controller, item),
                                icon: Icon(
                                  item.isFavorite
                                      ? Icons.favorite
                                      : Icons.favorite_border,
                                  color: item.isFavorite
                                      ? AppColors.favoriteRed
                                      : AppColors.textMuted,
                                  size: 18,
                                ),
                              ),
                            ],
                          ),
                          Text(
                            item.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${item.district}, ${item.city} • ${controller.formattedDistanceTo(item)}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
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
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.amberBg,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: AppColors.accentAmber.withValues(alpha: 0.4),
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.edit_note_rounded,
                        size: 16,
                        color: AppColors.amberDark,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          '[${note.formatPlannedDateDisplay()}] ${note.noteText}',
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textPrimary,
                            height: 1.35,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: AppColors.primaryLight.withValues(alpha: 0.5),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.bookmark_border_rounded,
                size: 64,
                color: AppColors.primaryTeal,
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'Belum Ada Destinasi Disimpan',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Tekan ikon hati pada kartu destinasi wisata atau kuliner untuk menyimpannya di daftar favorit.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                color: AppColors.textMuted,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: () {
                if (widget.onExploreTap != null) {
                  widget.onExploreTap!();
                } else {
                  Navigator.pushNamed(context, CategoryPage.routeName);
                }
              },
              icon: const Icon(Icons.explore_outlined, color: Colors.white),
              label: const Text(
                'Mulai Eksplorasi Sekarang',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryTeal,
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 12,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                elevation: 0,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyFilterState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.filter_list_off_rounded,
              size: 48,
              color: AppColors.textMuted,
            ),
            const SizedBox(height: 12),
            const Text(
              'Tidak ada favorit pada kategori ini.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, color: AppColors.textMuted),
            ),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: () {
                setState(() {
                  _selectedFilter = 'Semua';
                });
              },
              child: const Text('Tampilkan Semua'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterChips(int allCount, int alamCount, int kulinerCount) {
    final List<Map<String, Object>> filters = <Map<String, Object>>[
      {'name': 'Semua', 'count': allCount},
      {'name': 'Wisata Alam', 'count': alamCount},
      {'name': 'Kuliner', 'count': kulinerCount},
    ];

    return SizedBox(
      height: 40,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: filters.length,
        itemBuilder: (context, index) {
          final Map<String, Object> f = filters[index];
          final String name = f['name']! as String;
          final int count = f['count']! as int;
          final bool isSelected = _selectedFilter == name;

          return Padding(
            padding: const EdgeInsets.only(right: 8.0),
            child: InkWell(
              onTap: () {
                setState(() {
                  _selectedFilter = name;
                });
              },
              borderRadius: BorderRadius.circular(50),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: isSelected
                      ? AppColors.primaryTeal
                      : AppColors.surfaceWhite,
                  borderRadius: BorderRadius.circular(50),
                  border: Border.all(
                    color: isSelected
                        ? AppColors.primaryTeal
                        : AppColors.borderSubtle,
                  ),
                ),
                child: Text(
                  '$name ($count)',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: isSelected
                        ? FontWeight.bold
                        : FontWeight.normal,
                    color: isSelected ? Colors.white : AppColors.textPrimary,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildSavedCard(AppController controller, DestinationModel item) {
    final ItineraryNoteModel? savedNote = controller.noteFor(item.id);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: Card(
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AppColors.borderSubtle),
        ),
        color: AppColors.surfaceWhite,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () {
            Navigator.pushNamed(context, DetailPage.routeName, arguments: item);
          },
          child: Padding(
            padding: const EdgeInsets.all(12.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: DestinationImage(
                        imageUrl: item.imageUrl,
                        width: 90,
                        height: 90,
                        showFallbackLabel: false,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  item.category.toUpperCase(),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.primaryTeal,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                              ),
                              IconButton(
                                tooltip: 'Hapus dari favorit',
                                constraints: const BoxConstraints(
                                  minWidth: 40,
                                  minHeight: 40,
                                ),
                                padding: EdgeInsets.zero,
                                onPressed: () =>
                                    _handleRemoveBookmark(controller, item),
                                icon: const Icon(
                                  Icons.favorite,
                                  color: AppColors.favoriteRed,
                                  size: 18,
                                ),
                              ),
                            ],
                          ),
                          Text(
                            item.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              const Icon(
                                Icons.star_rounded,
                                color: AppColors.accentAmber,
                                size: 14,
                              ),
                              const SizedBox(width: 2),
                              Text(
                                '${item.rating}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Text(
                                  '(${item.reviewCount} ulasan)',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: AppColors.textMuted,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            alignment: WrapAlignment.spaceBetween,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                item.formattedPrice,
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.primaryDark,
                                ),
                              ),
                              InkWell(
                                borderRadius: BorderRadius.circular(8),
                                onTap: () async {
                                  final res = await controller.mapLauncher
                                      .openDirections(item);
                                  if (!mounted || res.success) return;
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(res.message),
                                      backgroundColor: AppColors.dangerRed,
                                    ),
                                  );
                                },
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.primaryLight,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: const Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.directions,
                                        size: 13,
                                        color: AppColors.primaryDark,
                                      ),
                                      SizedBox(width: 4),
                                      Flexible(
                                        child: Text(
                                          'Arah',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.bold,
                                            color: AppColors.primaryDark,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                if (savedNote != null) ...[
                  const SizedBox(height: 10),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.amberBg,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: AppColors.accentAmber.withValues(alpha: 0.4),
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.edit_note_rounded,
                          size: 16,
                          color: AppColors.amberDark,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            '[${savedNote.formatPlannedDateDisplay()}] ${savedNote.noteText}',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: AppColors.textPrimary,
                              height: 1.35,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
