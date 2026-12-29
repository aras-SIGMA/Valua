# Task Breakdown: Valua Beta (v1.1.0-beta)

Referensi konsep: `docs/ideas/valua-beta-anti-boncos.md`
Referensi rencana: `tasks/plan.md`

---

## Task 1: Tambah kontrak dan fungsi `evaluateMarketPrice` di Core Rust & Dart

**Description:** Menambahkan kasus uji golden test untuk mode Cek Harga Pasar (Kalkulator Balik) di `contracts/hpp_cases.json` lalu mengimplementasikan perhitungan uang bersih diterima, persentase margin riil, dan peringatan margin tipis (`netReceived < hppPerUnit * 1.15`) secara identik di `core/rust` dan `core/dart`.

**Acceptance criteria:**
- [x] `contracts/hpp_cases.json` memiliki minimal 3 kasus valid `marketPriceCases` (tanpa PPN, dengan PPN 11%, dan harga pasar terlalu rendah yang memicu `warning: true`) serta kasus validasi (harga pasar negatif / `NaN` / `> 1e15`).
- [x] `core/rust` dan `core/dart` menghasilkan nilai `netReceived`, `marginPercent`, dan `warning` yang identik (toleransi `1e-6`) serta menolak input non-finite/negatif/overflow.
- [x] Semua kasus kontrak lama v1.0.0 tetap lulus tanpa perubahan perilaku.

**Verification:**
- [x] Tests pass: `cargo test` (di `core/rust`) dan `dart test` (di `core/dart`)
- [x] Manual check: Verifikasi pesan error bahasa Indonesia identik antara Rust dan Dart

**Dependencies:** None

**Files likely touched:**
- `contracts/hpp_cases.json`
- `core/rust/src/lib.rs`
- `core/rust/tests/contract.rs`
- `core/dart/lib/hpp.dart`
- `core/dart/test/hpp_test.dart`

**Estimated scope:** Medium (5 files)

---

## Task 2: Tambah mode Cek Harga Pasar di tab Kanal Windows

**Description:** Mengekspos command Tauri `evaluate_market_price` (atau menyertakan `marketPrice` pada payload) dan menambahkan toggle mode *"Target Untung"* vs *"Cek Harga Pasar"* di tab Kanal aplikasi Windows agar user bisa memasukkan harga jual pasar dan melihat sisa uang bersih, margin %, serta peringatan merah per kanal.

**Acceptance criteria:**
- [x] Tab Kanal menampilkan pilihan mode *"Target Untung"* (default) dan *"Cek Harga Pasar"* dengan input harga jual pasar (Rp).
- [x] Saat harga pasar diubah, setiap kanal langsung menampilkan uang bersih diterima, persentase margin riil, dan status aman/peringatan merah.
- [x] Salin ringkasan teks tetap berfungsi rapi untuk kedua mode.

**Verification:**
- [x] Tests pass: `node --test apps/windows/frontend/app.test.mjs` dan `cargo test` (di `apps/windows/src-tauri`)
- [x] Manual check: Uji input harga pasar di bawah HPP memunculkan peringatan merah tanpa error

**Dependencies:** Task 1

**Files likely touched:**
- `apps/windows/src-tauri/src/lib.rs`
- `apps/windows/frontend/app.js`
- `apps/windows/frontend/styles.css`
- `apps/windows/frontend/app.test.mjs`

**Estimated scope:** Medium (4 files)

---

## Task 3: Tambah mode Cek Harga Pasar di tab Kanal Android

**Description:** Menambahkan toggle mode *"Target Untung"* vs *"Cek Harga Pasar"* di `ChannelsTab` Android dengan pengalaman dan tampilan yang sejajar dengan Windows, tetap responsif pada lebar layar `360px`.

**Acceptance criteria:**
- [x] Tab Kanal Android menyediakan switch/segmented control antara *"Target Untung"* dan *"Cek Harga Pasar"*.
- [x] Input harga pasar menghitung uang bersih, margin %, dan menandai kanal berisiko secara real-time via `HppCalculator`.
- [x] Bebas overflow UI di viewport `360x800` dan nilai tersimpan lokal saat berpindah tab.

**Verification:**
- [x] Tests pass: `flutter test` (di `apps/android`)
- [x] Manual check: Widget test pada viewport `360x800` lulus tanpa exception

**Dependencies:** Task 1

**Files likely touched:**
- `apps/android/lib/models/product.dart`
- `apps/android/lib/screens/channels_tab.dart`
- `apps/android/lib/screens/valua_home.dart`
- `apps/android/test/app_test.dart`

**Estimated scope:** Medium (4 files)

---

## Checkpoint: After Tasks 1-3 (Phase 1)
- [x] Semua tes kontrak Rust & Dart lulus
- [x] Tes Windows dan Android untuk Cek Harga Pasar lulus
- [x] Review singkat dengan pengguna sebelum lanjut ke migrasi data Master Bahan

---

## Task 4: Tambah model Master Bahan & migrasi storage/backup v1→v2 di Windows

**Description:** Menambahkan struktur data `materials` (`id`, `name`, `group`, `unitPrice`, `priceUnit`, `updatedAt`), field opsional `materialId` pada `costLines`, fungsi *cascade recalculate* saat harga bahan berubah, dan dukungan baca/tulis backup JSON v2 (serta backward-compatible impor v1) di Windows.

**Acceptance criteria:**
- [x] `products.json` lama (format array v1) dan file backup `schemaVersion: "1.0.0"` terbaca otomatis tanpa kehilangan produk.
- [x] Backup baru memakai `schemaVersion: "2.0.0"` berisi `products` dan `materials`, dengan batas keamanan (`<= 2 MB`, maks `500` produk, maks `500` bahan).
- [x] Fungsi update harga di `materials` otomatis menyinkronkan `unitPrice` & `priceUnit` seluruh `costLines` tertaut, dan fungsi hapus bahan melakukan *auto-unlink* aman.

**Verification:**
- [x] Tests pass: `cargo test` (di `apps/windows/src-tauri`) dan `node --test apps/windows/frontend/app.test.mjs`
- [x] Manual check: Uji impor file backup v1 dan v2 pada test harness

**Dependencies:** Checkpoint Phase 1

**Files likely touched:**
- `apps/windows/src-tauri/src/lib.rs`
- `apps/windows/frontend/app.js`
- `apps/windows/frontend/app.test.mjs`

**Estimated scope:** Medium (3 files)

---

## Task 5: Tambah model Master Bahan & migrasi storage/backup v1→v2 di Android

**Description:** Menambahkan model `MaterialItem`, field opsional `materialId` pada `CostLine`/produk, penyimpanan lokal `materials` di `ProductStorage`, serta dukungan baca/tulis backup JSON v2 dengan kompatibilitas penuh terhadap backup v1.

**Acceptance criteria:**
- [x] `ProductStorage.load()` dan `parseBackup()` mendukung format v1.0.0 dan v2.0.0 secara mulus.
- [x] Validasi keamanan tetap menolak file `> 2 MB`, produk `> 500`, atau bahan `> 500` dengan `StorageException`.
- [x] Helper *cascade update* dan *auto-unlink* teruji dengan unit test di Dart.

**Verification:**
- [x] Tests pass: `flutter test` (di `apps/android`)
- [x] Manual check: Verifikasi ekspor JSON v2 dapat diimpor ulang dengan hasil identik

**Dependencies:** Checkpoint Phase 1

**Files likely touched:**
- `apps/android/lib/models/product.dart`
- `apps/android/lib/services/storage.dart`
- `apps/android/test/app_test.dart`

**Estimated scope:** Medium (3 files)

---

## Task 6: Bangun UI Master Bahan, tautan di baris biaya, dan cascade alert di Windows

**Description:** Menambahkan tampilan kelola *Master Bahan* di Windows (tambah, edit harga, hapus dengan *auto-unlink*), opsi ringkas *"Ambil dari Master"* / *"Simpan ke Master"* pada baris biaya, serta notifikasi & badge peringatan merah di daftar produk bila kenaikan harga bahan membuat margin produk jebol.

**Acceptance criteria:**
- [x] Pengguna bisa menambah/mengedit harga bahan di daftar *Master Bahan* dan melihat jumlah produk yang terdampak.
- [x] Baris biaya di tab Hitung tetap bisa diketik langsung (default v1.0.0) atau ditautkan ke *Master Bahan*.
- [x] Mengubah harga bahan langsung memperbarui HPP dan memunculkan indikator peringatan pada produk yang marginnya turun di bawah HPP + 15%.

**Verification:**
- [x] Tests pass: `node --test apps/windows/frontend/app.test.mjs`
- [x] Manual check: Uji alur ubah 1 harga bahan memengaruhi 2 produk sekaligus di UI Windows

**Dependencies:** Task 4

**Files likely touched:**
- `apps/windows/frontend/index.html`
- `apps/windows/frontend/app.js`
- `apps/windows/frontend/styles.css`
- `apps/windows/frontend/app.test.mjs`

**Estimated scope:** Medium (4 files)

---

## Task 7: Bangun UI Master Bahan, tautan di baris biaya, dan cascade alert di Android

**Description:** Menambahkan layar/tab kelola *Master Bahan* di Flutter Android, aksi opsional *"Ambil dari Master"* / *"Simpan ke Master"* pada `CalcTab`, serta indikator peringatan merah di daftar produk saat kenaikan harga bahan menggerus margin.

**Acceptance criteria:**
- [x] Pengguna bisa CRUD *Master Bahan* di Android dengan tampilan rapi pada viewport `360x800`.
- [x] Baris biaya di `CalcTab` mendukung ketik langsung maupun pilih dari *Master Bahan* dengan badge penanda tertaut.
- [x] Mengubah harga bahan langsung menghitung ulang HPP semua produk tertaut dan menampilkan badge peringatan di tab Produk.

**Verification:**
- [x] Tests pass: `flutter test` (di `apps/android`)
- [x] Manual check: Widget test end-to-end (tambah bahan -> tautkan ke 2 produk -> naikkan harga -> cek peringatan) lulus

**Dependencies:** Task 5

**Files likely touched:**
- `apps/android/lib/screens/materials_tab.dart`
- `apps/android/lib/screens/calc_tab.dart`
- `apps/android/lib/screens/valua_home.dart`
- `apps/android/test/app_test.dart`

**Estimated scope:** Medium (4 files)

---

## Checkpoint: After Tasks 4-7 (Phase 2)
- [x] Seluruh unit & widget test di Windows dan Android lulus
- [x] Alur Master Bahan + Cascade Recalculate + Backup v1/v2 berjalan konsisten lintas platform
- [x] Review UX bersama pengguna (uji target "< 2 menit paham")

---

## Task 8: Perbarui dokumentasi fitur, cara pakai, FAQ, dan changelog v1.1.0-beta di Web

**Description:** Menyinkronkan konten situs profil & dokumentasi Valua (`src/content.ts`, `src/App.tsx`) agar menjelaskan fitur Beta (*Bank Harga Bahan* & *Cek Harga Pasar*), langkah penggunaan, glosarium istilah baru, FAQ migrasi backup, dan catatan rilis `1.1.0-beta`.

**Acceptance criteria:**
- [x] Bagian Fitur, Cara Pakai, Glosarium, FAQ, dan Changelog di web mencantumkan *Bank Harga Bahan* dan *Cek Harga Pasar* dalam bahasa Indonesia sederhana.
- [x] Build produksi Web (`tsc -b && vite build`) bersih tanpa error atau warning TypeScript.

**Verification:**
- [x] Build succeeds: `npm run build`
- [x] Full suite pass: `node --test apps/windows/frontend/app.test.mjs`, `cargo test` (`core/rust` & `apps/windows/src-tauri`), `dart test` (`core/dart`), `flutter test` (`apps/android`)

**Dependencies:** Checkpoint Phase 2

**Files likely touched:**
- `src/content.ts`
- `src/App.tsx`

**Estimated scope:** Small (2 files)

---

## Checkpoint: Complete
- [x] Semua acceptance criteria di Task 1–8 terpenuhi
- [x] Seluruh test suite lintas platform lulus 100%
- [x] Siap masuk tahap build installer Beta (`.apk` & `.exe`) dan update `public/downloads/manifest.json`
