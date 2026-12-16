# Implementation Status — LokaNusantara 2.0

```text
CURRENT PHASE: E3 COMPLETE -> Starting E4
BASELINE: 7c014b3c78c4fc2db51eeeb3211c1d32bdac9552 (branch uas/lokanusantara-2.0)
LAST VERIFIED COMMIT/WORKTREE: E3 milestone (about to commit)
COMPLETED FR / AC: FR-01, FR-02, FR-03, FR-04, FR-05, FR-06, FR-07
TESTED (actual command / evidence):
  - dart format lib test -> exit 0
  - flutter analyze -> exit 0 (0 errors/warnings; 11 info deprecated_member_use on flutter/material.dart)
  - flutter test -> exit 0 (34/34 passed: U01–U12 partial, widget smoke)
BLOCKERS:
  - /usr/bin/flutter overlay cache out of sync; using local SDK at /home/nail/projects/UTS_Teory_Game_App/.dart_tool/tooling/flutter/bin/flutter
NEXT ACTION: Execute E4 (DestinationImage offline retry, UX polish, 320dp/1.3x scale checks, pubspec 2.0.0+2, U12/U13/U14 widget flow tests).
P1: NOT STARTED
```

## FR / AC Progress Checklist
- [x] FR-01 / AC-01 (unit): Katalog tunggal 16 ID, pencarian Beranda menyeluruh, filter & sort deterministik
- [x] FR-02 / AC-02 (unit/widget): LocationService (geolocator 14.2.0), permission/service/timeout/error/busy/token
- [x] FR-03 / AC-03 (unit/widget): Model referensi v2, Klojen/Batu manual, lokasi perangkat terakhir + stale >30m, clear lokasi
- [x] FR-04 / AC-04 (unit): DistanceService Haversine (R=6371km), Klojen/Batu fixture exact, Indonesian formatting, Terdekat sort
- [x] FR-05 / AC-05 (unit): MapLauncherService HTTPS search/directions (destination-only), failure handling, clipboard
- [x] FR-06 / AC-06 (unit): SharedPreferences stabil, cek bool, tidak reseed `[]`, reset terarah
- [x] FR-07 / AC-07 (unit): File catatan CRUD, atomic temp+flush+rename, migrasi `dest-001`/`dest-005` + backup, proteksi corrupt
- [ ] FR-08 / AC-08: State & UX lintas layar, offline, responsive (E4)
- [ ] FR-09 / AC-09: Akun, diagnostik akurat, reset terkonfirmasi (E4/E5)
- [ ] FR-10 / AC-10: QA, build, README, release readiness (E5/E6)
- [ ] FR-11 (P1): Segmen Catatan di Disimpan
- [ ] FR-12 (P1): Seksi Terdekat di Beranda
