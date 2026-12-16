# Implementation Status — LokaNusantara 2.0

```text
CURRENT PHASE: E2 COMPLETE -> Starting E3
BASELINE: 7c014b3c78c4fc2db51eeeb3211c1d32bdac9552 (branch uas/lokanusantara-2.0)
LAST VERIFIED COMMIT/WORKTREE: E2 milestone (about to commit)
COMPLETED FR / AC: FR-01, FR-02, FR-03, FR-06, FR-07
TESTED (actual command / evidence):
  - dart format lib test -> exit 0
  - flutter analyze -> exit 0 (0 errors/warnings; 11 info deprecated_member_use on flutter/material.dart)
  - flutter test -> exit 0 (27/27 passed: U01, U02, U05, U06, U07, U08, U09, U10, U12, widget smoke)
BLOCKERS:
  - /usr/bin/flutter overlay cache out of sync; using local SDK at /home/nail/projects/UTS_Teory_Game_App/.dart_tool/tooling/flutter/bin/flutter
  - emulator-5554 rebooting externally; will verify online before E5
NEXT ACTION: Execute E3 (DistanceService Haversine, MapLauncherService, Eksplor/Detail/Saved wiring, U03/U04/U11 tests).
P1: NOT STARTED
```

## FR / AC Progress Checklist
- [x] FR-01 / AC-01 (unit): Katalog tunggal 16 ID, pencarian Beranda menyeluruh, filter & sort deterministik
- [x] FR-02 / AC-02 (unit/widget): LocationService (geolocator 14.2.0), permission/service/timeout/error/busy/token
- [x] FR-03 / AC-03 (unit/widget): Model referensi v2, Klojen/Batu manual, lokasi perangkat terakhir + stale >30m, clear lokasi
- [ ] FR-04 / AC-04: Jarak Haversine & sort Terdekat (E3)
- [ ] FR-05 / AC-05: Google Maps & Petunjuk Arah eksternal + salin koordinat (E3)
- [x] FR-06 / AC-06 (unit): SharedPreferences stabil, cek bool, tidak reseed `[]`, reset terarah
- [x] FR-07 / AC-07 (unit): File catatan CRUD, atomic temp+flush+rename, migrasi `dest-001`/`dest-005` + backup, proteksi corrupt
- [ ] FR-08 / AC-08: State & UX lintas layar, offline, responsive (E4)
- [ ] FR-09 / AC-09: Akun, diagnostik akurat, reset terkonfirmasi (UI diperbarui; verifikasi akhir di E4/E5)
- [ ] FR-10 / AC-10: QA, build, README, release readiness (E5/E6)
- [ ] FR-11 (P1): Segmen Catatan di Disimpan
- [ ] FR-12 (P1): Seksi Terdekat di Beranda
