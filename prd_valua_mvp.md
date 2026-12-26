# Product Requirements Document (PRD): Valua — Web Profile & Download Hub

* **Nama Produk:** Valua
* **Tagline:** Hitung HPP & Harga Jual Aman untuk Seluruh UMKM
* **Versi Dokumen:** v2.0 (Arah Baru: Web sebagai Halaman Profil & Download)
* **Tanggal:** 26 Desember 2026
* **Target Rilis:** 24 Januari 2027 (siklus 4 minggu)
* **Status:** Siap Eksekusi Teknis
* **Visual Resmi:** `valua-visual.figcraft` (FigCraft, desktop 1440 + mobile 360), mengikuti design token di `design.md`; pratinjau: `public/preview-desktop.png`, `public/preview-mobile.png`

> **Catatan Perubahan dari v1.1:** Web **tidak lagi** berisi kalkulator, AI Smart Paste, atau penyimpanan produk. Seluruh fungsi kalkulasi berpindah ke aplikasi **Android (`.apk`)** dan **Windows (`.exe`)** karena pelaku UMKM lebih banyak memakai HP dan laptop daripada membuka web app. Website kini berperan sebagai **halaman profil produk, dokumentasi lengkap, dan pusat unduhan resmi** yang dikelola di hosting sendiri.

---

## 1. Executive Summary

### Problem Statement
Pelaku UMKM skala menengah ke bawah di Indonesia—kuliner, konveksi/fashion, kerajinan, reseller toko online, maupun usaha jasa—sering menentukan harga jual secara perkiraan kasar. Biaya operasional kecil, kemasan pengiriman, bahan habis pakai, hingga potongan komisi platform digital (ojol dan marketplace) kerap terlewat, sehingga margin tergerus atau usaha merugi tanpa disadari.

Begitu solusi Valua dihadirkan sebagai aplikasi Android dan Windows, muncul masalah baru: **calon pengguna perlu paham untuk apa aplikasi ini, cara memakainya, dan dari mana mengunduh versi resmi yang aman** tanpa harus menanya ke orang lain atau tersesat di tautan bajakan. Dokumentasi yang tersebar di chat atau caption media sosial tidak cukup untuk menjelaskan alur hitung HPP, konversi satuan, dan simulasi komisi.

### Proposed Solution
Satu **website statis, mobile-first, tanpa login** yang menjadi wajib dan pusat informasi resmi Valua:
1. **Profil produk:** menjelaskan masalah yang dipecahkan, untuk siapa aplikasi ini, dan manfaat nyata per sektor UMKM.
2. **Dokumentasi lengkap:** daftar fungsi, panduan penggunaan langkah demi langkah, contoh perhitungan, glosarium istilah (HPP, margin, komisi, PPN), panduan per sektor, FAQ, kebijakan privasi, disclaimer tarif, dan riwayat versi (changelog).
3. **Pusat download resmi:** tombol unduh **Android (`.apk`)** dan **Windows (`.exe`)** yang disajikan langsung dari **hosting sendiri**, lengkap dengan nomor versi, tanggal rilis, ukuran file, checksum, serta instruksi instalasi dan pembaruan.

Seluruh konten ditulis dalam bahasa Indonesia yang sederhana agar pelaku UMKM tidak kebingungan saat pertama kali membuka halaman.

### Asumsi & Batasan Awal
* Aplikasi Android dan Windows **dibangun dan dirilis di jalur terpisah**; PRD ini mengatur halaman web dan cara ia menyajikan aplikasi tersebut.
* File `.apk` dan `.exe` **belum tersedia** saat penulisan PRD ini. Halaman tetap dibangun penuh dengan status download *placeholder* ("Segera Tersedia") dan dapat diaktifkan begitu file diunggah ke hosting sendiri.
* "Hosting sendiri" berarti file unduhan disimpan dan disajikan langsung pada domain/server milik Valua (folder statis), **bukan** Play Store, GitHub Releases, atau layanan pihak ketiga.
* Konten dokumentasi mengikuti spesifikasi aplikasi inti yang dirangkum di **Bagian 5**. Jika fitur aplikasi berubah, dokumentasi dan metadata download wajib ikut diperbarui.

### Success Criteria (30 Hari Pasca-Rilis)
* **Kejelasan untuk Pengguna Baru:** Minimal 5 pelaku UMKM lintas sektor yang diuji mampu menjawab "Valua itu untuk apa" dan "bagaimana cara pakainya" dalam kurang dari 2 menit tanpa bantuan, dengan skor pemahaman ≥ 90%.
* **Jalur Download yang Aman & Valid:** 100% tombol download mengarah ke file resmi di hosting sendiri dengan versi, ukuran, dan checksum yang cocok; 0 tautan rusak atau mengarah ke pihak ketiga.
* **Aksesibilitas & Performa Mobile:** Skor Lighthouse Mobile Accessibility ≥ 95, Performance ≥ 90, dan bebas *horizontal overflow* pada lebar layar minimum `360px` (mayoritas pengunjung membuka dari HP).
* **Kedalaman Dokumentasi:** Seluruh pertanyaan inti terjawab di halaman (apa, untuk siapa, fungsi, cara pakai, contoh, istilah, instalasi, update, privasi, bantuan), dengan ≤ 3 klik dari halaman awal menuju tombol download maupun panduan cara pakai.
* **Feedback Komunitas:** Mendapatkan minimal 15 tanggapan terstruktur dari komunitas UMKM dalam 14 hari pertama pasca-rilis.

---

## 2. Pengguna & Struktur Informasi

### User Persona (Pembaca Halaman)

| Persona | Profil | Pertanyaan yang Harus Dijawab Halaman | Prioritas |
| :--- | :--- | :--- | :--- |
| **Bu Sari (Kuliner & Katering Rumahan)** | HP Android 6 inci, belanja dicatat di WA/kertas. | "Ini aplikasi apa? Bisa hitung gas, plastik, dan listrik nggak? Gimana cara pakainya di HP?" | Panduan singkat, contoh kuliner, tombol unduh APK + instruksi instalasi Android |
| **Raka (Seller Ojol & Marketplace)** | HP + laptop, jual minuman/aksesoris. | "Kenapa harga di GoFood/Shopee harus lebih mahal? Berapa potongannya?" | Penjelasan simulator komisi multi-platform, glosarium komisi & PPN, contoh perbandingan |
| **Dina (Konveksi, Kerajinan & Jasa)** | Laptop Windows, beli bahan grosir. | "Bisa pecah kain per meter / kancing per lusin ke modal per pcs? Aman nggak file .exe-nya?" | Panduan konversi satuan, contoh konveksi, unduh Windows `.exe` + info versi/checksum |
| **Calon Pengguna Baru / Ragu** | Baru dengar Valua dari komunitas. | "Gratis nggak? Data saya aman? Beda dengan catatan biasa apa?" | Profil singkat, manfaat, kebijakan privasi, disclaimer, FAQ |

### Information Architecture (Urutan Halaman)
1. **Hero & Profil Singkat** — apa itu Valua, untuk siapa, tomboldownload utama, 2 contoh produk siap pakai.
2. **Masalah & Manfaat** — kenapa harga perkiraan berisiko dan apa yang berubah setelah memakai Valua.
3. **Fungsi & Fitur Aplikasi** — daftar kemampuan inti beserta contoh konkret per sektor.
4. **Cara Pakai (Step-by-Step)** — alur dari input modal sampai simpan produk, dengan ilustrasi/screenshot.
5. **Panduan Lanjutan & Glosarium** — konversi satuan, preset komisi, contoh perhitungan lengkap, arti istilah.
6. **FAQ** — pertanyaan yang paling sering muncul (gratis, offline, data, instalasi, tarif).
7. **Download Resmi** — kartu Android & Windows, metadata versi, checksum, instruksi instalasi & update.
8. **Changelog & Privasi** — riwayat versi, kebijakan privasi, disclaimer simulasi tarif.
9. **Bantuan & Kontak** — kanal feedback/komunitas untuk melaporkan bug atau minta fitur.

### User Flow
1. Pengguna membuka URL dari komunitas/WA → langsung melihat **apa itu Valua** dan tombol unduh di layar pertama (tanpa login, tanpa splash panjang).
2. Jika belum yakin, pengguna membaca manfaat, fitur, dan **Cara Pakai** untuk memastikan aplikasi cocok dengan usahanya.
3. Pengguna mencari tombol **Unduh Android** atau **Unduh Windows** → membaca versi/ukuran/checksum → mengunduh file dari hosting sendiri.
4. Pengguna mengikuti **Instruksi Instalasi** (khusus Android: izinkan instalasi dari sumber ini; Windows: izinkan jika muncul peringatan SmartScreen) lalu membuka aplikasi.
5. Jika menemui kendala, pengguna membuka **FAQ / Panduan / Kontak** tanpa perlu mencari di luar situs.

---

## 3. Konten & Fungsionalitas Web

### 3.1 Hero & Profil Singkat
* Menampilkan nama **Valua**, tagline *"Hitung HPP & Harga Jual Aman untuk Seluruh UMKM"*, satu paragraf penjelasan (maksimal 3 kalimat), dan dua tombol utama: **Unduh untuk Android** dan **Unduh untuk Windows**.
* Menyebutkan secara eksplisit: **gratis**, **tanpa akun/login**, **data tersimpan di perangkat sendiri**, dan **bisa dipakai tanpa internet untuk hitung HPP** (kecuali fitur AI opsional).
* Menampilkan 2 contoh produk siap pakai yang menjelaskan alur kerja: *Kopi Susu 1 Liter* (kuliner) dan *Totebag Kanvas Custom* (konveksi).
* **Acceptance Criteria:** dalam ≤ 5 detik pembaca tahu Valua itu aplikasi apa, platform apa saja yang tersedia, dan di mana tombol unduhnya.

### 3.2 Masalah & Manfaat
* Menjelaskan biaya yang sering terlewat: gas/listrik, kemasan & packing, bahan habis pakai, komisi ojol/marketplace, dan biaya tetap per transaksi pada produk harga rendah.
* Menampilkan perbandingan ringkas *"Sebelum vs Setelah pakai Valua"* per sektor (kuliner, fashion/konveksi, toko online, jasa).
* **Acceptance Criteria:** bahasa sederhana, tanpa jargon teknis yang belum dijelaskan di glosarium.

### 3.3 Fungsi & Fitur Aplikasi
Wajib menjelaskan seluruh fungsi inti (rincian teknis di Bagian 5):
* Input bahan baku, kemasan/packing, dan biaya overhead per batch; konversi satuan otomatis lintas keluaran (berat, volume, panjang, jumlah).
* Kalkulasi **HPP per unit / porsi / paket** secara langsung saat angka diubah.
* **Simulator harga jual** membandingkan Jual Langsung (Tunai/QRIS) dengan GoFood, GrabFood, ShopeeFood, Shopee, Tokopedia, TikTok Shop, dan Custom; komisi & biaya tetap dapat diedit, ada opsi PPN 11% atas komisi dan pembulatan harga psikologis.
* **Peringatan margin tipis** otomatis bila sisa uang bersih di bawah HPP + 15%.
* **AI Smart Paste** (opsional, memerlukan internet): tempel catatan belanja bebas → draf tabel biaya yang wajib dikonfirmasi, dengan penanda kuning untuk satuan ambigu; fallback parser lokal saat kuota habis/offline.
* **Manajemen produk lokal:** simpan, duplikat, kategori, salin ringkasan ke WhatsApp, ekspor/impor backup JSON.
* **Acceptance Criteria:** setiap fitur disertai satu contoh penggunaan nyata; fitur yang membutuhkan internet atau kuota AI diberi label jelas.

### 3.4 Cara Pakai (Panduan Utama)
* Alur bernomor 5–6 langkah, satu aksi per langkah, dilengkapi ilustrasi/screenshot aplikasi Android dan/atau tampilan Windows:
  1. Buka aplikasi → pilih produk contoh atau buat produk baru + beri nama & kategori.
  2. Masukkan bahan baku (atau tempel catatan belanja lewat AI Smart Paste lalu periksa draf kuning).
  3. Tambahkan kemasan/packing dan biaya overhead per batch.
  4. Isi jumlah output per batch (unit/porsi/paket) dan target untung → lihat HPP per unit.
  5. Bandingkan harga jual di kanal Jual Langsung vs Ojol/Marketplace; atur komisi bila tarif toko berbeda; perhatikan peringatan margin.
  6. Simpan produk, duplikat untuk menu serupa, salin ringkasan ke WhatsApp, atau ekspor backup JSON.
* Sertakan **contoh perhitungan lengkap** (angka nyata, langkah demi langkah, sampai harga rekomendasi per kanal) agar pengguna bisa mencocokkan hasilnya saat mencoba sendiri.
* **Acceptance Criteria:** penguji UMKM dapat mengikuti panduan tanpa bertanya; setiap istilah yang muncul ditautkan ke glosarium atau dijelaskan inline.

### 3.5 Panduan per Sektor & Glosarium
* **Panduan per sektor** (-tab/akordeon ringkas): Kuliner & minuman, Konveksi/fashion & kerajinan, Reseller & toko online, Usaha jasa lokal — masing-masing berisi contoh item, satuan yang sering dipakai, dan tips menghindari biaya terlewat.
* **Tabel konversi satuan** yang didukung aplikasi:
  * Berat: `kg` ↔ `g` ↔ `ons` (1 ons = 100 g)
  * Volume: `L` ↔ `ml`
  * Panjang: `m` ↔ `cm`
  * Jumlah: `pcs`/`unit`/`porsi`/`lembar` ↔ `lusin` (12) ↔ `kodi` (20) ↔ `gross` (144)
* **Glosarium:** HPP, modal/bahan baku, overhead, kemasan/packing, batch, margin, markup, komisi, biaya tetap, PPN atas komisi, uang bersih diterima, target diterima bersih, `perlu_cek`.
* **Acceptance Criteria:** tidak ada istilah penting yang dipakai di halaman tanpa penjelasan.

### 3.6 FAQ
Minimal 10 pertanyaan yang menjawab keraguan umum, misalnya:
* Apakah Valua gratis? Apakah perlu daftar/akun?
* Apakah bisa dipakai tanpa internet? (Hitung HPP & simulasi: ya; AI Smart Paste: tidak)
* Di mana data produk saya disimpan? Apakah dikirim ke server?
* Kenapa harga di GoFood/Shopee/TikTok Shop lebih tinggi daripada jual langsung?
* Apakah tarif komisi di aplikasi sama persis dengan potongan toko saya? (Tidak; semua persentase bisa diedit)
* Apa arti tanda kuning `perlu_cek` pada hasil AI?
* Bagaimana cara memindahkan produk ke HP/laptop lain? (Ekspor/Impor JSON)
* Bagaimana cara instalasi `.apk` di Android / `.exe` di Windows? Apakah aman?
* Apakah Windows saya bisa menjalankan Valua? (Perlu Windows 10/11 + Microsoft Edge WebView2 yang umumnya sudah terpasang)
* Bagaimana cara memperbarui aplikasi ke versi terbaru?
* Bagaimana cara mencadangkan data agar tidak hilang saat HP diganti atau cache dibersihkan?

### 3.7 Pusat Download Resmi
* Dua kartu utama: **Android (`.apk`)** dan **Windows (`.exe`)**, masing-masing menampilkan:
  * Nama file, nomor versi, tanggal rilis, ukuran file, dan **SHA-256 checksum** (bisa disalin).
  * Status: **Tersedia** (tombol unduh aktif) atau **Segera Tersedia** (tombol nonaktif + keterangan jelas, bukan tautan palsu).
  * Persyaratan minimum (Android versi minimum; Windows 10/11 + arsitektur + WebView2 untuk Tauri).
* **Instruksi instalasi** yang spesifik:
  * Android: unduh `.apk` → buka file → izinkan "Instal aplikasi dari sumber ini" bila diminta → selesai; catatan bahwa ini instalasi langsung dari situs resmi, bukan Play Store.
  * Windows: unduh `.exe` → jalankan → bila muncul peringatan SmartScreen, pilih *More info → Run anyway* hanya jika checksum cocok dengan yang tertera di halaman.
* **Instruksi pembaruan & pencadangan:** unduh versi baru, periksa nomor versi, ekspor backup JSON sebelum uninstall/pindah perangkat.
* **Verifikasi keaslian:** tautkan ke bagian checksum + peringatan untuk tidak mengunduh dari situs/tautan selain domain resmi Valua.
* **Acceptance Criteria:** pengguna tahu persis file apa yang diunduh, versi berapa, ukuran berapa, dan bagaimana memverifikasi serta memasangnya.

### 3.8 Changelog, Privasi & Bantuan
* **Changelog / Riwayat Versi:** tabel per versi (tanggal, fitur baru, perbaikan, perubahan yang perlu diperhatikan) untuk Android dan Windows; selaras dengan manifest download.
* **Kebijakan Privasi (ringkas & jujur):**
  * Data produk & catatan disimpan di perangkat pengguna (lokal), tidak ada akun atau sinkronisasi cloud di MVP.
  * Teks catatan belanja hanya dikirim sementara ke layanan AI saat pengguna memakai AI Smart Paste; **jangan masukkan nama pelanggan, nomor HP, atau nomor rekening**. Tidak disimpan di server Valua.
  * Halaman web tidak melacak isi catatan belanja; analytics opsional bersifat *cookie-free* dan hanya mencatat nama event (mis. `download_apk_click`), tanpa PII.
* **Disclaimer:** perhitungan komisi ojol dan marketplace adalah simulasi berdasarkan preset yang dapat diedit; tarif kemitraan tiap toko/promo dapat berbeda. Hasil AI adalah draf yang wajib dikonfirmasi pengguna.
* **Bantuan & Kontak:** kanal feedback komunitas/email untuk bug, saran fitur, dan laporan tautan download bermasalah.

---

## 4. Spesifikasi File Hosting Sendiri

### Penempatan & Struktur
File rilis disimpan pada direktori unduhan di hosting sendiri (contoh struktur, disesuaikan dengan server yang dipakai):

```text
/downloads/
  manifest.json
  valua-android-v1.0.0.apk
  valua-windows-v1.0.0.exe
```

### Manifest Versi (`downloads/manifest.json`)
Sumber kebenaran tunggal untuk versi, nama file, ukuran, checksum, tanggal rilis, dan status ketersediaan. Halaman web membaca manifest ini saat build atau saat runtime sehingga pembaruan cukup mengganti file + manifest tanpa mengubah kode halaman.

Field minimum per platform:
* `platform`: `"android"` | `"windows"`
* `version`, `releaseDate`, `fileName`, `sizeBytes`, `sha256`, `available` (boolean), `minRequirement`, `releaseNotes`

### Aturan Operasional
* **Nama file memuat nomor versi** agar tidak terjadi bentrok cache saat pembaruan; hindari menimpa file rilis lama tanpa sengaja.
* **Checksum SHA-256 wajib dihitung dari file final** dan ditampilkan di halaman sebelum tombol unduh diaktifkan.
* **Respons HTTP** untuk file unduhan harus mengirim `Content-Disposition: attachment` dan tipe MIME yang tepat (`application/vnd.android.package-archive` untuk `.apk`, `application/vnd.microsoft.portable-executable` atau `application/octet-stream` untuk `.exe`).
* **Status placeholder:** bila `available: false`, tombol ditampilkan nonaktif dengan label *"Segera Tersedia"*; tidak boleh ada tautan ke file yang belum ada.
* **Pemeriksaan berkala:** pastikan setiap rilis baru memperbarui manifest, halaman changelog, dan panduan bila ada perubahan alur atau tampilan aplikasi.

---

## 5. Ringkasan Aplikasi yang Didokumentasikan (Android & Windows)

Bagian ini menjadi dasar akurasi konten web. Implementasi aplikasi itself berada di luar cakupan halaman web ini.

### Tech Stack Aplikasi

| Platform | Stack | Catatan Rilis & Instalasi |
| :--- | :--- | :--- |
| **Android** | **Flutter (Dart)** | Build `.apk` release yang sudah di-*sign*; dipasang langsung dari situs resmi (perlu izin *Install unknown apps*). |
| **Windows** | **Tauri (Rust shell + WebView2 UI)** | Build installer `.exe`; memerlukan Microsoft Edge WebView2 (terpasang bawaan pada Windows 10/11). Perlu dicantumkan di persyaratan minimum & FAQ. |

Kedua stack menghasilkan paket unduhan yang ringan, sehingga **static hosting + `/downloads/` (Bagian 4) sudah mencukupi** untuk MVP tanpa VPS maupun object storage khusus.

### Kontrak Perhitungan Bersama (Golden Test)
Karena logika HPP dan *reverse pricing* diimplementasikan di **dua bahasa yang berbeda** (Dart dan Rust), keduanya wajib diuji terhadap satu set *fixture* JSON yang sama (`contracts/hpp_cases.json`): berisi kasus input (bahan, kemasan, overhead, jumlah output, target untung, preset kanal, toggle PPN 11%, pembulatan) beserta nilai expected output (HPP/unit, harga per kanal, status peringatan margin).

* Tidak dipakai berbagi kode lintas bahasa (FFI/NDK) pada MVP agar toolchain tetap sederhana; yang dibagikan adalah **spesifikasi angka yang terverifikasi**.
* Setiap perubahan rumus, konversi satuan, atau aturan pembulatan wajib memperbarui *fixture* ini **dan** dokumentasi contoh hitung di halaman web dalam satu rilis.
* Target: 100% kasus *fixture* lulus di Flutter maupun di Rust sebelum versi apa pun ditandai `available: true` di `manifest.json`.

### Fungsi Inti
* **HPP per unit:**
  $$\text{HPP per Unit} = \frac{\text{Total Bahan/Modal} + \text{Total Kemasan/Packing} + \text{Biaya Operasional Batch}}{\text{Jumlah Output per Batch}}$$
* **Konversi satuan otomatis** sesuai tabel di Bagian 3.5; menolak input negatif dan jumlah output 0 dengan pesan validasi bahasa Indonesia.
* **Harga jual kanal platform** agar uang bersih minimal setara target penerimaan langsung ($T$):
  * Tanpa PPN atas komisi: $\text{Harga Platform} = \dfrac{T + B_{\text{tetap}}}{1 - k}$
  * Dengan PPN 11% atas komisi: $\text{Harga Platform} = \dfrac{T + (B_{\text{tetap}} \times 1.11)}{1 - (k \times 1.11)}$
  *(di mana $B_{\text{tetap}}$ = biaya tetap per transaksi, $k$ = persentase komisi desimal).*
* **Preset kanal (semuanya dapat diedit):** Jual Langsung/QRIS (0% + Rp0); GoFood (20% + Rp1.000), GrabFood (25%), ShopeeFood (20%); Shopee, Tokopedia, TikTok Shop (masing-masing 8%); Custom (komisi %, biaya tetap Rp, toggle PPN 11% atas komisi).
* **Pembulatan psikologis** ke atas (kelipatan Rp500 atau Rp1.000) dan **peringatan merah** bila sisa uang bersih < HPP + 15%.
* **AI Smart Paste (opsional):** ekstraksi catatan belanja 10–2.000 karakter ke skema JSON tervalidasi (`zod`) dengan kolom `perlu_cek: true` untuk satuan ambigu (`1 ikat`, `1 pak`, `secukupnya`, harga tidak tertulis); fallback *regex* lokal saat HTTP 429 / offline; indikator loading, batas waktu 12 detik, dan cooldown 10 detik.
* **Penyimpanan lokal:** daftar produk, preset komisi, dan preferensi pembulatan di perangkat; kategori (Kuliner, Fashion/Konveksi, Toko Online, Jasa, Lainnya), duplikat, hapus dengan konfirmasi, salin ringkasan, ekspor/impor JSON.
* **Privasi & keamanan:** kunci API AI tidak pernah tertanam di aplikasi; teks pengguna dibungkus delimiter `<catatan_belanja>` dan diperlakukan murni sebagai data; hasil AI selalu berstatus draf.

---

## 6. Non-Goals (Tidak Dibangun di Web MVP)

* **Kalkulator HPP, simulator harga, atau AI parser di browser** — seluruh fungsi hitung ada di aplikasi Android/Windows.
* **Autentikasi, akun, database cloud, atau sinkronisasi antar perangkat** di web maupun aplikasi MVP.
* **Pembukuan, POS/Kasir, manajemen stok, scan foto struk (OCR), payment gateway, dan langganan berbayar.**
* **Distribusi via Play Store, GitHub Releases, atau CDN pihak ketiga** — unduhan resmi hanya dari hosting sendiri.
* **Formulir kontak yang menyimpan data pribadi di server** (gunakan tautan ke kanal komunitas/email publik).

---

## 7. Technical Specifications (Web)

| Komponen | Pilihan | Catatan |
| :--- | :--- | :--- |
| **Frontend** | Vite + React + TypeScript + Tailwind CSS | Build statis murni, tanpa backend/API |
| **Hosting** | Hosting sendiri (server/domain milik Valua) | Melayani HTML/CSS/JS statis + folder `/downloads/` |
| **Sumber Data Rilis** | `downloads/manifest.json` | Dibaca saat build atau runtime; satu sumber kebenaran untuk versi & checksum |
| **Aksesibilitas** | Semantik HTML, kontras WCAG AA, navigasi keyboard, alt teks | Target Lighthouse Mobile Accessibility ≥ 95 |
| **Responsivitas** | Mobile-first, target lebar minimum `360px` | Tombol download mudah dijangkau ibu jari di HP Android |
| **Performa** | Tanpa framework berat tambahan, gambar terkompresi | Target Lighthouse Performance ≥ 90; JS gzipped < 150 KB |
| **SEO Dasar** | `<title>`, meta description, Open Graph, `lang="id"` | Memudahkan pengguna menemukan halaman resmi dari pencarian/WA |
| **Analytics (Opsional)** | Plausible / Vercel Web Analytics (*cookie-free*) | Hanya event nama (mis. `download_apk_click`, `panduan_dibuka`); tanpa PII & tanpa isi catatan |

---

## 8. Risks & Roadmap

### Phased Rollout (27 Des 2026 – 24 Januari 2027)

| Minggu | Fokus | Verifikasi |
| :--- | :--- | :--- |
| **M1 (27 Des – 2 Jan)** | Finalisasi struktur halaman, copy profil & dokumentasi, template UI mobile-first, skema `manifest.json`, struktur folder hosting | Draf seluruh judul/bagian disetujui; kerangka tampil rapi di 360px |
| **M2 (3 – 9 Jan)** | Implementasi seluruh section: hero, manfaat, fitur, cara pakai + contoh hitung, panduan sektor, glosarium, FAQ, changelog, privasi | Seluruh konten terbaca, navigasi & anchor berfungsi, tanpa teks terpotong |
| **M3 (10 – 16 Jan)** | Implementasi pusat download + integrasi `manifest.json`, instruksi instalasi Android/Windows, verifikasi checksum, QA aksesibilitas & performa | Lighthouse ≥ 95 / ≥ 90; uji unduh file nyata (atau perilaku placeholder) lolos |
| **M4 (17 – 24 Jan)** | Uji baca dengan 3–5 pelaku UMKM lintas sektor, perbaikan copy yang membingungkan, deploy ke hosting sendiri, rilis ke komunitas | 5/5 paham cara pakai; semua tautan & metadata valid; MVP live |

### Risiko & Mitigasi

| Risiko | Dampak | Kemungkinan | Mitigasi |
| :--- | :--- | :--- | :--- |
| **Build `.apk`/`.exe` belum siap saat web rilis** | Tombol download tidak bisa dipakai, pengguna kecewa | Tinggi | Tampilkan status *"Segera Tersedia"* + jelaskan jadwal; aktifkan tombol otomatis dari `manifest.json` begitu file & checksum tersedia |
| **Dokumentasi tertinggal dari perubahan aplikasi** | Panduan cara pakai tidak cocok dengan versi terbaru | Sedang | Jadikan perubahan UI/fitur aplikasi sebagai pemicu wajib update panduan, FAQ, changelog, dan manifest dalam satu rilis |
| **Peringatan SmartScreen / "Unknown Sources" membuat pengguna takut** | Pengunduhan dibatalkan | Tinggi | Berikan instruksi langkah demi langkah + cara verifikasi SHA-256 + penegasan bahwa file berasal dari domain resmi Valua |
| **File rilis lama tertinggal & tertukar** | Pengguna mengunduh versi usang | Sedang | Nama file mencantumkan versi, manifest sebagai satu sumber kebenaran, audit berkala isi folder `/downloads/` |
| **Konten terlalu teknis untuk UMKM** | Pengguna tetap bingung meski halaman lengkap | Sedang | Uji baca dengan 5 pelaku UMKM sebelum deploy; gunakan istilah sehari-hari, contoh angka nyata, dan glosarium tertaut |
