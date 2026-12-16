import 'package:flutter/material.dart';

import '../controllers/app_controller.dart';
import '../models/location_reference_model.dart';
import '../services/persistence_service.dart';
import '../theme/app_colors.dart';
import 'saved_page.dart';

class ProfilePage extends StatelessWidget {
  final VoidCallback? onOpenSaved;
  final bool isStandalone;

  const ProfilePage({super.key, this.onOpenSaved, this.isStandalone = false});

  static const String routeName = '/profile';

  @override
  Widget build(BuildContext context) {
    final AppController controller = AppControllerScope.of(context);
    final int savedCount = controller.favoriteCount;
    final int notesCount = controller.notesCount;
    final int catalogCount = controller.destinations.length;
    final LocationReferenceModel loc = controller.locationReference;

    return Scaffold(
      backgroundColor: AppColors.backgroundLight,
      appBar: AppBar(
        backgroundColor: AppColors.surfaceWhite,
        elevation: 0,
        automaticallyImplyLeading: isStandalone,
        leading: isStandalone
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
          'Akun & Pengaturan',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: 17,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(color: AppColors.borderSubtle, height: 1),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 16.0),
        child: Column(
          children: [
            _buildProfileHeader(),
            const SizedBox(height: 16),
            _buildQuickStatRow(savedCount, catalogCount, notesCount),
            const SizedBox(height: 20),
            _buildMenuSection(
              title: 'Eksplorasi & Preferensi Pengguna',
              items: [
                _MenuItem(
                  icon: Icons.bookmark_added_outlined,
                  iconColor: AppColors.primaryTeal,
                  title: 'Koleksi Favorit Saya',
                  subtitle: '$savedCount destinasi tersimpan',
                  onTap: () {
                    if (onOpenSaved != null) {
                      onOpenSaved!();
                    } else {
                      Navigator.pushNamed(context, SavedPage.routeName);
                    }
                  },
                ),
                _MenuItem(
                  icon: Icons.my_location_outlined,
                  iconColor: AppColors.infoBlue,
                  title: 'Preferensi Lokasi Aktif',
                  subtitle:
                      '${loc.sourceDisplayLabel} • ${loc.formattedCoordinates}',
                  onTap: () => _showLocationInfoDialog(context, controller),
                ),
                _MenuItem(
                  icon: Icons.folder_special_outlined,
                  iconColor: AppColors.accentAmber,
                  title: 'Berkas Catatan Kunjungan',
                  subtitle: controller.isNotesCorrupt
                      ? 'Perlu perhatian: berkas catatan rusak'
                      : '$notesCount catatan tersimpan',
                  onTap: () =>
                      _showPersistenceDiagnosticsDialog(context, controller),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _buildMenuSection(
              title: 'Penyimpanan Lokal & Informasi Aplikasi',
              items: [
                _MenuItem(
                  icon: Icons.storage_rounded,
                  iconColor: AppColors.purpleAccent,
                  title: 'Diagnostik Data Persistence',
                  subtitle: 'SharedPreferences & File JSON lokal',
                  badgeText:
                      (controller.isNotesCorrupt ||
                          controller.isLocationCorrupt)
                      ? 'CEK'
                      : 'AKTIF',
                  onTap: () =>
                      _showPersistenceDiagnosticsDialog(context, controller),
                ),
                _MenuItem(
                  icon: Icons.info_outline,
                  iconColor: AppColors.primaryDark,
                  title: 'Tentang Aplikasi LokaNusantara',
                  subtitle: 'Versi 2.0.0 (UAS Pemrograman Multiplatform)',
                  onTap: () => _showAboutDialog(context),
                ),
                _MenuItem(
                  icon: Icons.restart_alt_outlined,
                  iconColor: AppColors.dangerRed,
                  title: 'Reset Data Penyimpanan Lokal',
                  subtitle: 'Kembalikan favorit default, hapus lokasi & kosongkan catatan',
                  isDestructive: true,
                  onTap: () => _showResetDialog(context, controller),
                ),
              ],
            ),
            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }

  Widget _buildProfileHeader() {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: AppColors.borderSubtle),
      ),
      color: AppColors.surfaceWhite,
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.primaryTeal, width: 2.5),
              ),
              child: const CircleAvatar(
                radius: 40,
                backgroundColor: AppColors.primaryLight,
                child: Icon(
                  Icons.person,
                  size: 48,
                  color: AppColors.primaryTeal,
                ),
              ),
            ),
            const SizedBox(height: 14),
            const Text(
              'Muhammad Nailul Ghufron Majid',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'NIM: 240605110160 • Teknik Informatika',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: AppColors.textMuted,
              ),
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.primaryLight.withValues(alpha: 0.5),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: AppColors.primaryTeal.withValues(alpha: 0.3),
                ),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.school, size: 14, color: AppColors.primaryDark),
                  SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      'UIN Maulana Malik Ibrahim Malang',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primaryDark,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickStatRow(int savedCount, int catalogCount, int notesCount) {
    return Row(
      children: [
        Expanded(
          child: _buildStatItem(
            value: '$savedCount',
            label: 'Disimpan',
            icon: Icons.bookmark,
            color: AppColors.primaryTeal,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _buildStatItem(
            value: '$catalogCount',
            label: 'Destinasi',
            icon: Icons.place_rounded,
            color: AppColors.infoBlue,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _buildStatItem(
            value: '$notesCount',
            label: 'Catatan File',
            icon: Icons.edit_note_rounded,
            color: AppColors.accentAmber,
          ),
        ),
      ],
    );
  }

  Widget _buildStatItem({
    required String value,
    required String label,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
      decoration: BoxDecoration(
        color: AppColors.surfaceWhite,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(height: 6),
          Text(
            value,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
          ),
        ],
      ),
    );
  }

  Widget _buildMenuSection({
    required String title,
    required List<_MenuItem> items,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4.0, bottom: 8.0),
          child: Text(
            title,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: AppColors.textMuted,
              letterSpacing: 0.3,
            ),
          ),
        ),
        Card(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(color: AppColors.borderSubtle),
          ),
          color: AppColors.surfaceWhite,
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: items.map((item) {
              final bool isLast = items.indexOf(item) == items.length - 1;
              return Column(
                children: [
                  ListTile(
                    onTap: item.onTap,
                    leading: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: item.iconColor.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(item.icon, color: item.iconColor, size: 20),
                    ),
                    title: Text(
                      item.title,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: item.isDestructive
                            ? AppColors.dangerRed
                            : AppColors.textPrimary,
                      ),
                    ),
                    subtitle: Text(
                      item.subtitle,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textMuted,
                      ),
                    ),
                    trailing: item.badgeText != null
                        ? Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.primaryLight,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              item.badgeText!,
                              style: const TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: AppColors.primaryDark,
                              ),
                            ),
                          )
                        : const Icon(
                            Icons.chevron_right,
                            color: AppColors.textMuted,
                            size: 18,
                          ),
                  ),
                  if (!isLast)
                    const Divider(
                      height: 1,
                      thickness: 1,
                      indent: 56,
                      color: AppColors.borderSubtle,
                    ),
                ],
              );
            }).toList(),
          ),
        ),
      ],
    );
  }

  void _showLocationInfoDialog(BuildContext context, AppController controller) {
    final LocationReferenceModel loc = controller.locationReference;
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.location_on, color: AppColors.primaryTeal),
            SizedBox(width: 8),
            Expanded(child: Text('Preferensi Lokasi Tersimpan')),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Sumber: ${loc.sourceDisplayLabel}'),
            const SizedBox(height: 4),
            Text('Koordinat: ${loc.formattedCoordinates}'),
            if (loc.formatCapturedAtLocal() != null) ...[
              const SizedBox(height: 4),
              Text('Diperbarui: ${loc.formatCapturedAtLocal()}'),
            ],
            if (loc.formattedAccuracy != null) ...[
              const SizedBox(height: 4),
              Text('Akurasi: ${loc.formattedAccuracy}'),
            ],
            const SizedBox(height: 8),
            const Text(
              'Koordinat disimpan secara lokal di perangkat untuk menghitung jarak destinasi.',
              style: TextStyle(fontSize: 12, color: AppColors.textMuted),
            ),
          ],
        ),
        actions: [
          if (loc.source != LocationSource.defaultReference)
            TextButton(
              onPressed: () async {
                Navigator.pop(ctx);
                final ActionResult res = await controller.clearSavedLocation();
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      res.message ?? 'Lokasi direset ke acuan default.',
                    ),
                  ),
                );
              },
              child: const Text(
                'Hapus Lokasi',
                style: TextStyle(color: AppColors.dangerRed),
              ),
            ),
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text(
              'Tutup',
              style: TextStyle(color: AppColors.primaryTeal),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showPersistenceDiagnosticsDialog(
    BuildContext context,
    AppController controller,
  ) async {
    final StorageDiagnostics? diag = await controller.loadDiagnostics();
    if (!context.mounted) return;

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text(
          'Diagnostik Data Persistence',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        content: diag == null
            ? const Text('Gagal memuat diagnostik penyimpanan.')
            : SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '1. Shared Preferences (Key-Value Storage)',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                        color: AppColors.primaryDark,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '• Destinasi Favorit: ${diag.favoriteCount} ID\n'
                      '• Kategori Beranda: ${diag.lastCategory}\n'
                      '• Sumber Lokasi: ${diag.locationReference.sourceDisplayLabel}\n'
                      '• Koordinat Acuan: ${diag.locationReference.formattedCoordinates}\n'
                      '• Status Lokasi: ${diag.locationCorrupt ? 'Corrupt (fallback sementara)' : 'Valid'}',
                      style: const TextStyle(fontSize: 12, height: 1.45),
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      '2. Read and Write Files (File System Storage)',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                        color: AppColors.primaryDark,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '• Nama File: ${diag.notesFileName}\n'
                      '• Catatan Katalog Aktif: ${diag.notesCount} item\n'
                      '• Total Entri Mentah: ${diag.totalRawNotesCount} item\n'
                      '• Ukuran Berkas: ${diag.fileSizeBytes} bytes\n'
                      '• Status Berkas: ${diag.notesCorrupt ? 'Corrupt (data asli dijaga)' : 'Valid'}\n'
                      '• Backup Migrasi: ${diag.migrationBackupCount} file\n'
                      '• Konflik Alias: ${diag.conflictAliasIds.isEmpty ? 'Tidak ada' : diag.conflictAliasIds.join(', ')}\n'
                      '• Entri Unmapped: ${diag.unmappedNoteIds.isEmpty ? 'Tidak ada' : diag.unmappedNoteIds.join(', ')}\n'
                      '• Path: ${diag.notesFilePath}',
                      style: const TextStyle(fontSize: 12, height: 1.45),
                    ),
                  ],
                ),
              ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryTeal,
            ),
            child: const Text('Tutup', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _showAboutDialog(BuildContext context) {
    showAboutDialog(
      context: context,
      applicationName: 'LokaNusantara',
      applicationVersion: '2.0.0 (UAS Pemrograman Multiplatform)',
      applicationLegalese: '© 2026 Muhammad Nailul Ghufron Majid - UIN Maulana Malik Ibrahim Malang',
      children: const [
        SizedBox(height: 10),
        Text(
          'Aplikasi rekomendasi destinasi wisata dan kuliner Malang Raya & Kota Batu berbasis Flutter dengan integrasi lokasi perangkat foreground, perhitungan jarak Haversine, peluncuran peta eksternal, serta data persistence lokal (SharedPreferences & File JSON).',
          style: TextStyle(fontSize: 12),
        ),
      ],
    );
  }

  void _showResetDialog(BuildContext context, AppController controller) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Konfirmasi Reset Data Aplikasi'),
        content: const Text(
          'Reset akan mengembalikan daftar favorit ke default katalog, kategori Beranda ke Semua, menghapus lokasi perangkat tersimpan ke acuan Klojen, dan mengosongkan berkas catatan kunjungan serta backup migrasi milik aplikasi.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              final ResetResult result = await controller.resetAllData();
              if (!context.mounted) return;
              final String msg = result.isFullSuccess
                  ? 'Seluruh data aplikasi berhasil direset ke kondisi awal.'
                  : 'Reset parsial: Prefs=${result.preferencesResetOk ? 'OK' : 'Gagal'}, File=${result.notesResetOk ? 'OK' : 'Gagal'}.';
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(msg),
                  backgroundColor: result.isFullSuccess
                      ? AppColors.primaryTeal
                      : AppColors.dangerRed,
                  behavior: SnackBarBehavior.floating,
                ),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.dangerRed,
            ),
            child: const Text('Reset', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }
}

class _MenuItem {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final String? badgeText;
  final bool isDestructive;
  final VoidCallback onTap;

  _MenuItem({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    this.badgeText,
    this.isDestructive = false,
    required this.onTap,
  });
}
