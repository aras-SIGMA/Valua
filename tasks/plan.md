# Implementation Plan: Valua Beta (Bank Harga Bahan & Cek Harga Pasar)

## Overview
Membangun rilis **Valua v1.1.0-beta** secara **100% offline** di Android (Flutter) dan Windows (Tauri) dengan dua kapabilitas inti yang terverifikasi lewat kontrak bersama Dart/Rust: (1) **Cek Harga Pasar (Kalkulator Balik)** untuk menguji margin riil dari harga jual kompetitor/pasar, dan (2) **Bank Harga Bahan (*Master Bahan*)** dengan *cascade recalculate* serta peringatan margin otomatis saat harga bahan naik—tanpa memecah alur cepat v1.0.0 maupun kompatibilitas backup JSON v1.

## Architecture Decisions
- **Contract-first untuk Cek Harga Pasar:** Rumus kalkulator balik (`netReceived`, `marginPercent`, `warning`) didefinisikan di `contracts/hpp_cases.json` dan diuji identik di `core/rust` dan `core/dart` agar hasil Windows dan Android selalu sama.
- **Master Bahan bersifat opsional (`materialId` nullable pada `CostLine`):** Pengguna baru tetap bisa mengetik baris biaya langsung seperti v1.0.0 (< 2 menit paham), sementara pengguna berulang bisa menautkan baris biaya ke *Master Bahan*.
- **Migrasi Backup JSON v1 -> v2 yang kompatibel ke belakang:** Penyimpanan lokal dan backup JSON v2 (`schemaVersion: "2.0.0"`) menambahkan daftar `materials`, tetapi tetap menerima impor file backup v1 (`schemaVersion: "1.0.0"`) tanpa error.
- **Batasan Keamanan Tetap Dipertahankan:** Semua batas anti-DoS yang sudah terpasang tetap berlaku (`MAX_BACKUP_BYTES = 2 MB`, `MAX_PRODUCTS = 500`, `MAX_COST_LINES = 200`, `MAX_MATERIALS = 500`, `MAX_TEXT_LEN = 120`, validasi finite/overflow di engine inti, *atomic write* di Tauri).

## Dependency Graph
```
contracts/hpp_cases.json (kontrak Cek Harga Pasar)
    ├── core/rust/src/lib.rs  ──▶ apps/windows (UI Cek Harga Pasar)
    └── core/dart/lib/hpp.dart ──▶ apps/android (UI Cek Harga Pasar)

Skema Data Master Bahan + Backup v2 (parallel setelah Checkpoint 1)
    ├── apps/windows (storage + cascade + UI Master Bahan)
    └── apps/android (storage + cascade + UI Master Bahan)

Web Docs & Changelog (src/content.ts, src/App.tsx)
```

## Task List

### Phase 1: Cek Harga Pasar (Kalkulator Balik)
- [x] Task 1: Tambah kontrak dan fungsi `evaluateMarketPrice` di Core Rust & Dart
- [x] Task 2: Tambah mode Cek Harga Pasar di tab Kanal Windows
- [x] Task 3: Tambah mode Cek Harga Pasar di tab Kanal Android

### Checkpoint: Phase 1 (Cek Harga Pasar)
- [x] Semua golden test kontrak Rust & Dart lulus
- [x] Tes Windows (`node --test`, `cargo test`) dan Android (`flutter test`) lulus
- [x] Alur Cek Harga Pasar berjalan end-to-end tanpa merusak mode Target Bersih

### Phase 2: Bank Harga Bahan (*Master Bahan*) & Cascade Recalculate
- [x] Task 4: Tambah model Master Bahan & migrasi storage/backup v1→v2 di Windows
- [x] Task 5: Tambah model Master Bahan & migrasi storage/backup v1→v2 di Android
- [x] Task 6: Bangun UI Master Bahan, tautan di baris biaya, dan cascade alert di Windows
- [x] Task 7: Bangun UI Master Bahan, tautan di baris biaya, dan cascade alert di Android

### Checkpoint: Phase 2 (Master Bahan & Cascade)
- [x] Update 1 harga bahan otomatis menghitung ulang HPP & peringatan merah seluruh produk tertaut
- [x] Impor backup JSON v1.0.0 dan v2.0.0 lulus tanpa merusak data
- [x] Batas keamanan (2 MB, maks 500 produk/bahan) terverifikasi oleh unit test

### Phase 3: Dokumentasi Web & Rilis Beta
- [x] Task 8: Perbarui dokumentasi fitur, cara pakai, FAQ, dan changelog v1.1.0-beta di Web

### Checkpoint: Complete
- [x] Seluruh build (`npm run build`, `cargo test`, `dart test`, `flutter test`, `node --test`) lulus
- [x] Siap review sebelum packaging `.apk` dan `.exe` Beta

## Parallelization Opportunities
- **Aman dikerjakan paralel:** Task 2 (Windows) & Task 3 (Android); Task 4 (Windows) & Task 5 (Android); Task 6 (Windows) & Task 7 (Android).
- **Wajib berurutan:** Task 1 harus selesai sebelum Task 2 & 3; Task 4 sebelum Task 6; Task 5 sebelum Task 7.

## Risks and Mitigations
| Risk | Impact | Mitigation |
|------|--------|------------|
| Migrasi skema JSON v1→v2 merusak data lama user | High | Format v2 tetap membaca array produk v1 dan menginisialisasi `materials: []` secara otomatis; tulis test migrasi eksplisit. |
| UI menjadi terlalu ramai dan melanggar target "< 2 menit paham" | High | Pertahankan alur input default seperti v1.0.0; tautan *Master Bahan* bersifat opsional via tombol ringkas. |
| Inkonsistensi rumus Cek Harga Pasar antara Android & Windows | Med | Kunci semua kasus uji di `contracts/hpp_cases.json` sebelum menyentuh UI. |
| Menghapus item Master Bahan meninggalkan referensi yatim (*dangling `materialId`*) | Med | Terapkan kebijakan *unlink* otomatis (nilai harga terakhir tetap tersimpan pada baris biaya produk). |

## Keputusan Implementasi (dari Open Questions)
1. **Perilaku Hapus Master Bahan:** *Auto-unlink* — menghapus bahan hanya melepas tautannya, sehingga baris biaya di produk yang sudah ada tetap aman dengan harga terakhirnya.
2. **Alur Default Tambah Biaya:** Tetap *Ketik Baru* (seperti v1.0.0) dengan opsi tombol *"Ambil dari Master"* / *"Simpan ke Master"* agar pengguna baru tidak bingung.
