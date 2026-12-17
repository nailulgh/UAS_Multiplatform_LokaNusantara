# Evidence Screenshots Index — LokaNusantara 2.0

Semua tangkapan layar pada direktori ini diambil langsung dari Android Emulator `emulator-5554` (`sdk_gphone64_x86_64`, Android 17 / API 37) menggunakan `adb -s emulator-5554 exec-out screencap -p`.

## Daftar Evidence

| File | Skenario | Keterangan |
|---|---|---|
| `baseline_uts_home.png` | M17 (Pre-upgrade) | Tampilan Beranda APK baseline UTS `1.0.0+1` (`7c014b3c`) sebelum upgrade in-place |
| `M17_upgrade_home.png` | M17 (Post-upgrade) | Beranda APK `2.0.0+2` setelah upgrade in-place tanpa uninstall/clear data |
| `M17_upgrade_diagnostics.png` | M17 (Post-upgrade) | Diagnostik Akun pasca-upgrade: backup migrasi & catatan termigrasi `dest-001`->`dest_01`, `dest-005`->`dest_05` |
| `M01_fresh_home.png` | M01 | Beranda fresh install `2.0.0+2` tanpa prompt izin GPS otomatis saat startup |
| `M01_eksplor.png` | M01 | Tab Eksplor menampilkan 16 destinasi dan acuan default Klojen (`-7.9826, 112.6308`) |
| `M01_disimpan.png` | M01 | Tab Disimpan dengan 9 favorit awal kanonik |
| `M01_akun.png` | M01 | Tab Akun pada fresh install |
| `M02_saved_undo.png` | M02 | Hapus favorit di tab Disimpan + Snackbar `BATAL` (Undo eksplisit) |
| `M03_notes_detail.png` | M03 | Catatan perjalanan tersimpan lokal pada halaman Detail `dest_05` |
| `M04_gps_permission.png` | M04 | Dialog izin lokasi runtime OS Android 17 (`Precise` / `Approximate`) |
| `M04_gps_klojen.png` | M04 | Eksplor `Terdekat` dengan OS `geo fix` Klojen (`-7.9826, 112.6308`), akurasi `±5 m` |
| `M05_gps_batu.png` | M05 | Eksplor `Terdekat` setelah `geo fix` Batu (`-7.8712, 112.5273`), ranking berubah |
| `M06_denied_fallback.png` | M06 | State izin ditolak dengan opsi fallback acuan manual |
| `M07_denied_forever.png` | M07 | State penolakan permanen (`USER_FIXED`) dengan CTA `Buka pengaturan` |
| `M08_service_off.png` | M08 | State layanan lokasi perangkat mati (`Layanan lokasi perangkat belum aktif.`) |
| `M10_approximate_location.png` | M10 | Izin `Approximate` (`ACCESS_COARSE_LOCATION`) menampilkan `Akurasi ±2000 m` |
| `M11_maps_search.png` | M11 | Peluncuran eksternal `com.google.android.apps.maps` dari tombol `Buka di Google Maps` |
| `M11_maps_directions.png` | M11 | Peluncuran eksternal `com.google.android.apps.maps` dari tombol `Petunjuk Arah` |
| `M12_copy_coords.png` | M12 | Snackbar konfirmasi salin koordinat ke clipboard |
| `M13_after_force_stop.png` | M13 | Persistensi data setelah `am force-stop`: label `Lokasi perangkat terakhir` & catatan bertahan |
| `M14_offline_catalog.png` | M14 | Cold start offline: katalog 16 tempat & jarak tetap tampil + fallback `Foto tidak tersedia` |
| `M15_online_refresh.png` | M15 | Reconnect Wi-Fi/Data dan pull-to-refresh gambar |
| `M16_clear_location.png` | M16 | Setelah `Hapus lokasi tersimpan` + restart: kembali ke `Acuan: Klojen, Kota Malang` |
| `M18_diagnostics.png` | M18 | Panel Diagnostik Data Persistence & Tentang Aplikasi `2.0.0` di tab Akun |
| `M18_after_reset.png` | M18 | State setelah konfirmasi `Reset Data Penyimpanan Lokal` + restart |
| `M19_font_scale_13.png` | M19 | Pengujian `font_scale 1.3` tanpa error `RenderFlex` overflow |
| `M20_final_smoke.png` | M20 | Smoke test fresh install APK final `2.0.0+2` |
| `P1_home_nearby_section.png` | FR-12 (P1) | Seksi `Terdekat dari acuan Anda` (maks 3 item) di Beranda |
| `P1_saved_notes_segment.png` | FR-11 (P1) | Segmen internal `Favorit` \| `Catatan` di tab Disimpan |
