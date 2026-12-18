# Evidence Screenshots Index — LokaNusantara 2.0

Semua tangkapan layar pada direktori ini diambil langsung dari Android Emulator `emulator-5554` (`sdk_gphone64_x86_64`, Android 17 / API 37) menggunakan `adb -s emulator-5554 exec-out screencap -p`. Seluruh 29 berkas PNG terverifikasi unik (`sha256sum`, 0 duplikat).

## Daftar Evidence

| File | Skenario | Keterangan |
|---|---|---|
| `baseline_uts_home.png` | M17 (Pre-upgrade) | Tampilan Beranda APK baseline UTS `1.0.0+1` (`7c014b3c`) sebelum upgrade in-place |
| `M17_upgrade_home.png` | M17 (Post-upgrade) | Beranda final `2.0.0+2` pasca upgrade in-place: `Acuan: Batu, Kota Batu`, badge `Catatan` pada Bromo, & P1 `Terdekat dari acuan Anda` (`Pos Ketan 5 m`) |
| `M17_upgrade_diagnostics.png` | M17 (Post-upgrade) | Dialog `Diagnostik Data Persistence` terbuka pasca-upgrade: `8 ID` favorit, `Acuan: Batu, Kota Batu`, `2 item` catatan (646B), `Backup Migrasi: 1 file` |
| `M01_fresh_home.png` | M01 | Beranda fresh install `2.0.0+2` final (termasuk P1 `Terdekat dari acuan Anda`) tanpa prompt izin GPS otomatis saat startup |
| `M01_eksplor.png` | M01 | Tab Eksplor `2.0.0+2` menampilkan 16 destinasi, acuan default Klojen (`-7.9826, 112.6308`), dan badge jarak `35,8 km` utuh |
| `M01_disimpan.png` | M01 | Tab Disimpan `2.0.0+2` dengan `9 Favorit • 0 Catatan` dan segmen switcher `Favorit (9) \| Catatan (0)` |
| `M01_akun.png` | M01 | Tab Akun pada fresh install |
| `M02_saved_undo.png` | M02 | Hapus favorit di tab Disimpan (`8 Favorit • 0 Catatan`) + Snackbar `BATAL` (Undo eksplisit) |
| `M03_notes_detail.png` | M03 | Catatan perjalanan bersih tersimpan lokal pada halaman Detail `dest_05` (`Coba bakso bakar dan siomay sore hari.`) |
| `M04_gps_permission.png` | M04 | Dialog izin lokasi runtime OS Android 17 (`Precise` / `Approximate`) |
| `M04_gps_klojen.png` | M04 | Eksplor `Terdekat` dengan OS `geo fix` Klojen (`-7.9826, 112.6308`), akurasi `±5 m` |
| `M05_gps_batu.png` | M05 | Eksplor `Terdekat` setelah `geo fix` Batu (`-7.8712, 112.5273`), ranking berubah |
| `M06_denied_fallback.png` | M06 | State izin ditolak pertama kali (`denied`) dengan pesan `Izin lokasi ditolak. Anda tetap dapat menjelajah dengan titik acuan.`, tombol `Coba lagi`, & fallback manual |
| `M07_denied_forever.png` | M07 | State penolakan permanen (`deniedForever` / `USER_FIXED`) dengan CTA `Buka pengaturan` |
| `M08_service_off.png` | M08 | State layanan lokasi perangkat mati (`Layanan lokasi perangkat belum aktif.`) |
| `M10_approximate_location.png` | M10 | Izin `Approximate` (`ACCESS_COARSE_LOCATION`) menampilkan `Akurasi ±2000 m` |
| `M11_maps_search.png` | M11 | Layar Google Maps menampilkan pin koordinat `-7.9424936,112.9530122` (Bromo) dari tombol `Buka di Google Maps` |
| `M11_maps_directions.png` | M11 | Layar Google Maps Directions menampilkan rute aktual `2 hr 45 min (142 km)` ke Gn. Bromo dari tombol `Petunjuk Arah` |
| `M12_copy_coords.png` | M12 | Snackbar konfirmasi salin koordinat ke clipboard |
| `M13_after_force_stop.png` | M13 | Persistensi data setelah `am force-stop`: label `Lokasi perangkat terakhir` & catatan bertahan |
| `M14_offline_catalog.png` | M14 | Cold start offline: katalog 16 tempat & jarak tetap tampil + fallback `Foto tidak tersedia` |
| `M15_online_refresh.png` | M15 | Reconnect Wi-Fi/Data dan pull-to-refresh gambar |
| `M16_clear_location.png` | M16 | Setelah `Hapus lokasi tersimpan` + restart: kembali ke `Acuan: Klojen, Kota Malang` |
| `M18_diagnostics.png` | M18 | Dialog `Diagnostik Data Persistence` terbuka menampilkan SharedPreferences & File JSON (`266 bytes`, `1 item`, full path) |
| `M18_after_reset.png` | M18 | State setelah konfirmasi `Reset Data Penyimpanan Lokal` + restart |
| `M19_font_scale_13.png` | M19 | Pengujian `font_scale 1.3` tanpa error `RenderFlex` overflow |
| `M20_final_smoke.png` | M20 | Smoke test fresh install APK final `2.0.0+2` |
| `P1_home_nearby_section.png` | FR-12 (P1) | Seksi `Terdekat dari acuan Anda` (maks 3 item) di Beranda |
| `P1_saved_notes_segment.png` | FR-11 (P1) | Segmen internal `Favorit` \| `Catatan` di tab Disimpan |
