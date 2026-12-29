# Valua Beta: Bank Harga Bahan & Cek Harga Pasar (Anti-Boncos)

## Problem Statement
Bagaimana kita membantu pelaku UMKM lintas sektor menjaga margin seluruh produknya tetap aman saat harga bahan baku naik-turun dan harga jual ditekan pasar, tanpa harus mengedit ulang puluhan produk satu per satu?

## Recommended Direction
Valua Beta berfokus pada **Opsi B: Bank Harga Bahan (*Master Bahan*) + Kalkulator Balik (*Cek Harga Pasar*)** secara **100% offline** di Android & Windows. Alih-alih menambah fitur server yang berisiko memperlambat *onboarding*, kekuatan utama Valua dipertajam di sisi *data reuse* dan evaluasi margin instan.

Pengguna cukup memperbarui harga satu bahan (misalnya gula pasir, kain kanvas, atau kardus packing) di satu tempat, lalu seluruh produk yang terhubung otomatis menghitung ulang HPP-nya. Dikombinasikan dengan mode *Cek Harga Pasar* di tab Kanal, pengguna langsung melihat produk mana yang marginnya tergerus di bawah ambang aman (+15%) dan harus segera disesuaikan harganya.

## Key Assumptions to Validate
- [ ] **Asumsi Kecepatan Paham (< 2 menit):** Pengguna baru tidak bingung membedakan input bahan langsung vs mengambil dari *Master Bahan*. *Cara uji:* Uji coba 5 UMKM baru (tanpa panduan) untuk membuat 2 produk yang berbagi 1 bahan yang sama.
- [ ] **Asumsi Nilai Nyata (*Painkiller*):** UMKM merasa terbantu dengan update harga bahan massal dibanding mengedit manual per produk. *Cara uji:* Pantau rasio penggunaan fitur *Master Bahan* pada produk ke-2 dan seterusnya di komunitas Beta.
- [ ] **Asumsi Harga Pasar:** UMKM lebih sering mencocokkan modal dengan harga jual yang sudah ada di pasar daripada menentukan target untung dari nol. *Cara uji:* Bandingkan seberapa sering tab/mode *Cek Harga Pasar* dipakai dibanding mode target bersih.

## MVP Scope
**Yang Masuk (In):**
- **Master Bahan Lokal (Opsional saat input):** Pengguna tetap bisa mengetik baris biaya seperti v1.0.0 agar tidak menghambat pemula, atau menautkan baris biaya ke *Master Bahan* (dengan opsi "Simpan ke Master Bahan").
- **Cascade Recalculate & Margin Alert:** Mengubah harga satuan di *Master Bahan* otomatis menghitung ulang HPP seluruh produk tertaut dan memunculkan indikator peringatan merah di daftar produk jika ada margin yang jebol.
- **Mode Cek Harga Pasar (Kalkulator Balik):** Di tab Kanal (`core/dart` & `core/rust`), pengguna bisa memasukkan *Harga Jual Pasar* (Rp) untuk melihat *Uang Bersih Diterima* dan *Margin (%)* riil setelah dipotong komisi + PPN 11%.
- **Kompatibilitas Backup JSON (v1 -> v2):** Migrasi mulus di `storage.dart` & `app.js` agar data produk v1.0.0 tetap terbaca aman tanpa rusak.

**Yang Keluar (Out):**
- AI Smart Paste Cloud & foto struk (tetap memakai `PasteParser` lokal offline).
- Sync multi-perangkat via backend (tetap memakai Ekspor/Impor JSON).

## Not Doing (and Why)
- **Wajib isi Master Bahan sebelum buat produk** — akan menghancurkan target paham < 2 menit bagi pengguna baru yang hanya ingin hitung 1 produk cepat.
- **Simulator Diskon, Voucher & Bundling Kompleks** — menumpuk terlalu banyak kontrol di tab Kanal sebelum validasi inti Master Bahan & Cek Harga Pasar selesai.
- **Backend / Akun / Cloud Sync** — menambah biaya server, kompleksitas autentikasi, dan permukaan serangan DDoS/EDoS yang tidak sebanding di tahap validasi Beta.
- **Kartu Share Gambar (PNG Generator)** — tetap memakai salin ringkasan teks WhatsApp yang sudah ada.

## Open Questions (Keputusan Implementasi Beta)
1. **Perilaku Hapus di Master Bahan:** Sudah diputuskan ***auto-unlink*** — menghapus bahan melepas tautan pada produk terkait dan mempertahankan harga terakhir di baris biaya.
2. **Alur Default Input:** Sudah diputuskan tetap ***Ketik Baru*** seperti v1.0.0, dengan tombol ringkas *"Ambil dari Master"* / *"Simpan ke Master"* agar pengguna baru tidak bingung.
