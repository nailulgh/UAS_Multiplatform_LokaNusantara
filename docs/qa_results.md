# QA Results — LokaNusantara 2.0

Dokumen ini mencatat hasil pengujian aktual (automated unit/widget tests & real emulator/device verification) sesuai PRD `PRD_LokaNusantara_2.0_v1.0.md` §11.

## 1. Ringkasan Automated Quality Gate

| Tahap | Perintah | Exit Code | Ringkasan Hasil | Tanggal/Waktu |
|---|---|---|---|---|
| Baseline E0 | `flutter analyze` | 0 | 6 info (`deprecated_member_use` `package:flutter/material.dart`) | 2026-12-16 |
| Baseline E0 | `flutter test` | 0 | 2/2 passed (`test/widget_test.dart`) | 2026-12-16 |

## 2. Unit & Widget Test Matrix (U01–U14)

| ID | Uji / Cakupan | Status | File & Test Case | Catatan |
|---|---|---|---|---|
| U01 | Parse JSON katalog, 16 ID unik, kategori, koordinat valid | NOT RUN | — | Akan diimplementasikan di E1 |
| U02 | Query case-insensitive nonpopuler, filter + sort, no-match | NOT RUN | — | Akan diimplementasikan di E1 |
| U03 | Haversine titik sama, beda, simetri, invalid, format ID | NOT RUN | — | Akan diimplementasikan di E3 |
| U04 | Fixture Klojen/Batu & tie-break ID | NOT RUN | — | Akan diimplementasikan di E3 |
| U05 | LocationService fake: service off, denied, deniedForever, grant, timeout, exception | NOT RUN | — | Akan diimplementasikan di E2 |
| U06 | Controller GPS: double tap, dispose, superseded by manual/reset | NOT RUN | — | Akan diimplementasikan di E2 |
| U07 | Prefs: fresh seed sekali, toggle, `[]` tidak reseed, write failure rollback | NOT RUN | — | Akan diimplementasikan di E1 |
| U08 | Lokasi legacy -> manual, v2, corrupt, clear, no resurrection | NOT RUN | — | Akan diimplementasikan di E1 |
| U09 | File notes CRUD 2 ID, isolasi temp directory | NOT RUN | — | Akan diimplementasikan di E1 |
| U10 | Migrasi `dest-001`/`dest-005`, conflict, unknown, corrupt, atomic fail injection | NOT RUN | — | Akan diimplementasikan di E1 |
| U11 | Maps search/dir URI, invalid coords, launch fail/exception, clipboard | NOT RUN | — | Akan diimplementasikan di E3 |
| U12 | Widget location sheet loading/error/cancel/retry | NOT RUN | — | Akan diimplementasikan di E2/E4 |
| U13 | Widget favorites sinkron lintas tab & detail note error retain draft | NOT RUN | — | Akan diimplementasikan di E4 |
| U14 | Widget small screen 320dp, text scale 1.3x, empty state, image fallback | NOT RUN | — | Akan diimplementasikan di E4 |

## 3. Pengujian Perangkat / Emulator (M01–M20)

| ID | FR/AC | Skenario | Precondition & Langkah | Expected | Actual | Status | Device | Evidence | Commit |
|---|---|---|---|---|---|---|---|---|---|
| M01 | FR-01/03 | Fresh install, 4 tab, 16 destinasi, no initial prompt | — | — | — | NOT RUN | — | — | — |
| M02 | FR-06 | Favorit lintas tab/detail, remove & undo | — | — | — | NOT RUN | — | — | — |
| M03 | FR-07 | CRUD note dest_01 & dest_05 terpisah | — | — | — | NOT RUN | — | — | — |
| M04 | FR-02/04 | GPS granted, OS geo fix Klojen | — | — | — | NOT RUN | — | — | — |
| M05 | FR-02/04 | GPS update ke Batu, ranking berubah | — | — | — | NOT RUN | — | — | — |
| M06 | FR-02 | Permission denied biasa + manual fallback | — | — | — | NOT RUN | — | — | — |
| M07 | FR-02 | Permanent deny / Settings / re-grant | — | — | — | NOT RUN | — | — | — |
| M08 | FR-02 | Location service off/on + retry | — | — | — | NOT RUN | — | — | — |
| M09 | FR-02 | Timeout/error & double-tap busy guard | — | — | — | NOT RUN | — | — | — |
| M10 | FR-02 | Approximate location accuracy label | — | — | — | NOT RUN | — | — | — |
| M11 | FR-05 | External Maps search & directions 2 destinasi | — | — | — | NOT RUN | — | — | — |
| M12 | FR-05 | Launch failure & salin koordinat | — | — | — | NOT RUN | — | — | — |
| M13 | FR-03/06/07 | Force-stop & reopen persistensi | — | — | — | NOT RUN | — | — | — |
| M14 | FR-08 | Cold start offline (airplane/wifi+data off) | — | — | — | NOT RUN | — | — | — |
| M15 | FR-08 | Mutasi offline, force-stop, reconnect & refresh | — | — | — | NOT RUN | — | — | — |
| M16 | FR-03 | Hapus lokasi tersimpan & restart | — | — | — | NOT RUN | — | — | — |
| M17 | FR-06/07 | Upgrade APK UTS 1.0 -> 2.0 tanpa uninstall/clear | — | — | — | NOT RUN | — | — | — |
| M18 | FR-09 | Diagnostics, cancel reset, confirm reset, restart | — | — | — | NOT RUN | — | — | — |
| M19 | FR-08 | Font scale 1.3x, small screen, detail back | — | — | — | NOT RUN | — | — | — |
| M20 | FR-10 | Fresh install final build & smoke | — | — | — | NOT RUN | — | — | — |
