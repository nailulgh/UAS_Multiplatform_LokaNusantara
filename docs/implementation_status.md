# Implementation Status — LokaNusantara 2.0

```text
CURRENT PHASE: E4 COMPLETE -> Starting E5
BASELINE: 7c014b3c78c4fc2db51eeeb3211c1d32bdac9552 (branch uas/lokanusantara-2.0)
LAST VERIFIED COMMIT/WORKTREE: E4 milestone (about to commit)
COMPLETED FR / AC: FR-01..FR-09 (code & unit/widget tests complete)
TESTED (actual command / evidence):
  - dart format lib test -> exit 0 (25 files)
  - flutter analyze -> exit 0 (0 errors/warnings; 13 info deprecated_member_use on flutter/material.dart)
  - flutter test -> exit 0 (39/39 passed: U01–U14 & widget smoke)
BLOCKERS:
  - /usr/bin/flutter overlay cache out of sync; using local SDK at /home/nail/projects/UTS_Teory_Game_App/.dart_tool/tooling/flutter/bin/flutter
  - emulator-5554 currently offline; will bring online for E5 M01–M20
NEXT ACTION: Execute E5 (full quality gate, debug APK build + sha256, real emulator M01–M20 + M17 upgrade + screenshots, docs/qa_results.md).
P1: NOT STARTED
```

## FR / AC Progress Checklist
- [x] FR-01 / AC-01 (unit/widget): Katalog tunggal 16 ID, pencarian Beranda menyeluruh, filter & sort deterministik
- [x] FR-02 / AC-02 (unit/widget): LocationService (geolocator 14.2.0), permission/service/timeout/error/busy/token
- [x] FR-03 / AC-03 (unit/widget): Model referensi v2, Klojen/Batu manual, lokasi perangkat terakhir + stale >30m, clear lokasi
- [x] FR-04 / AC-04 (unit): DistanceService Haversine (R=6371km), Klojen/Batu fixture exact, Indonesian formatting, Terdekat sort
- [x] FR-05 / AC-05 (unit): MapLauncherService HTTPS search/directions (destination-only), failure handling, clipboard
- [x] FR-06 / AC-06 (unit/widget): SharedPreferences stabil, cek bool, tidak reseed `[]`, undo eksplisit, reset terarah
- [x] FR-07 / AC-07 (unit/widget): File catatan CRUD, atomic temp+flush+rename, migrasi `dest-001`/`dest-005` + backup, proteksi corrupt, draft error
- [x] FR-08 / AC-08 (widget): DestinationImage offline retry, empty/error states, 320dp x 1.3x text scale tanpa overflow
- [x] FR-09 / AC-09 (code): Akun, diagnostik lengkap, About v2.0.0+2, reset terkonfirmasi dengan partial failure handling
- [ ] FR-10 / AC-10: QA emulator M01–M20, debug APK, README, release readiness (E5/E6)
- [ ] FR-11 (P1): Segmen Catatan di Disimpan
- [ ] FR-12 (P1): Seksi Terdekat di Beranda
