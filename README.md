# LokaNusantara 2.0 — Wisata & Kuliner Lokal Malang Raya

Aplikasi mobile berbasis **Flutter** untuk menjelajahi 16 destinasi wisata dan kuliner lokal di Malang Raya (Kota Malang, Kabupaten Malang, dan Kota Batu) dengan **Device Capabilities (Foreground GPS & External Google Maps)**, **Asynchronous Programming**, dan **Dual Local Data Persistence** (`SharedPreferences` + JSON File).

Proyek ini merupakan pengembangan **UAS Pemrograman Multiplatform (v2.0.0+2)** yang melanjutkan baseline UTS commit [`7c014b3c`](https://github.com/nailulgh/UTS_Multiplatform_LokaNusantara/tree/7c014b3c78c4fc2db51eeeb3211c1d32bdac9552) dari repositori [nailulgh/UTS_Multiplatform_LokaNusantara](https://github.com/nailulgh/UTS_Multiplatform_LokaNusantara).

---

## Fitur Utama

### Fondasi UTS (Dipertahankan & Diperkeras)
- **Katalog Tunggal 16 Destinasi (`dest_01`–`dest_16`):** Dimuat dari `assets/data/destinations.json` dengan pencarian menyeluruh di Beranda (termasuk item non-populer), filter kategori, dan pengurutan deterministik (`Populer`, `Terdekat`, `Harga`, `Rating ≥ 4,6`).
- **4 Tab Navigasi Utama:** `Beranda`, `Eksplor`, `Disimpan`, dan `Akun` (tanpa penambahan tab baru).
- **Favorit & Undo Eksplisit:** Toggle favorit tersinkronisasi lintas tab melalui `AppController` (`ChangeNotifier` + `AppControllerScope`) serta tombol `BATAL` pada Snackbar hapus favorit di `Disimpan`.
- **Catatan Rencana Kunjungan Lokal:** CRUD catatan perjalanan per destinasi dengan pemilih tanggal, validasi panjang maks 1.000 karakter, konfirmasi hapus, dan retensi draft saat terjadi kegagalan tulis.

### Fitur Baru UAS LokaNusantara 2.0
- **Foreground Device Location (`LocationService`):** Pengambilan koordinat GPS perangkat secara on-demand (tanpa prompt otomatis saat startup dan tanpa pelacakan latar belakang), lengkap dengan penanganan izin ditolak (`denied`), ditolak permanen (`deniedForever` + CTA pengaturan aplikasi), layanan lokasi mati (`serviceDisabled`), timeout 15 detik, dan indikator akurasi (`±m`) serta status `Lokasi perangkat terakhir` / stale > 30 menit.
- **Referensi Lokasi v2 & Fallback Manual:** Mendukung titik acuan default (`Klojen, Kota Malang`: `-7.9826, 112.6308`), manual (`Batu, Kota Batu`: `-7.8712, 112.5273`), koordinat GPS perangkat, serta fitur `Hapus lokasi tersimpan` tanpa menyentuh favorit maupun catatan.
- **Perhitungan Jarak Haversine (`DistanceService`):** Menghitung jarak garis lurus (`R = 6371 km`) dengan format Indonesia (`357 m`, `2,4 km`) dan pengurutan `Terdekat` pada Eksplor serta kartu jarak di Detail.
- **Peluncuran Google Maps Eksternal (`MapLauncherService`):** Membuka Google Maps / browser eksternal via HTTPS (`maps/search` dan `maps/dir`, destination-only tanpa mengirim koordinat pengguna) serta fitur `Salin koordinat` ke clipboard.
- **Segmen Catatan di Disimpan (P1 / FR-11):** Switcher internal `Favorit` | `Catatan` untuk mengakses seluruh destinasi yang memiliki catatan perjalanan, termasuk yang tidak difavoritkan.
- **Seksi Terdekat di Beranda (P1 / FR-12):** Menampilkan maksimal 3 destinasi terdekat dari titik acuan aktif pada landing default Beranda dengan tautan `Lihat di Eksplor` (langsung mengaktifkan urutan `Terdekat`).
- **Diagnostik & Reset Terkonfirmasi:** Tab `Akun` menampilkan status `SharedPreferences`, path/ukuran/jumlah catatan file JSON, status backup migrasi, informasi versi `2.0.0`, serta reset data lokal terarah dengan konfirmasi.

---

## Dependensi Aktual (`pubspec.lock`)

| Paket | Versi (`pubspec.lock`) | Kegunaan |
|---|---|---|
| `geolocator` | `14.2.0` | Akses lokasi perangkat foreground & status izin/layanan |
| `url_launcher` | `6.3.3` | Peluncuran eksternal Google Maps & halaman pengaturan |
| `shared_preferences` | `2.5.6` | Persistensi favorit, kategori terakhir, & lokasi acuan v2 |
| `path_provider` | `2.1.6` | Resolusi direktori dokumen aplikasi untuk file JSON |
| `intl` | `0.19.0` | Pemformatan tanggal/waktu & angka lokal Indonesia |
| `cupertino_icons` | `1.0.9` | Ikon UI |
| `flutter_lints` (dev) | `6.0.0` | Aturan lint Dart/Flutter |

## Lingkungan SDK & Target

- **Flutter:** `3.50.3` (stable)
- **Dart:** `3.14.3` (constraint `sdk: ^3.13.2`)
- **Android:** `minSdk 24`, `targetSdk 36`, AGP `9.1.1`, Gradle `9.3.1`, Kotlin Gradle Plugin `2.4.0` (`android/settings.gradle.kts`)
- **Verifikasi Platform:**
  - **Android:** Diverifikasi pada `emulator-5554` (`sdk_gphone64_x86_64`, Android 17 / API 37).
  - **iOS:** Konfigurasi `Info.plist` (`NSLocationWhenInUseUsageDescription`, `CFBundleDisplayName`) telah disiapkan, **belum diuji di perangkat/simulator iOS**.
  - **Web / Desktop:** **Belum diuji**.

---

## Langkah Menjalankan & Menguji (Fresh Clone)

1. **Clone repositori dan instalasi dependensi:**
   ```bash
   git clone https://github.com/nailulgh/UAS_Multiplatform_LokaNusantara.git
   cd UAS_Multiplatform_LokaNusantara
   flutter pub get
   ```
2. **Format & analisis statis:**
   ```bash
   dart format --output=none --set-exit-if-changed lib test
   flutter analyze --no-fatal-infos
   ```
   *(Catatan: `flutter analyze` default keluar dengan kode `1` pada Flutter `3.50.3` karena 13 catatan `info` `deprecated_member_use` untuk `package:flutter/material.dart` menuju `package:material_ui/material_ui.dart` yang bersifat non-blocker; 0 error dan 0 warning.)*
3. **Jalankan automated tests (43 test cases):**
   ```bash
   flutter test
   ```
4. **Build APK debug & jalankan di Android emulator/device:**
   ```bash
   flutter build apk --debug
   flutter run
   ```

---

## Izin Perangkat, Privasi & Caveat Offline

- **Izin Foreground Saja:** `ACCESS_FINE_LOCATION` dan `ACCESS_COARSE_LOCATION` di `android/app/src/main/AndroidManifest.xml` (serta `NSLocationWhenInUseUsageDescription` di `ios/Runner/Info.plist`). Aplikasi **tidak** meminta izin saat startup dan **tidak** melakukan pelacakan latar belakang.
- **Privasi Eksternal Maps:** Tautan Google Maps hanya menyertakan koordinat destinasi tujuan (`destination=lat,lng` atau `query=lat,lng`), tidak mengirimkan koordinat pengguna ke URL eksternal.
- **Mode Offline & Fallback:** Katalog JSON lokal, perhitungan jarak dari acuan tersimpan, favorit, dan catatan perjalanan tetap bekerja penuh saat offline. Pengambilan gambar jaringan menampilkan placeholder `Foto tidak tersedia` saat offline (dapat dimuat ulang dengan pull-to-refresh saat online). Pengambilan fix GPS baru saat offline bergantung pada ketersediaan penyedia lokasi OS.

---

## Dua Teknik Data Persistence

1. **`SharedPreferences` (`lib/services/persistence_service.dart`):**
   - `pref_favorite_destination_ids`: Daftar ID favorit kanonik (array kosong `[]` valid dan tidak di-reseed).
   - `pref_favorites_initialized`: Penanda seed awal agar tidak menimpa pilihan pengguna.
   - `pref_last_selected_category`: Kategori terakhir pada Beranda.
   - `pref_location_reference_v2`: JSON schema v2 untuk acuan lokasi (`defaultReference` / `manualReference` / `device`), termasuk migrasi otomatis dari key legacy UTS `pref_user_*` sebagai `manualReference`.
2. **Read/Write File JSON (`catatan_wisata_lokanusantara.json`):**
   - Disimpan pada direktori dokumen aplikasi (`getApplicationDocumentsDirectory`) dengan penulisan atomik (`temp` -> `flush` -> `rename`).
   - Migrasi idempoten alias ID legacy UTS (`dest-001` -> `dest_01`, `dest-005` -> `dest_05`) dengan pembuatan backup identik byte (`catatan_wisata_lokanusantara.json.migration_backup.json`) serta proteksi terhadap berkas corrupt (tidak menimpa diam-diam).

---

## Ringkasan Pengujian, Laporan & Evidence

- **Automated Tests:** `43/43 passed` (`dart format` exit `0`, `flutter analyze --no-fatal-infos` exit `0` / default `exit 1` dengan 13 `info` `deprecated_member_use`, `flutter build apk --debug` exit `0`).
- **Emulator QA (M01–M20):** Seluruh 20 skenario diverifikasi pada `emulator-5554` (Android 17 / API 37), termasuk upgrade in-place dari APK baseline UTS `7c014b3c` -> `2.0.0+2` (M17). Skenario kegagalan deterministik (timeout 15s M09 & launch failure M12) diuji via fake adapter pada unit test (`U05`, `U06`, `U11`).
- **Laporan & Dokumentasi:**
  - Laporan UAS PDF: [`docs/LAPORAN_UAS_LokaNusantara_2.0.pdf`](docs/LAPORAN_UAS_LokaNusantara_2.0.pdf) (sumber DOCX: [`docs/LAPORAN_UAS_LokaNusantara_2.0.docx`](docs/LAPORAN_UAS_LokaNusantara_2.0.docx))
  - Matriks QA lengkap: [`docs/qa_results.md`](docs/qa_results.md) dan daftar 29 screenshot aktual pada [`docs/evidence/README.md`](docs/evidence/README.md).

| Beranda Final (M01) | Eksplor & GPS Klojen (M04) | Disimpan & Catatan (P1) | Diagnostik Akun (M18) |
|---|---|---|---|
| ![Beranda](docs/evidence/M01_fresh_home.png) | ![Eksplor](docs/evidence/M04_gps_klojen.png) | ![Disimpan](docs/evidence/P1_saved_notes_segment.png) | ![Akun](docs/evidence/M18_diagnostics.png) |
