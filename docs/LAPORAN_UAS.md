<div class="cover-page">
  <p class="cover-kicker">LAPORAN UJIAN AKHIR SEMESTER (UAS)</p>
  <p class="cover-course">MATA KULIAH PEMROGRAMAN MULTIPLATFORM</p>
  <p class="cover-subtitle">(Pengembangan Aplikasi LokaNusantara 2.0 Berbasis Flutter dengan Lokasi Perangkat GPS, Perhitungan Jarak Haversine, Integrasi Google Maps, dan Dual Local Persistence)</p>

  <div class="cover-lecturer">
    <p><strong>Dosen Pengampu:</strong></p>
    <p>A'la Syauqi, M.Kom.</p>
  </div>

  <div class="cover-logo">
    <img src="assets/logo-uin-malang.png" alt="Logo Universitas Islam Negeri Maulana Malik Ibrahim Malang" />
  </div>

  <div class="cover-meta">
    <p>Nama        : Muhammad Nailul Ghufron Majid</p>
    <p>NIM         : 240605110160</p>
    <p>Mata Kuliah : Pemrograman Multiplatform</p>
  </div>

  <div class="cover-inst">
    <p>JURUSAN TEKNIK INFORMATIKA</p>
    <p>FAKULTAS SAINS DAN TEKNOLOGI</p>
    <p>UNIVERSITAS ISLAM NEGERI MAULANA MALIK IBRAHIM MALANG</p>
    <p><strong>GANJIL 2026</strong></p>
  </div>
</div>

---

## BAB I. PENDAHULUAN

### 1.1 Latar Belakang dan Gambaran Aplikasi

**LokaNusantara** adalah aplikasi mobile multiplatform berbasis **Flutter** dan bahasa **Dart** yang dirancang untuk membantu wisatawan domestik, mahasiswa, dan warga Malang Raya (Kota Malang, Kabupaten Malang, dan Kota Batu) dalam menjelajahi 16 destinasi wisata alam, edukasi/budaya, wahana rekreasi, kafe, dan kuliner legendaris lokal secara terstruktur. Pada tahap Ujian Tengah Semester (UTS, baseline *commit* `7c014b3c`), aplikasi telah memiliki katalog lokal berformat JSON, empat tab navigasi utama (*Beranda*, *Eksplor*, *Disimpan*, *Akun*), halaman rincian destinasi (*Detail*), serta penerapan *Asynchronous Programming* dan dua teknik penyimpanan lokal (*SharedPreferences* dan *Read/Write Files* pada berkas `catatan_wisata_lokanusantara.json`).

Evaluasi terhadap versi UTS menunjukkan sejumlah keterbatasan apabila digunakan sebagai pendamping perjalanan nyata di lapangan:

1. **Lokasi Masih Simulasi Statis:** Tombol lokasi pada *Beranda* hanya menukar dua titik acuan *hardcoded* (*Klojen* dan *Batu*) tanpa mengakses layanan GPS perangkat maupun mengelola izin akses lokasi OS.
2. **Perhitungan Jarak Belum Akurat:** Pengurutan *Terdekat* pada *Eksplor* masih menggunakan selisih derajat koordinat Euclidean sederhana dan belum tersinkronisasi melalui satu sumber acuan lintas halaman.
3. **Aksi Peta Eksternal Masih Placeholder:** Tombol *Buka di Google Maps* dan *Petunjuk Arah* pada halaman *Detail* baru menampilkan `SnackBar`, belum meluncurkan aplikasi peta eksternal secara nyata.
4. **Ketahanan Persistence dan Pencarian:** Berkas catatan contoh masih menggunakan alias ID (`dest-001`, `dest-005`) yang tidak selaras dengan ID katalog (`dest_01`, `dest_05`), hasil tulis `SharedPreferences` belum divalidasi ke UI, dan pencarian di *Beranda* hanya menampilkan subset populer/kuliner.

Pengembangan **LokaNusantara 2.0** (`v2.0.0+2`) melanjutkan basis kode UTS tanpa membangun proyek dari nol, dengan mengintegrasikan **kemampuan perangkat nyata (Foreground GPS & Peluncuran Eksternal Google Maps)**, **perhitungan jarak garis lurus Haversine**, serta **pengerasan proses asinkron dan dua teknik penyimpanan lokal** agar aplikasi tetap fungsional baik saat daring maupun luring (*offline*).

### 1.2 Fitur Aplikasi

#### A. Fitur Utama UTS yang Dipertahankan dan Diperkeras (P0)
- **Katalog Tunggal 16 Destinasi & Pencarian Menyeluruh:** Memuat 16 entri kanonik (`dest_01`–`dest_16`) secara asinkron dari `assets/data/destinations.json` dengan validasi ID unik dan koordinat geografis. Pencarian di *Beranda* kini menampilkan seluruh hasil yang cocok termasuk destinasi non-populer, sedangkan *Eksplor* mendukung kombinasi pencarian, filter kategori, dan pengurutan deterministik (*Populer*, *Terdekat*, *Harga*, *Rating ≥ 4,6*).
- **Navigasi 4 Tab & Halaman Detail:** Mempertahankan `BottomNavigationBar` dan `IndexedStack` (4 tab: *Beranda*, *Eksplor*, *Disimpan*, *Akun*) serta rute `/detail` dengan galeri foto, informasi tarif/jam buka/fasilitas, koordinat, favorit, dan catatan lokal.
- **Favorit Sinkron & Undo Eksplisit (`SharedPreferences`):** Toggle favorit pada *Beranda*, *Eksplor*, *Detail*, dan *Disimpan* tersinkronisasi melalui `AppController`. Penghapusan di *Disimpan* menyediakan tombol `BATAL` untuk mengembalikan status secara eksplisit, dan daftar kosong (`[]`) dipertahankan tanpa *re-seed*.
- **Catatan Rencana Kunjungan Lokal (Read & Write Files):** CRUD catatan per destinasi pada berkas `catatan_wisata_lokanusantara.json` lengkap dengan pemilih tanggal (*date picker*), batas 1.000 karakter, konfirmasi hapus, retensi *draft* bila penulisan gagal, serta migrasi otomatis alias ID legacy UTS.

#### B. Fitur Tambahan UAS LokaNusantara 2.0 (P0 & P1)
1. **Akses Lokasi Perangkat Foreground (`LocationService` — P0):** Memperoleh koordinat GPS nyata (`latitude`, `longitude`, `accuracyMeters`, `timestamp`) secara *on-demand* melalui *bottom sheet* `LocationPickerSheet` tanpa meminta izin saat *startup* dan tanpa pelacakan latar belakang. Mendukung penanganan layanan lokasi nonaktif (`serviceDisabled`), penolakan izin sementara (`denied`), penolakan permanen (`deniedForever` + CTA ke pengaturan aplikasi), lokasi perkiraan (*approximate*), batas waktu tunggu 15 detik (`timeout`), serta penjaga ketuk ganda (*busy gate*) dan token generasi.
2. **Referensi Lokasi v2 & Fallback Manual (P0):** Mendukung titik acuan *default* (*Klojen, Kota Malang*: `-7.9826, 112.6308`), manual (*Batu, Kota Batu*: `-7.8712, 112.5273`), lokasi perangkat terakhir (berlabel stale bila usia > 30 menit), serta aksi *Hapus lokasi tersimpan* tanpa menghapus favorit maupun catatan.
3. **Jarak Garis Lurus Haversine (`DistanceService` — P0):** Menghitung jarak dari acuan aktif ke setiap destinasi (`R = 6.371 km`) dengan format lokal Indonesia (`357 m`, `1,0 km`, `35,8 km`) pada kartu *Eksplor*, *Beranda*, dan *Detail*.
4. **Peluncuran Google Maps Eksternal & Salin Koordinat (`MapLauncherService` — P0):** Membuka pin lokasi (`maps/search`) dan petunjuk arah (`maps/dir`, *destination-only* tanpa mengirim lokasi pengguna) via HTTPS `LaunchMode.externalApplication`, serta tombol *Salin koordinat* ke papan klip.
5. **Diagnostik & Reset Terkonfirmasi (`ProfilePage` — P0):** Menampilkan metadata *SharedPreferences*, nama/ukuran/jumlah entri/path berkas JSON, status *backup* migrasi, versi `2.0.0`, serta reset data terarah dengan pelaporan kegagalan parsial.
6. **Segmen Catatan di Disimpan (`FR-11` — P1) & Seksi Terdekat di Beranda (`FR-12` — P1):** Switcher internal *Favorit* | *Catatan* pada tab *Disimpan* untuk mengakses catatan destinasi non-favorit, serta seksi *Terdekat dari acuan Anda* (maksimal 3 destinasi) pada *Beranda* yang terhubung langsung ke pengurutan *Terdekat* di *Eksplor*.

---

## BAB II. PEMBAHASAN

### 2.1 Desain Antarmuka Pengguna (User Interface)

Antarmuka LokaNusantara 2.0 mempertahankan identitas visual Material 3 dari UTS berbasis palet **Emerald Teal** (`#0D9488` / `#0F766E`), **Warm Amber** (`#F59E0B`), latar `#F8FAFC`, dan permukaan putih `#FFFFFF` yang dipusatkan pada `lib/theme/app_colors.dart`. Peningkatan UX mencakup struktur 4 tab yang ringkas, indikator status *loading*/*empty*/*error*, target sentuh aksesibel, serta ketahanan skala teks hingga `1,3×` pada layar sempit `320 dp`.

Berikut adalah tangkapan layar aktual hasil pengujian pada Android Emulator (`emulator-5554`, Android 17 / API 37):

- **Gambar 1.** Perbandingan Beranda Baseline UTS (`1.0.0+1`) vs Beranda Final LokaNusantara `2.0.0+2` (`baseline_uts_home.png` & `M01_fresh_home.png`).
- **Gambar 2.** Tab Eksplor dengan Header Sumber Acuan & Badge Jarak Haversine (`M01_eksplor.png`).
- **Gambar 3.** Dialog Izin Lokasi Runtime Android 17 & Pemilihan Lokasi Acuan (`M04_gps_permission.png`).
- **Gambar 4.** Pengurutan Terdekat Hasil GPS OS di Klojen (`357 m`, `Akurasi ±5 m`) (`M04_gps_klojen.png`).
- **Gambar 5.** Perubahan Peringkat Terdekat Setelah Pembaruan GPS ke Batu (`5 m`) (`M05_gps_batu.png`).
- **Gambar 6.** Penanganan Izin Ditolak Sementara (`denied`) & Fallback Acuan Manual (`M06_denied_fallback.png`).
- **Gambar 7.** Penanganan Penolakan Permanen (`deniedForever` + CTA *Buka pengaturan*) (`M07_denied_forever.png`).
- **Gambar 8.** Penanganan Layanan Lokasi Mati (`serviceDisabled`) & Izin Perkiraan (`±2000 m`) (`M08_service_off.png` & `M10_approximate_location.png`).
- **Gambar 9.** Halaman Detail Destinasi, Catatan Kunjungan Lokal, & Kartu Jarak/Koordinat (`M03_notes_detail.png`).
- **Gambar 10.** Peluncuran Nyata Google Maps Eksternal: Pin Lokasi & Rute Petunjuk Arah (`M11_maps_search.png` & `M11_maps_directions.png`).
- **Gambar 11.** Tab Disimpan: Undo Favorit (`BATAL`) & Segmen Catatan Non-Favorit P1 (`M02_saved_undo.png` & `P1_saved_notes_segment.png`).
- **Gambar 12.** Penanganan Offline (*Placeholder* Gambar) & Uji Skala Font `1,3×` (`M14_offline_catalog.png` & `M19_font_scale_13.png`).
- **Gambar 13.** Uji Upgrade *In-Place* UTS → 2.0 & Dialog Diagnostik Data Persistence (`M17_upgrade_diagnostics.png` & `M18_diagnostics.png`).

### 2.2 Persiapan Project dan Package

Pengembangan UAS dilanjutkan dari repositori UTS (`7c014b3c`) pada branch `uas/lokanusantara-2.0` menggunakan **Flutter 3.50.3** dan **Dart 3.14.3** (`sdk: ^3.13.2`), dengan target Android `minSdk 24`, `targetSdk 36`, Android Gradle Plugin `9.1.1`, Gradle `9.3.1`, dan Kotlin Gradle Plugin `2.4.0`.

#### Struktur Folder dan Berkas Utama

```text
UAS_Multiplatform_LokaNusantara/
├── assets/data/destinations.json          # Sumber tunggal 16 destinasi kanonik
├── android/app/src/main/AndroidManifest.xml
├── ios/Runner/Info.plist                  # Konfigurasi izin iOS (belum diuji di perangkat iOS)
├── lib/
│   ├── main.dart                          # Root widget, ThemeData, dan named routes
│   ├── theme/app_colors.dart              # Token warna Emerald Teal & aksesibilitas
│   ├── controllers/app_controller.dart    # Pemilik state tunggal (ChangeNotifier)
│   ├── models/
│   │   ├── destination_model.dart
│   │   ├── itinerary_note_model.dart
│   │   └── location_reference_model.dart  # Skema acuan lokasi v2 (default/manual/device)
│   ├── services/
│   │   ├── catalog_service.dart           # Loader & validator JSON katalog tunggal
│   │   ├── distance_service.dart          # Perhitungan Haversine & format lokal
│   │   ├── location_service.dart          # Adapter geolocator & status izin/timeout
│   │   ├── map_launcher_service.dart      # URI HTTPS Maps & clipboard
│   │   └── persistence_service.dart       # SharedPreferences + Atomic File JSON + migrasi
│   ├── views/                             # home_page, category_page, detail_page, saved_page, profile_page
│   └── widgets/                           # destination_image, location_picker_sheet, location_reference_header
└── test/                                  # 6 berkas uji (43 test cases U01–U14 & P1)
```

#### Daftar Package yang Digunakan (`pubspec.lock`)

| Paket | Versi | Fungsi dan Alasan Penggunaan |
|---|---|---|
| `geolocator` | `14.2.0` | Mengakses status layanan lokasi OS, meminta izin *foreground* (*when-in-use*), serta mengambil posisi GPS aktual tanpa menambah `permission_handler` terpisah. |
| `url_launcher` | `6.3.3` | Meluncurkan tautan HTTPS Google Maps (`maps/search` & `maps/dir`) secara eksternal (`LaunchMode.externalApplication`) tanpa memerlukan Google Maps SDK API key. |
| `shared_preferences` | `2.5.6` | Teknik persistence 1 untuk menyimpan ID favorit, kategori terakhir Beranda, dan metadata referensi lokasi skema v2. |
| `path_provider` | `2.1.6` | Menentukan direktori dokumen privat aplikasi untuk menyimpan berkas JSON catatan perjalanan. |
| `intl` | `0.19.0` | Memformat tanggal rencana dan stempel waktu pembaruan ke tampilan lokal yang terbaca. |
| `cupertino_icons` | `1.0.9` | Ikon pelengkap komponen UI lintas platform. |
| `flutter_lints` | `6.0.0` | Standar analisis statis kode Dart/Flutter pada `dev_dependencies`. |

#### Konfigurasi Platform Android dan iOS
- **Android (`android/app/src/main/AndroidManifest.xml`):** Mempertahankan `INTERNET`, `ACCESS_FINE_LOCATION`, dan `ACCESS_COARSE_LOCATION` tanpa `ACCESS_BACKGROUND_LOCATION`. Nama aplikasi diperbarui menjadi `LokaNusantara`, serta ditambahkan blok `<queries>` untuk `ACTION_VIEW` skema `https` agar peluncuran URL eksternal kompatibel pada Android 11+ (*package visibility*).
- **iOS (`ios/Runner/Info.plist`):** Ditambahkan `NSLocationWhenInUseUsageDescription` yang menjelaskan penggunaan lokasi untuk menghitung jarak destinasi secara lokal serta `CFBundleDisplayName` (`LokaNusantara`). Catatan: proyek **belum diuji di perangkat/simulator iOS** maupun target Web/Desktop karena pengujian difokuskan pada Android.

### 2.3 Implementasi Device Capabilities

Kemampuan perangkat utama yang diimplementasikan adalah **pengambilan lokasi perangkat GPS secara *foreground*** yang terintegrasi dengan **perhitungan jarak Haversine** serta **peluncuran aplikasi peta Google Maps eksternal**.

1. **Alur Akses GPS & Penanganan Izin (`LocationService`):** Saat pengguna menekan tombol *Gunakan lokasi perangkat* pada `LocationPickerSheet`, aplikasi memeriksa apakah layanan lokasi OS aktif (`isLocationServiceEnabled`). Jika nonaktif, aplikasi mengembalikan status `serviceDisabled` dan menawarkan tombol *Buka pengaturan lokasi*. Jika aktif, `checkPermission()` diperiksa; bila `denied`, `requestPermission()` dipanggil **satu kali** (tidak pernah pada *startup* dan tidak berulang otomatis). Apabila `deniedForever`, UI menampilkan CTA *Buka pengaturan*. Saat izin diberikan (*precise* maupun *approximate*), `getCurrentPosition` dijalankan dengan `timeLimit: 15 detik`, divalidasi koordinatnya (`isFinite` dan rentang geografis sah), lalu diteruskan ke penyimpanan lokal.
2. **Perhitungan Jarak Haversine (`DistanceService`):** Menggunakan formula Haversine dengan jari-jari Bumi `6.371.000 m`, konversi radian, serta *clamping* nilai `a` pada `[0.0, 1.0]`. Koordinat tidak valid mengembalikan `null` dan ditempatkan di urutan terakhir saat diurutkan berdasarkan *Terdekat*.
3. **Integrasi Google Maps Eksternal (`MapLauncherService`):** Menggunakan URL HTTPS universal (`https://www.google.com/maps/search/?api=1&query=lat,lng` dan `https://www.google.com/maps/dir/?api=1&destination=lat,lng`) dengan `LaunchMode.externalApplication`. Hanya koordinat tujuan yang dikirimkan (*destination-only*) demi privasi pengguna. Bila peluncuran mengembalikan `false` atau melempar eksepsi, UI menawarkan aksi langsung *Salin koordinat* ke *clipboard*.

### 2.4 Implementasi Asynchronous Programming

Seluruh operasi I/O katalog, GPS, penyimpanan lokal, dan peluncuran eksternal dijalankan secara asinkron menggunakan `Future`, `async`, dan `await` dengan pengendalian konkurensi sebagai berikut:

1. **Busy Gate & Token Generasi (`AppController.requestDeviceLocation`):** Flag `_isLocationBusy` mencegah permintaan GPS ganda akibat ketukan berulang, sedangkan `_locationGeneration` memastikan bahwa apabila pengguna beralih ke acuan manual, menghapus lokasi, atau melakukan reset saat proses GPS masih berjalan, hasil GPS lama otomatis diabaikan dan tidak menimpa pilihan terbaru.
2. **Preservasi Status Sesi Saat Refresh (`AppController.reloadPersistenceData`):** Saat pengguna menarik halaman ke bawah (*pull-to-refresh*), `locGenBefore` diperiksa kembali setelah operasi baca selesai dan status `isFromCurrentSession` dipertahankan jika titik GPS sesi berjalan belum berubah.
3. **Antrean Serial Penyimpanan (`PersistenceService._enqueuePrefs` & `_enqueueFile`):** Menggunakan rantai `Future<void>?` untuk mengantrekan seluruh pembacaan dan penulisan agar mutasi beruntun (misalnya ketukan favorit atau penyimpanan catatan cepat) tidak saling menimpa (*race condition*).
4. **Proteksi Lifecycle:** Setiap penyelesaian operasi `await` di *controller* memeriksa `_isDisposed`, sementara pada komponen UI selalu memeriksa `mounted` atau `context.mounted` sebelum memperbarui state atau menampilkan `SnackBar`/`Dialog`.

### 2.5 Implementasi Data Persistence

Aplikasi mempertahankan dan mengeraskan kedua teknik *Data Persistence* dari UTS:

1. **Teknik 1 — `SharedPreferences` (`lib/services/persistence_service.dart`):**
   - Menyimpan ID destinasi favorit (`pref_favorite_destination_ids`), penanda inisialisasi awal (`pref_favorites_initialized`, sehingga daftar kosong `[]` tidak di-*reseed*), kategori Beranda terakhir (`pref_last_selected_category`), serta satu objek JSON terpadu `pref_location_reference_v2` (skema versi 2: `defaultReference`, `manualReference`, atau `device` beserta `capturedAt` UTC dan `accuracyMeters`).
   - Saat *upgrade* dari versi UTS, empat kunci lama (`pref_user_district`, `pref_user_city`, `pref_user_latitude`, `pref_user_longitude`) dimigrasikan secara idempoten menjadi `manualReference` (bukan GPS nyata) dan dibersihkan agar tidak bangkit kembali (*no resurrection*).
   - Setiap penulisan memeriksa nilai balik `bool` melalui `_requireBoolWrite`; kegagalan tulis melempar `StorageException` sehingga state UI tidak berubah secara palsu.

2. **Teknik 2 — Read and Write Files (`catatan_wisata_lokanusantara.json`):**
   - Berkas JSON disimpan di direktori dokumen privat aplikasi via `getApplicationDocumentsDirectory()` (tanpa *fallback* ke `Directory.systemTemp` pada mode produksi).
   - **Atomic Write:** Penulisan dilakukan melalui berkas sementara unik, diikuti `flush()`, lalu `rename()` atomik agar berkas asli tetap aman bila terjadi kegagalan I/O di tengah jalan.
   - **Migrasi Alias & Proteksi Corrupt:** Saat memuat berkas lama UTS, kunci `dest-001` (Bromo) dan `dest-005` (Bakso President) dimigrasikan ke `dest_01` dan `dest_05` setelah membuat salinan cadangan identik byte (`catatan_wisata_lokanusantara.json.migration_backup.json`). Bila berkas JSON rusak atau kosong tidak valid, `_loadAllNotesUnlocked` mengembalikan `NotesLoadResult(isCorrupt: true)` tanpa menimpa berkas asli, dan operasi tulis/hapus menolak mutasi dengan `CorruptNotesException`.
   - **Diagnostik & Reset Terkonfirmasi:** Tab *Akun* menyajikan jumlah catatan, ukuran berkas (byte), status integritas, jumlah *backup* migrasi, serta fitur reset terkonfirmasi yang hanya menyentuh kunci milik aplikasi dan menangani kegagalan parsial secara transparan.

### 2.6 Pengujian dan Hasil Implementasi

Pengujian dilakukan melalui dua lapisan: **Automated Quality Gate (43 unit & widget tests)** dan **Pengujian Perangkat pada Android Emulator (`emulator-5554`, Android 17 / API 37)** untuk 20 skenario wajib (`M01`–`M20`).

#### Ringkasan Automated Quality Gate

| Pemeriksaan | Perintah | Exit Code | Hasil Aktual |
|---|---|---:|---|
| Format Check | `dart format --output=none --set-exit-if-changed lib test` | 0 | 25 berkas terformat konsisten (0 perubahan) |
| Static Analysis (Non-Fatal Info) | `flutter analyze --no-fatal-infos` | 0 | 0 error, 0 warning; 13 info `deprecated_member_use` (`package:flutter/material.dart` di Flutter 3.50.3 — non-blocker) |
| Static Analysis (Default) | `flutter analyze` | 1 | Keluar `1` semata akibat 13 info `deprecated_member_use` di atas; 0 error, 0 warning |
| Automated Tests | `flutter test` | 0 | **43/43 passed** (U01–U14, P1 FR-11/FR-12, guard `refreshAll`/`resetAllData`/`notesCount`, smoke) |
| Build APK Debug | `flutter build apk --debug` | 0 | Berhasil (`sha256: fc0708764f58a78c5e81ff5eb7513109925e8e94360d970ad7e460c1c8eceb01`) |

#### Catatan Kejujuran Pengujian & Keterbatasan
- Skenario kegagalan deterministik yang tidak dapat dipicu secara stabil oleh perangkat keras — yaitu **timeout GPS 15 detik (`M09`)** dan **kegagalan `launchUrl` (`M12`)** — diuji secara deterministik menggunakan *fake adapter* pada `flutter test` (`U05`, `U06`, `U11`), sedangkan pada emulator diuji ketukan ganda *busy guard* (`M09`) dan penyalinan koordinat ke *clipboard* (`M12`).
- Target **iOS, Web, dan Desktop** belum diuji secara langsung pada perangkat/simulator target; berkas `ios/Runner/Info.plist` telah disiapkan sebagai konfigurasi dasar.

---

## BAB III. PENUTUP

### 3.1 Kesimpulan

Pengembangan **LokaNusantara 2.0** (`v2.0.0+2`) berhasil melanjutkan aplikasi UTS menjadi pendamping eksplorasi wisata dan kuliner lokal Malang Raya yang sadar lokasi dengan pemenuhan seluruh ketentuan UAS Pemrograman Multiplatform:

1. Seluruh fungsi inti UTS (16 destinasi kanonik, 4 tab navigasi, pencarian, filter/sort, favorit, catatan lokal, dan profil/diagnostik) tetap berjalan optimal serta diperkuat sinkronisasi lintas layar.
2. Kemampuan perangkat mobile berupa akses GPS *foreground* (`geolocator 14.2.0`), penanganan lengkap kondisi izin (*grant*, *denied*, *deniedForever*, *service off*, *approximate*), perhitungan jarak Haversine, dan peluncuran nyata Google Maps (`url_launcher 6.3.3`) berfungsi sesuai rancangan dan teruji pada Android 17.
3. Mekanisme *Asynchronous Programming* (`Future`, `async`/`await`, *busy gate*, token generasi, batas waktu 15 detik, dan antrean tulis serial) mencegah *race condition* serta menjaga responsivitas antarmuka.
4. Kedua teknik *Data Persistence* (`SharedPreferences` skema v2 + berkas JSON dengan *atomic write*, migrasi alias *non-destructive*, dan proteksi berkas rusak) terbukti mempertahankan data saat *force-stop*, *offline*, maupun *upgrade in-place* dari versi UTS.
5. Seluruh pengujian otomatis (**43/43 lulus**), *debug build*, dan **20 skenario pengujian emulator (`M01`–`M20`)** berstatus **PASS** dengan 29 bukti tangkapan layar unik. Kode sumber final dipublikasikan pada repositori baru: [https://github.com/nailulgh/UAS_Multiplatform_LokaNusantara](https://github.com/nailulgh/UAS_Multiplatform_LokaNusantara).

### 3.2 Saran

1. **Integrasi Fitur P2 (Dokumentasi Perjalanan & Peta Tertanam):** Menambahkan fitur foto kamera/galeri pada catatan kunjungan serta pratinjau peta ringan apabila ruang lingkup proyek diperluas pada rilis berikutnya.
2. **Pengujian Lintas Platform & Cache Gambar Lokal:** Melakukan uji verifikasi langsung pada simulator/perangkat iOS dan menambahkan *caching* gambar lokal terkendali agar foto destinasi tetap tampil tanpa koneksi internet.

---

## DAFTAR PUSTAKA

1. Google Flutter Team. (2026). *Flutter Documentation*. Diakses 17 Desember 2026, dari https://docs.flutter.dev/
2. Dart Team. (2026). *Asynchronous Programming: Futures, async, await*. Diakses 17 Desember 2026, dari https://dart.dev/libraries/async/async-await
3. Baseflow. (2026). *geolocator Package (v14.2.0) — Flutter Location Plugin*. Diakses 17 Desember 2026, dari https://pub.dev/packages/geolocator
4. Flutter Team. (2026). *url_launcher Package (v6.3.3)*. Diakses 17 Desember 2026, dari https://pub.dev/packages/url_launcher
5. Flutter Team. (2026). *shared_preferences Package (v2.5.6) & Persist Key-Value Data on Disk*. Diakses 17 Desember 2026, dari https://pub.dev/packages/shared_preferences
6. Flutter Team. (2026). *path_provider Package (v2.1.6) & Read and Write Files*. Diakses 17 Desember 2026, dari https://docs.flutter.dev/cookbook/persistence/reading-writing-files
7. Google Developers. (2026). *Google Maps URLs — Search & Directions Universal Links*. Diakses 17 Desember 2026, dari https://developers.google.com/maps/documentation/urls/get-started
8. Google Material Design. (2026). *Material Design 3 Guidelines & Accessibility*. Diakses 17 Desember 2026, dari https://m3.material.io/
