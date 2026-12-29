# Laporan Implementasi Valua Beta (`v1.1.0-beta`)

* **Tanggal:** 29 Desember 2026
* **Status:** Selesai & Terverifikasi (Phase 1 – Phase 3)
* **Referensi Konsep:** `docs/ideas/valua-beta-anti-boncos.md`
* **Referensi Rencana:** `tasks/plan.md`, `tasks/todo.md`

---

## 1. Ringkasan Eksekutif

Rilis **Valua v1.1.0-beta** (*Anti-Boncos*) telah selesai diimplementasikan secara **100% offline** di seluruh ekosistem proyek (**Core Rust**, **Core Dart**, **Windows Tauri**, **Android Flutter**, dan **Web Dokumentasi**) dengan fokus pada dua kapabilitas utama lintas sektor UMKM:

1. **Cek Harga Pasar (Kalkulator Balik):** Membalik alur perhitungan di tab *Kanal* sehingga pelaku UMKM dapat memasukkan harga jual pasar/kompetitor (Rp) dan langsung melihat **uang bersih diterima**, **untung bersih (Rp)**, **margin riil (%)**, serta **peringatan merah** apabila uang bersih berada di bawah ambang aman (`HPP + 15%`) setelah potongan komisi, biaya tetap, dan PPN 11%.
2. **Bank Harga Bahan (*Master Bahan*) & Cascade Recalculate:** Menyediakan tab **Bahan** terpusat dengan penautan opsional (`materialId`) pada baris biaya. Mengubah satu harga bahan otomatis menghitung ulang seluruh produk tertaut dan memunculkan badge **`Margin tipis`** di daftar produk jika margin terdampak. Menghapus item di *Master Bahan* menerapkan kebijakan ***auto-unlink*** sehingga harga terakhir pada produk tetap aman.

---

## 2. Rincian Perubahan per Fase

### Phase 1: Cek Harga Pasar (Kalkulator Balik)
* **Kontrak & Engine Inti:**
  * Menambahkan 3 kasus uji *golden test* (`marketPriceCases`) di `contracts/hpp_cases.json` (harga pasar aman, harga pasar dengan PPN 11% yang merugi, dan harga pasar margin tipis).
  * Mengimplementasikan `evaluate_market_price` (`MarketPriceResult`, `MarketChannelResult`) di `core/rust/src/lib.rs` dan `evaluateMarketPrice` di `core/dart/lib/hpp.dart` lengkap dengan proteksi validasi `<= 0`, `NaN`, `Infinity`, dan batas atas `1e15`.
* **UI Tab Kanal (Windows & Android):**
  * **Windows:** Mengekspos command Tauri `evaluate_market_price` di `apps/windows/src-tauri/src/lib.rs`, menambahkan *mode toggle* (`Target untung` / `Cek harga pasar`), input harga pasar, tampilan untung & margin %, serta dukungan salin ringkasan untuk kedua mode di `apps/windows/frontend/app.js`.
  * **Android:** Menambahkan field `marketPrice` (kompatibel dengan data lama) di `apps/android/lib/models/product.dart`, toggle `ChoiceChip` di `apps/android/lib/screens/channels_tab.dart`, serta manajemen state di `apps/android/lib/screens/valua_home.dart`.

### Phase 2: Bank Harga Bahan (*Master Bahan*) & Migrasi Backup v1 → v2
* **Model Data & Penyimpanan:**
  * Menambahkan field opsional `materialId` pada `CostLine` (`core/dart/lib/hpp.dart`) dan objek `costLines` Windows.
  * Menambahkan penyimpanan terpisah `materials.json` (command `read_materials` & `write_materials` dengan *atomic write* dan batas `<= 2 MB`, maks `500` bahan) di `apps/windows/src-tauri/src/lib.rs` agar 100% kompatibel dengan `products.json` v1.
  * Menambahkan model `MaterialItem` (`apps/android/lib/models/product.dart`), penyimpanan `valua_materials_v1`, helper `applyMaterialUpdate` & `unlinkMaterial`, serta dukungan **Backup JSON `schemaVersion: "2.0.0"`** (tetap menerima impor `1.0.0`) di `apps/android/lib/services/storage.dart` dan `apps/windows/frontend/app.js`.
* **UI Master Bahan & Cascade Alert:**
  * **Windows:** Menambahkan tab **Bahan** di `apps/windows/frontend/index.html`, gaya badge `.badge-danger` & `.badge-master` di `apps/windows/frontend/styles.css`, dialog tambah/ubah/pilih Master Bahan, tombol `Simpan ke Master` / `Ambil dari Master` / `Lepas tautan` pada setiap baris biaya, serta badge `Margin tipis` di daftar produk (`apps/windows/frontend/app.js`).
  * **Android:** Membuat layar baru `apps/android/lib/screens/materials_tab.dart`, menambahkan tombol tautan Master Bahan di `apps/android/lib/screens/calc_tab.dart`, menambahkan tab **Bahan** pada `NavigationBar` serta badge `Margin tipis` di `apps/android/lib/screens/valua_home.dart` (terverifikasi bebas *overflow* pada viewport `360x800`).

### Phase 3: Dokumentasi Web & Changelog
* Memperbarui kartu fitur, langkah cara pakai, glosarium (*Cek Harga Pasar* & *Master Bahan*), FAQ migrasi backup & *auto-unlink*, serta entri changelog **`1.1.0-beta`** pada `src/content.ts` dan `src/App.tsx`.

---

## 3. Hasil Verifikasi Pengujian

Seluruh rangkaian *unit test*, *contract test*, *widget test*, dan *build* produksi lulus 100%:

| Komponen | Perintah Verifikasi | Hasil |
| :--- | :--- | :--- |
| **Core Rust (HPP & Cek Harga Pasar)** | `cargo test` (`core/rust`) | **5/5 lulus** |
| **Windows Tauri Backend** | `cargo test` (`apps/windows/src-tauri`) | **2/2 lulus** |
| **Windows Frontend JS** | `node --test apps/windows/frontend/app.test.mjs` | **14/14 lulus** |
| **Core Dart (HPP & Cek Harga Pasar)** | `dart test` (`core/dart`) | **17/17 lulus** |
| **Android Flutter (Unit & Widget 360x800)** | `flutter test --no-pub` (`apps/android`) | **14/14 lulus** |
| **Web Dokumentasi (Vite + TypeScript)** | `npm run build` | **Build lulus (0 error)** |

---

## 4. Langkah Lanjutan (Pra-Distribusi)

1. **Packaging Binary Beta:** Jalankan *build* rilis `.apk` (`flutter build apk --release` di `apps/android`) dan `.exe` portabel (`cargo build --release --offline` di `apps/windows/src-tauri`) untuk menerbitkan `valua-android-v1.1.0-beta.apk` dan `valua-windows-v1.1.0-beta.exe`. File `1.0.0` tetap dipertahankan sebagai rilis stabil.
2. **Update Manifest & Checksum:** Hitung ulang SHA-256 dan ukuran byte untuk file baru, lalu perbarui `public/downloads/manifest.json` dan fallback versi di `src/App.tsx`.
3. **Uji Komunitas UMKM:** Validasi 3 asumsi utama di `docs/ideas/valua-beta-anti-boncos.md` (waktu paham `< 2 menit`, rasio penggunaan *Master Bahan* pada produk ke-2+, dan frekuensi pemakaian *Cek Harga Pasar*).
