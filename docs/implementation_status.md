# Implementation Status — LokaNusantara 2.0

```text
CURRENT PHASE: E6 COMPLETE (POST-AUDIT HARDENING & FINAL EVIDENCE)
BASELINE: 7c014b3c78c4fc2db51eeeb3211c1d32bdac9552 (UTS origin/main)
TARGET REPO: https://github.com/nailulgh/UAS_Multiplatform_LokaNusantara (branches: main, uas/lokanusantara-2.0)
COMPLETED FR / AC: FR-01..FR-10 (P0) & FR-11..FR-12 (P1) — technical gates PASS
TESTED (actual command / evidence):
  - dart format --output=none --set-exit-if-changed lib test -> exit 0 (25 files)
  - flutter analyze --no-fatal-infos -> exit 0 (0 errors, 0 warnings)
  - flutter analyze -> exit 1 (0 errors, 0 warnings; 13 info deprecated_member_use on package:flutter/material.dart in Flutter 3.50.3 — non-blocker)
  - flutter test -> exit 0 (43/43 passed: U01–U14, P1 FR-11/FR-12, refreshAll/reset/notesCount/999.6m, smoke)
  - flutter build apk --debug -> exit 0 (sha256: fc0708764f58a78c5e81ff5eb7513109925e8e94360d970ad7e460c1c8eceb01)
  - Emulator M01–M20 (emulator-5554, Android 17 / API 37) -> PASS (29 unique screenshots in docs/evidence/, 0 duplicate hashes)
  - Academic Report -> docs/LAPORAN_UAS_LokaNusantara_2.0.docx & docs/LAPORAN_UAS_LokaNusantara_2.0.pdf generated & visually verified
NEXT ACTION: Publish to UAS GitHub repo, update UTS README link, and user uploads PDF to Google Drive (Anyone with the link - Viewer).
P1: IMPLEMENTED & VERIFIED (FR-11 SavedPage Catatan segment; FR-12 HomePage Nearby section)
```

## FR / AC Progress Checklist
- [x] FR-01 / AC-01: Katalog tunggal 16 ID, pencarian Beranda menyeluruh, filter & sort deterministik
- [x] FR-02 / AC-02: LocationService (`geolocator` 14.2.0), permission/service/timeout/error/busy/token
- [x] FR-03 / AC-03: Model referensi v2, Klojen/Batu manual, lokasi perangkat terakhir + stale >30m, clear lokasi, preservasi label sesi saat `refreshAll()`
- [x] FR-04 / AC-04: DistanceService Haversine (`R=6371 km`), Klojen/Batu fixture exact, Indonesian formatting (`999.6 m -> 1,0 km`), `Terdekat` sort, badge jarak non-terpotong di Eksplor
- [x] FR-05 / AC-05: MapLauncherService HTTPS search/directions (destination-only), failure handling, clipboard
- [x] FR-06 / AC-06: SharedPreferences stabil, cek bool, tidak reseed `[]`, undo eksplisit, reset terarah + re-entrancy guard
- [x] FR-07 / AC-07: File catatan CRUD, atomic temp+flush+rename, migrasi `dest-001`/`dest-005` + backup, proteksi corrupt, draft error
- [x] FR-08 / AC-08: DestinationImage offline retry, empty/error states, 320dp x 1.3x text scale tanpa overflow, scrim status bar Detail
- [x] FR-09 / AC-09: Akun, diagnostik lengkap, About v2.0.0, reset terkonfirmasi dengan partial failure handling, konsistensi `notesCount` kanonik
- [x] FR-10 / AC-10 (Teknis): QA unit/widget (43/43), emulator M01–M20 (29 screenshot unik terverifikasi), debug APK, README, laporan DOCX & PDF
- [x] FR-11 (P1): Segmen `Favorit` | `Catatan` di Disimpan
- [x] FR-12 (P1): Seksi `Terdekat dari acuan Anda` di Beranda + link ke Eksplor `Terdekat`
