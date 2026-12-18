# Technical Implementation & Audit Evidence Report — LokaNusantara 2.0

Dokumen ini menyajikan bukti teknis aktual untuk keperluan **audit independen** dan penyusunan **Laporan UAS Pemrograman Multiplatform**. Seluruh path file, nama simbol, rentang baris, dan hasil uji mengacu pada state terverifikasi di branch `uas/lokanusantara-2.0` (versi `2.0.0+2`, melanjutkan baseline UTS commit `7c014b3c78c4fc2db51eeeb3211c1d32bdac9552`).

---

## 1. Bukti Implementasi Device Capabilities

### 1.1 Foreground Location & Permission Lifecycle
- **Konfigurasi Platform:**
  - Android: `android/app/src/main/AndroidManifest.xml` (`ACCESS_FINE_LOCATION`, `ACCESS_COARSE_LOCATION`, `INTERNET`, serta `<queries>` HTTPS `ACTION_VIEW`).
  - iOS (konfigurasi `Info.plist` saja, **belum diuji di perangkat/simulator iOS**): `ios/Runner/Info.plist` (`NSLocationWhenInUseUsageDescription`, `CFBundleDisplayName`).
- **Layanan Lokasi (`lib/services/location_service.dart`):**
  - `LocationPlatformAdapter` (baris 47–54) & `GeolocatorPlatformAdapter` (baris 56–101): Abstraksi `geolocator: 14.2.0` agar logika izin, layanan lokasi, timeout, dan error dapat diuji deterministik.
  - `LocationService.defaultPositionTimeout = Duration(seconds: 15)` (baris 106).
  - `LocationService.requestCurrentLocation()` (baris 124–233): Memeriksa `isLocationServiceEnabled()`, `checkPermission()`, `requestPermission()` (hanya saat dipanggil pengguna, tanpa prompt otomatis saat startup), memanggil `getCurrentPosition(timeLimit: 15s)`, serta mengembalikan `LocationFetchResult` dengan `LocationFetchStatus` (`success`, `serviceDisabled`, `denied`, `deniedForever`, `timeout`, `unavailableOrError`, dan `saveFailed` pada lapisan controller).
  - `LocationService.openAppSettings()` (baris 235–241) & `LocationService.openLocationSettings()` (baris 243–249).

### 1.2 Haversine Distance & External Google Maps Launch
- **Perhitungan Jarak (`lib/services/distance_service.dart`):**
  - `DistanceService.earthRadiusMeters = 6371000.0` (baris 9).
  - `DistanceService.haversineMeters(...)` (baris 22–47), `distanceMeters(...)` (baris 49–62), `formatDistance(...)` (baris 65–74, format `m` untuk `< 999.5 m` dan `km` desimal koma Indonesia untuk `>= 999.5 m`), `compareByDistance(...)` (baris 78–94, tie-break ID ascending, koordinat invalid di akhir).
- **Peluncuran Google Maps Eksternal (`lib/services/map_launcher_service.dart`):**
  - `MapLauncherService.openSearch(DestinationModel)` (baris 63–78): URI HTTPS `https://www.google.com/maps/search/?api=1&query=lat,lng` dengan `LaunchMode.externalApplication`.
  - `MapLauncherService.openDirections(DestinationModel)` (baris 80–95): URI HTTPS `https://www.google.com/maps/dir/?api=1&destination=lat,lng` (destination-only, tanpa mengirim koordinat pengguna).
  - `MapLauncherService.open(...)` (baris 97–121) & `copyCoordinates(...)` (baris 123–133): Menangani return `false` maupun exception secara jujur serta menyediakan aksi salin koordinat ke clipboard.

---

## 2. Bukti Asynchronous Programming (`await`, Busy Gate, Timeout, Token, Error Handling)

- **State Owner & Concurrency Guard (`lib/controllers/app_controller.dart`):**
  - `AppController.initialize()` (baris 119–146): Memuat katalog, preferensi, referensi lokasi, dan catatan secara berurutan dengan proteksi `_isDisposed`.
  - `AppController.refreshAll()` (baris 148–151) & `reloadPersistenceData()` (baris 153–211): Memuat ulang katalog/storage sambil mempertahankan flag `isFromCurrentSession` bila posisi GPS aktif sesi berjalan belum berubah dan menjaga `_locationGeneration` agar tidak menimpa hasil manual/GPS yang lebih baru.
  - `AppController.requestDeviceLocation()` (baris 385–451):
    - **Busy gate:** Menolak/mengabaikan tap ganda saat `_isLocationBusy == true`.
    - **Generation token (`_locationGeneration`):** Setiap mutasi manual (`selectManualLocation` baris 339–359), hapus lokasi (`clearSavedLocation` baris 361–381), atau `resetAllData()` (baris 473–530, dengan re-entrancy guard `_isResetting`) menaikkan `_locationGeneration`. Bila operasi GPS yang masih berjalan selesai setelah token berubah atau controller di-dispose, hasilnya dibuang agar tidak menimpa pilihan pengguna yang lebih baru.
  - **Serialized Storage Queue (`lib/services/persistence_service.dart`):**
    - `_enqueuePrefs` (baris 167–184) dan `_enqueueFile` (baris 186–203): Menggunakan antrean `Future<void>?` lazy agar operasi baca/tulis paralel tidak saling balapan dan aman lintas zona tes (`FakeAsync` vs real async).

---

## 3. Bukti Data Persistence (2 Teknik Lokal)

### 3.1 `SharedPreferences` (`lib/services/persistence_service.dart`)
- **Keys (baris 124–131):** `pref_favorite_destination_ids`, `pref_favorites_initialized`, `pref_last_selected_category`, `pref_location_reference_v2`, serta legacy `pref_user_district`, `pref_user_city`, `pref_user_latitude`, `pref_user_longitude`.
- **Verifikasi Write & Commit Write-First:** `_requireBoolWrite` (baris 213–218) memvalidasi hasil `bool` setiap operasi tulis; `AppController.toggleFavorite` (baris 238–258) dan `AppController.setFavorite` (baris 260–284) menunggu commit disk berhasil sebelum mengubah state in-memory (`write-first`), sementara `AppController.setHomeCategory` melakukan rollback ke nilai sebelumnya bila gagal tulis.
- **Empty Favorites Valid:** `loadFavoriteIds` (baris 226–249) hanya melakukan seed awal bila `pref_favorites_initialized` belum `true`; daftar kosong `[]` dipertahankan tanpa re-seed.
- **Location Reference v2 & Legacy Migration:** `loadLocationReference` (baris 344–421) membaca `pref_location_reference_v2` atau memigrasikan key legacy UTS sebagai `manualReference` (bukan GPS), lalu `clearLocationReference` (baris 440–445) + `_removeLocationKeysStrict` (baris 466–478) menghapus key v2 & legacy tanpa resurrect.

### 3.2 File JSON Lokal (`catatan_wisata_lokanusantara.json`)
- **Path & Eliminasi Fallback Produksi:** `getLocalNotesFilePath` (baris 499–502) memakai `_resolveDocumentsDir()` (baris 484–497) dari `path_provider` tanpa fallback ke `Directory.systemTemp` di produksi.
- **Atomic Write:** `_atomicWriteString` / `_atomicWriteBytes` (baris 760–791) menulis ke berkas sementara, memanggil `flush()`, lalu melakukan `rename()` atomik.
- **Migrasi Alias & Proteksi Corrupt:** `_loadAllNotesUnlocked` (baris 510–684) memigrasikan ID legacy `dest-001` -> `dest_01` dan `dest-005` -> `dest_05` secara idempoten dengan membuat backup identik byte (`catatan_wisata_lokanusantara.json.migration_backup.json`), mempertahankan catatan unknown/konflik secara non-destruktif, serta mengembalikan `NotesLoadResult(isCorrupt: true)` tanpa menimpa file bila JSON rusak; pemanggil `readAllNotesFromFile`, `writeNoteToFile`, dan `deleteNoteFromFile` (baris 686–758) melempar `CorruptNotesException` saat berkas corrupt.

---

## 4. Layar UI, Diagnostik & Evidence

| Layar / Komponen | File | Fitur Utama UAS 2.0 |
|---|---|---|
| Beranda | `lib/views/home_page.dart` | Chip lokasi acuan, pencarian penuh, seksi `Terdekat dari acuan Anda` (FR-12, maks 3 item, tanpa auto GPS) |
| Eksplor | `lib/views/category_page.dart` | Header referensi lokasi + `Ubah lokasi`, sort `Terdekat` Haversine, badge jarak non-terpotong pada setiap kartu |
| Detail | `lib/views/detail_page.dart` | Scrim status bar saat scroll, kartu jarak & acuan, `Salin koordinat`, `Buka di Google Maps`, `Petunjuk Arah`, CRUD catatan + retain draft on error |
| Disimpan | `lib/views/saved_page.dart` | Segmen internal `Favorit` \| `Catatan` (FR-11), undo eksplisit `BATAL`, akses catatan non-favorit |
| Akun | `lib/views/profile_page.dart` | Panel Diagnostik (`SharedPreferences` + File JSON + backup + status corrupt), Tentang v2.0.0, Reset terkonfirmasi |
| Picker Lokasi | `lib/widgets/location_picker_sheet.dart` | Ambil GPS perangkat (loading/timeout/denied/Settings/retry), pilih manual Klojen/Batu, hapus lokasi |
| Gambar Resilien | `lib/widgets/destination_image.dart` | Placeholder `Foto tidak tersedia` konsisten saat offline + `imageRetryEpoch` pada pull-to-refresh |

Daftar lengkap 29 screenshot aktual tersedia pada [`docs/evidence/README.md`](evidence/README.md) dan matriks hasil pengujian lengkap pada [`docs/qa_results.md`](qa_results.md).

---

## 5. Ringkasan Hasil Uji

- `dart format --output=none --set-exit-if-changed lib test` -> exit `0` (25 file).
- `flutter analyze --no-fatal-infos` -> exit `0` (0 error, 0 warning; `flutter analyze` default keluar `1` karena 13 `info` `deprecated_member_use` untuk `package:flutter/material.dart` pada Flutter `3.50.3` — non-blocker).
- `flutter test` -> exit `0` (**43/43 passed**: U01–U14, P1 FR-11 & FR-12, guard `refreshAll`/`resetAllData`/`notesCount`/`999.6m`, smoke).
- `flutter build apk --debug` -> exit `0` (`build/app/outputs/flutter-apk/app-debug.apk`, `sha256: fc0708764f58a78c5e81ff5eb7513109925e8e94360d970ad7e460c1c8eceb01`).
- Emulator `emulator-5554` (`sdk_gphone64_x86_64`, Android `17` / API `37`) -> **M01–M20 PASS** (29 screenshot unik, 0 duplikat).

---

## 6. Keterbatasan & Risiko Tersisa

1. **Platform Belum Diuji:** iOS (hanya konfigurasi `Info.plist`), Web, dan Desktop belum diuji di perangkat/simulator target.
2. **Skenario Kegagalan Deterministik:** Timeout GPS 15 detik (M09) dan kegagalan `url_launcher` (M12) diverifikasi secara deterministik melalui fake adapter pada unit test (`U05`, `U06`, `U11`), sementara uji emulator menguji tap ganda busy guard (M09) dan clipboard salin koordinat (M12).
3. **Aset Gambar & Maps Online:** Pemuatan foto destinasi dari URL eksternal dan render Google Maps eksternal memerlukan konektivitas internet; saat offline aplikasi menampilkan fallback `Foto tidak tersedia` namun tetap fungsional penuh untuk katalog, jarak, favorit, dan catatan.
