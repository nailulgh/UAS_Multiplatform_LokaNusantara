import 'package:flutter/material.dart';

import '../controllers/app_controller.dart';
import '../models/destination_model.dart';
import '../services/distance_service.dart';
import '../theme/app_colors.dart';
import '../widgets/destination_image.dart';
import '../widgets/location_reference_header.dart';
import 'detail_page.dart';

class CategoryPage extends StatefulWidget {
  final bool isStandalone;
  final String? initialSort;
  final int initialSortRequestToken;

  const CategoryPage({
    super.key,
    this.isStandalone = true,
    this.initialSort,
    this.initialSortRequestToken = 0,
  });

  static const String routeName = '/category';

  @override
  State<CategoryPage> createState() => _CategoryPageState();
}

class _CategoryPageState extends State<CategoryPage> {
  String _selectedCategory = 'Semua';
  String _activeSort = 'Populer';
  final TextEditingController _searchController = TextEditingController();

  static const List<Map<String, String>> _categoryTabs = <Map<String, String>>[
    {'name': 'Semua', 'icon': '✨'},
    {'name': 'Wisata Alam', 'icon': '🏔️'},
    {'name': 'Budaya & Edukasi', 'icon': '🏛️'},
    {'name': 'Wahana Rekreasi', 'icon': '🎡'},
    {'name': 'Kuliner Legendaris', 'icon': '🍜'},
    {'name': 'Kafe & Santai', 'icon': '☕'},
  ];

  static const List<String> _sortOptions = <String>[
    'Populer',
    'Terdekat',
    'Harga',
    'Rating ≥ 4,6',
  ];

  @override
  void initState() {
    super.initState();
    if (widget.initialSort != null &&
        _sortOptions.contains(widget.initialSort)) {
      _activeSort = widget.initialSort!;
    }
  }

  @override
  void didUpdateWidget(covariant CategoryPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    final bool sortTriggered =
        widget.initialSortRequestToken != oldWidget.initialSortRequestToken ||
        widget.initialSort != oldWidget.initialSort;
    if (sortTriggered &&
        widget.initialSort != null &&
        _sortOptions.contains(widget.initialSort)) {
      _activeSort = widget.initialSort!;
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _resetFilters() {
    setState(() {
      _searchController.clear();
      _selectedCategory = 'Semua';
      _activeSort = 'Populer';
    });
  }

  List<DestinationModel> _computeDisplayed(AppController controller) {
    final String query = _searchController.text.toLowerCase().trim();
    List<DestinationModel> list = List<DestinationModel>.from(
      controller.destinations,
    );

    if (_selectedCategory != 'Semua') {
      list = list.where((item) => item.category == _selectedCategory).toList();
    }

    if (query.isNotEmpty) {
      list = list.where((item) {
        return item.name.toLowerCase().contains(query) ||
            item.category.toLowerCase().contains(query) ||
            item.district.toLowerCase().contains(query) ||
            item.city.toLowerCase().contains(query) ||
            item.description.toLowerCase().contains(query);
      }).toList();
    }

    if (_activeSort == 'Populer') {
      list.sort((a, b) {
        final int cmp = b.reviewCount.compareTo(a.reviewCount);
        return cmp != 0 ? cmp : a.id.compareTo(b.id);
      });
    } else if (_activeSort == 'Terdekat') {
      list.sort(
        (a, b) => DistanceService.compareByDistance(
          a,
          b,
          controller.locationReference,
        ),
      );
    } else if (_activeSort == 'Harga') {
      list.sort((a, b) {
        final int cmp = a.ticketPrice.compareTo(b.ticketPrice);
        return cmp != 0 ? cmp : a.id.compareTo(b.id);
      });
    } else if (_activeSort == 'Rating ≥ 4,6') {
      list = list.where((item) => item.rating >= 4.6).toList();
      list.sort((a, b) {
        final int cmp = b.rating.compareTo(a.rating);
        return cmp != 0 ? cmp : a.id.compareTo(b.id);
      });
    }

    return list;
  }

  Future<void> _toggleBookmark(AppController controller, String id) async {
    final ActionResult res = await controller.toggleFavorite(id);
    if (!mounted) return;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          res.success
              ? (controller.isFavorite(id)
                    ? 'Destinasi disimpan ke favorit.'
                    : 'Destinasi dihapus dari favorit.')
              : (res.message ?? 'Perubahan belum tersimpan. Coba lagi.'),
        ),
        backgroundColor: res.success ? null : AppColors.dangerRed,
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  int _countByCategory(AppController controller, String category) {
    if (category == 'Semua') return controller.destinations.length;
    return controller.destinations.where((e) => e.category == category).length;
  }

  @override
  Widget build(BuildContext context) {
    final AppController controller = AppControllerScope.of(context);
    final List<DestinationModel> displayed = _computeDisplayed(controller);

    return Scaffold(
      backgroundColor: AppColors.backgroundLight,
      appBar: _buildAppBar(),
      body: controller.isLoadingCatalog && controller.destinations.isEmpty
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.primaryTeal),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 12),
                _buildSearchInput(),
                const SizedBox(height: 10),
                const LocationReferenceHeader(),
                const SizedBox(height: 10),
                _buildCategoryChips(controller),
                const SizedBox(height: 12),
                _buildSortAndCounterBar(displayed.length),
                const SizedBox(height: 8),
                Expanded(
                  child: displayed.isEmpty
                      ? _buildEmptyState()
                      : RefreshIndicator(
                          color: AppColors.primaryTeal,
                          onRefresh: controller.refreshAll,
                          child: ListView.builder(
                            physics: const AlwaysScrollableScrollPhysics(),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 8,
                            ),
                            itemCount: displayed.length,
                            itemBuilder: (context, index) {
                              return _buildDestinationCard(
                                controller,
                                displayed[index],
                              );
                            },
                          ),
                        ),
                ),
              ],
            ),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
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
      title: const Text(
        'Eksplor Wisata & Kuliner',
        style: TextStyle(
          color: AppColors.textPrimary,
          fontSize: 18,
          fontWeight: FontWeight.bold,
          letterSpacing: -0.2,
        ),
      ),
      centerTitle: true,
      actions: [
        IconButton(
          tooltip: 'Reset filter dan urutan',
          icon: const Icon(
            Icons.filter_alt_off_outlined,
            color: AppColors.primaryTeal,
            size: 20,
          ),
          onPressed: _resetFilters,
        ),
      ],
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(1),
        child: Container(color: AppColors.borderSubtle, height: 1),
      ),
    );
  }

  Widget _buildSearchInput() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surfaceWhite,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.borderSubtle),
        ),
        child: TextField(
          controller: _searchController,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            hintText: 'Cari destinasi, kuliner, lokasi...',
            hintStyle: const TextStyle(
              color: AppColors.textMuted,
              fontSize: 13,
            ),
            prefixIcon: const Icon(
              Icons.search,
              color: AppColors.primaryTeal,
              size: 20,
            ),
            suffixIcon: _searchController.text.isNotEmpty
                ? IconButton(
                    tooltip: 'Hapus pencarian',
                    icon: const Icon(
                      Icons.close,
                      size: 16,
                      color: AppColors.textMuted,
                    ),
                    onPressed: () {
                      _searchController.clear();
                      setState(() {});
                    },
                  )
                : null,
            border: InputBorder.none,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 12,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCategoryChips(AppController controller) {
    return SizedBox(
      height: 44,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: _categoryTabs.length,
        itemBuilder: (context, index) {
          final Map<String, String> cat = _categoryTabs[index];
          final String catName = cat['name']!;
          final String catIcon = cat['icon']!;
          final bool isSelected = _selectedCategory == catName;
          final int count = _countByCategory(controller, catName);

          return Padding(
            padding: const EdgeInsets.only(right: 8.0),
            child: InkWell(
              onTap: () {
                setState(() {
                  _selectedCategory = catName;
                });
              },
              borderRadius: BorderRadius.circular(50),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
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
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(catIcon, style: const TextStyle(fontSize: 13)),
                    const SizedBox(width: 6),
                    Text(
                      '$catName ($count)',
                      style: TextStyle(
                        color: isSelected
                            ? Colors.white
                            : AppColors.textPrimary,
                        fontSize: 12,
                        fontWeight: isSelected
                            ? FontWeight.bold
                            : FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildSortAndCounterBar(int count) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0),
      child: Row(
        children: [
          Text(
            '$count tempat',
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Align(
              alignment: Alignment.centerRight,
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: _sortOptions.map((opt) {
                    final bool isSelected = _activeSort == opt;
                    return Padding(
                      padding: const EdgeInsets.only(left: 6.0),
                      child: InkWell(
                        onTap: () {
                          setState(() {
                            _activeSort = opt;
                          });
                        },
                        borderRadius: BorderRadius.circular(20),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? AppColors.primaryLight.withValues(alpha: 0.8)
                                : AppColors.surfaceWhite,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: isSelected
                                  ? AppColors.primaryTeal
                                  : AppColors.borderSubtle,
                            ),
                          ),
                          child: Text(
                            opt,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: isSelected
                                  ? FontWeight.bold
                                  : FontWeight.normal,
                              color: isSelected
                                  ? AppColors.primaryDark
                                  : AppColors.textMuted,
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDestinationCard(
    AppController controller,
    DestinationModel item,
  ) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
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
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Stack(
                children: [
                  DestinationImage(
                    imageUrl: item.imageUrl,
                    height: 165,
                    width: double.infinity,
                  ),
                  Positioned(
                    top: 10,
                    left: 10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.65),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.star,
                            color: AppColors.accentAmber,
                            size: 14,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '${item.rating} (${item.reviewCount})',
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
                  Positioned(
                    top: 4,
                    right: 4,
                    child: IconButton(
                      tooltip: item.isFavorite
                          ? 'Hapus dari favorit'
                          : 'Simpan ke favorit',
                      onPressed: () => _toggleBookmark(controller, item.id),
                      icon: Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceWhite.withValues(alpha: 0.9),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          item.isFavorite
                              ? Icons.favorite
                              : Icons.favorite_border,
                          color: item.isFavorite
                              ? AppColors.favoriteRed
                              : AppColors.textMuted,
                          size: 18,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.all(14.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Flexible(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.primaryLight.withValues(
                                alpha: 0.6,
                              ),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              item.category.toUpperCase(),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: AppColors.primaryDark,
                                letterSpacing: 0.4,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          item.formattedPrice,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primaryTeal,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      item.name,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        const Icon(
                          Icons.location_on_outlined,
                          size: 14,
                          color: AppColors.textMuted,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            '${item.district}, ${item.city}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          flex: 0,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.primaryLight.withValues(
                                alpha: 0.75,
                              ),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              controller.formattedDistanceTo(item),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.bold,
                                color: AppColors.primaryDark,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    const Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Text(
                          'Lihat Detail',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primaryTeal,
                          ),
                        ),
                        SizedBox(width: 2),
                        Icon(
                          Icons.arrow_forward_ios,
                          size: 10,
                          color: AppColors.primaryTeal,
                        ),
                      ],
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

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.search_off_rounded,
              size: 54,
              color: AppColors.textMuted.withValues(alpha: 0.5),
            ),
            const SizedBox(height: 12),
            const Text(
              'Tidak ada destinasi yang cocok.',
              style: TextStyle(fontSize: 14, color: AppColors.textMuted),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _resetFilters,
              icon: const Icon(Icons.refresh),
              label: const Text('Reset filter'),
            ),
          ],
        ),
      ),
    );
  }
}
