export interface ChannelPreset {
  name: string
  commission: string
  fee: string
}

export interface Step {
  title: string
  description: string
}

export interface SectorGuide {
  id: string
  label: string
  items: string[]
  units: string
  tip: string
}

export interface GlossaryTerm {
  term: string
  meaning: string
}

export interface FaqItem {
  question: string
  answer: string
}

export interface ChangelogEntry {
  version: string
  date: string
  platforms: string
  changes: string[]
}

export const CHANNEL_PRESETS: ChannelPreset[] = [
  { name: 'Jual Langsung (Tunai / QRIS)', commission: '0%', fee: 'Rp 0' },
  { name: 'GoFood', commission: '20%', fee: 'Rp 1.000' },
  { name: 'GrabFood', commission: '25%', fee: 'Rp 0' },
  { name: 'ShopeeFood', commission: '20%', fee: 'Rp 0' },
  { name: 'Shopee', commission: '8%', fee: 'Rp 0' },
  { name: 'Tokopedia', commission: '8%', fee: 'Rp 0' },
  { name: 'TikTok Shop', commission: '8%', fee: 'Rp 0' },
  { name: 'Custom', commission: 'Bisa diedit', fee: 'Bisa diedit' },
]

export const STEPS: Step[] = [
  {
    title: 'Buka aplikasi & pilih produk',
    description: 'Mulai dari contoh siap pakai seperti Kopi Susu 1 Liter atau Totebag Kanvas Custom, atau buat produk baru lalu beri nama dan kategori.',
  },
  {
    title: 'Masukkan bahan, kemasan & overhead',
    description: 'Tambah baris manual, atau tempel catatan belanja lewat AI Smart Paste lalu koreksi item bertanda kuning. Masukkan juga kemasan/packing dan biaya gas, listrik, atau sewa per batch.',
  },
  {
    title: 'Isi jumlah output per batch',
    description: 'Tulis berapa porsi, unit, atau paket yang dihasilkan dari satu kali produksi. HPP per unit langsung berubah saat angka diubah.',
  },
  {
    title: 'Bandingkan harga per kanal & cek harga pasar',
    description: 'Pilih mode Target Untung untuk melihat harga rekomendasi per kanal, atau mode Cek Harga Pasar untuk menguji sisa uang bersih dan margin riil dari harga jual kompetitor.',
  },
  {
    title: 'Simpan ke Master Bahan & backup',
    description: 'Simpan bahan yang sering dipakai ke Master Bahan agar kenaikan harga otomatis menghitung ulang seluruh produk tertaut, lalu ekspor backup JSON v2 untuk cadangan lintas perangkat.',
  },
]

export const SECTOR_GUIDES: SectorGuide[] = [
  {
    id: 'kuliner',
    label: 'Kuliner & Minuman',
    items: ['Bahan baku (kopi, tepung, daging, sayur)', 'Cup, gelas, sedotan, kantong', 'Gas, listrik, es, air, bumbu habis pakai'],
    units: 'kg, g, ons, L, ml, porsi',
    tip: 'Jangan lupa membagi gas dan listrik ke jumlah porsi dalam satu batch, bukan memasukkan seluruh tagihan bulanan.',
  },
  {
    id: 'konveksi',
    label: 'Konveksi, Fashion & Kerajinan',
    items: ['Kain per meter atau yard', 'Kancing, resleting, benang, label', 'Kertas kemasan, plastik, ongkir packing'],
    units: 'm, cm, pcs, lusin (12), kodi (20), gross (144)',
    tip: 'Beli kain per meter dan benang per lusin? Konversi satuan di aplikasi otomatis memecahnya ke modal per pcs.',
  },
  {
    id: 'reseller',
    label: 'Reseller & Toko Online',
    items: ['Harga beli modal per pcs', 'Karton, bubble wrap, tape', 'Biaya tetap marketplace & komisi tiap kanal'],
    units: 'pcs, unit, paket, lusin',
    tip: 'Selalu bandingkan harga sebelum menaikkan ke Shopee atau TikTok Shop agar potongan komisi tidak menggerus untung.',
  },
  {
    id: 'jasa',
    label: 'Usaha Jasa Lokal',
    items: ['Bahan habis pakai per pesanan', 'Bahan pendukung & perlengkapan', 'Biaya transport atau operasional per job'],
    units: 'pcs, unit, paket, jam',
    tip: 'Masukkan biaya transport per pesanan sebagai overhead batch supaya order kecil tetap menguntungkan.',
  },
]

export const CONVERSIONS = [
  { group: 'Berat', rule: 'kg ↔ g ↔ ons', note: '1 kg = 1.000 g = 10 ons; 1 ons = 100 g' },
  { group: 'Volume', rule: 'L ↔ ml', note: '1 L = 1.000 ml' },
  { group: 'Panjang', rule: 'm ↔ cm', note: '1 m = 100 cm' },
  { group: 'Jumlah', rule: 'pcs / unit / porsi / lembar ↔ lusin ↔ kodi ↔ gross', note: '1 lusin = 12; 1 kodi = 20; 1 gross = 144' },
]

export const GLOSSARY: GlossaryTerm[] = [
  { term: 'HPP (Harga Pokok Penjualan)', meaning: 'Seluruh biaya untuk membuat satu unit/porsi/paket: bahan baku + kemasan + biaya operasional batch, dibagi jumlah output.' },
  { term: 'Modal / Bahan Baku', meaning: 'Barang yang habis dipakai untuk membuat produk, misalnya tepung, kain, atau barang beli grosir.' },
  { term: 'Kemasan / Packing', meaning: 'Cup, kantong, kotak, bubble wrap, dan bahan lain yang ikut keluar bersama produk.' },
  { term: 'Overhead Batch', meaning: 'Biaya operasional untuk satu kali produksi, seperti gas, listrik, air, atau ongkos yang tidak melekat pada satu item.' },
  { term: 'Batch', meaning: 'Satu kali proses produksi dengan jumlah output tertentu, misalnya 10 porsi kopi atau 20 totebag.' },
  { term: 'Margin', meaning: 'Selisih antara uang bersih yang diterima dengan HPP, dinyatakan dalam persen dari harga jual.' },
  { term: 'Markup', meaning: 'Kenaikan harga dari HPP, misalnya HPP Rp 8.500 dijual Rp 12.000 berarti markup Rp 3.500.' },
  { term: 'Komisi', meaning: 'Potongan persentase yang diambil pihak kanal/ojol dari harga jual, misalnya 20% untuk GoFood.' },
  { term: 'Biaya Tetap', meaning: 'Potongan angka tetap per transaksi di luar persentase komisi, misalnya Rp 1.000 per pesanan.' },
  { term: 'PPN atas Komisi', meaning: 'Pajak 11% yang dikenakan atas potongan komisi pada kanal tertentu; bisa diaktifkan di kolom Custom.' },
  { term: 'Uang Bersih Diterima', meaning: 'Harga jual dikurangi komisi, biaya tetap, dan PPN atas komisi. Ini yang benar-benar masuk ke kas kamu.' },
  { term: 'Target Diterima Bersih', meaning: 'Jumlah uang bersih minimal yang ingin kamu terima per unit setelah semua potongan.' },
  { term: 'Cek Harga Pasar (Kalkulator Balik)', meaning: 'Mode simulasi balik di tab Kanal: masukkan harga jual pasar atau kompetitor, lalu Valua langsung menghitung sisa uang bersih, untung bersih, dan persentase margin per kanal.' },
  { term: 'Master Bahan (Bank Harga)', meaning: 'Daftar bahan baku, kemasan, dan overhead terpusat di perangkatmu. Ubah harga satu bahan di sini, maka seluruh produk yang tertaut otomatis menghitung ulang HPP dan menandai margin tipis.' },
  { term: 'perlu_cek', meaning: 'Penanda kuning pada draf AI Smart Paste untuk item yang sifatnya ambigu (misalnya "1 ikat", "secukupnya", atau harga tidak tertulis) dan wajib kamu periksa sendiri.' },
]

export const FAQ: FaqItem[] = [
  {
    question: 'Apakah Valua gratis? Apakah perlu daftar atau akun?',
    answer: 'Gratis, dan tidak perlu daftar atau login. Seluruh fitur inti tersedia tanpa akun karena data disimpan langsung di perangkatmu.',
  },
  {
    question: 'Apakah bisa dipakai tanpa internet?',
    answer: 'Ya untuk hitung HPP, konversi satuan, dan simulasi harga per kanal — semuanya jalan offline. Hanya AI Smart Paste yang memerlukan internet; bila offline atau kuota habis, parser lokal tetap bisa membantu membuat draf.',
  },
  {
    question: 'Di mana data produk saya disimpan? Apakah dikirim ke server?',
    answer: 'Daftar produk, preset komisi, dan preferensi disimpan lokal di HP atau laptopmu. Valua tidak punya akun dan tidak menyinkronkan data ke cloud. Hanya teks catatan belanja yang kamu tempel ke AI Smart Paste yang dikirim sementara ke layanan AI saat tombol itu dipakai.',
  },
  {
    question: 'Kenapa harga di GoFood, Shopee, atau TikTok Shop lebih tinggi daripada jual langsung?',
    answer: 'Karena kanal tersebut memotong komisi persentase dan terkadang biaya tetap per transaksi. Valua menghitung harga supaya uang bersih yang kamu terima tetap sama dengan target, bukan sekadar menambah persentase sembarangan.',
  },
  {
    question: 'Apakah tarif komisi di aplikasi sama persis dengan potongan toko saya?',
    answer: 'Tidak selalu. Preset di aplikasi hanya perkiraan awal yang bisa diedit. Cek tarif terbaru di dashboard tokomu, lalu ubah persentase komisi atau biaya tetap di aplikasi agar sesuai.',
  },
  {
    question: 'Apa arti tanda kuning “perlu_cek” pada hasil AI?',
    answer: 'AI menandai baris yang kurang jelas, misalnya satuan "1 ikat", "1 pak", "secukupnya", atau harga yang tidak tertulis. Draf AI bukan hasil final — kamu wajib mengoreksi baris bertanda kuning sebelum dipakai.',
  },
  {
    question: 'Bagaimana cara memindahkan produk ke HP atau laptop lain?',
    answer: 'Buka menu ekspor pada aplikasi lama untuk menyimpan file backup JSON (v2 sudah menyertakan daftar produk dan Master Bahan), lalu pindahkan file itu dan pilih impor di aplikasi baru. Backup lama v1.0.0 tetap bisa diimpor dengan aman.',
  },
  {
    question: 'Apa yang terjadi pada produk jika item di Master Bahan saya hapus?',
    answer: 'Produkmu tetap aman. Menghapus bahan di Master Bahan otomatis melepas tautan (auto-unlink) pada produk terkait sambil tetap mempertahankan harga terakhir yang sudah tercatat.',
  },
  {
    question: 'Bagaimana cara memasang .apk di Android? Apakah aman?',
    answer: 'Unduh hanya dari situs resmi Valua, buka file .apk, lalu izinkan "Instal aplikasi dari sumber ini" bila diminta Android. Ini instalasi langsung, bukan lewat Play Store. Sebelum memasang, cocokkan checksum SHA-256 di halaman ini dengan hasil pemeriksaan file bila kamu ingin memastikan keasliannya.',
  },
  {
    question: 'Bagaimana cara memasang .exe di Windows? Kenapa muncul SmartScreen?',
    answer: 'Unduh file .exe dari situs resmi lalu jalankan. Karena aplikasi ini didistribusikan langsung tanpa penandatanganan toko aplikasi, Windows SmartScreen bisa muncul. Periksa dulu checksum SHA-256, lalu pilih More info → Run hanya bila cocok. Valua untuk Windows memerlukan Microsoft Edge WebView2 yang umumnya sudah terpasang di Windows 10/11.',
  },
  {
    question: 'Apakah Windows saya bisa menjalankan Valua?',
    answer: 'Bisa bila memakai Windows 10 atau Windows 11 64-bit dengan Microsoft Edge WebView2 terpasang. Bila WebView2 belum ada, Windows akan mengarahkan ke pemasangannya saat aplikasi pertama kali dibuka.',
  },
  {
    question: 'Bagaimana cara memperbarui aplikasi ke versi terbaru?',
    answer: 'Cek nomor versi di bagian Download Resmi. Bila lebih baru dari versi terpasang, ekspor backup JSON dulu, unduh file baru, periksa checksum, lalu pasang. Untuk Android, memasang versi baru di atas versi lama biasanya langsung memperbarui data; untuk Windows, jalankan installer terbaru.',
  },
  {
    question: 'Apa yang harus saya lakukan bila ada biaya yang terlewat?',
    answer: 'Tambahkan baris bahan, kemasan, atau overhead yang kurang di produk yang bersangkutan. HPP per unit dan seluruh harga rekomendasi per kanal akan dihitung ulang otomatis.',
  },
]

export const CHANGELOG: ChangelogEntry[] = [
  {
    version: '1.1.0-beta',
    date: '29 Des 2026',
    platforms: 'Android & Windows (Beta)',
    changes: [
      'Baru: Mode Cek Harga Pasar (Kalkulator Balik) di tab Kanal untuk menguji uang bersih, untung, dan margin riil (%) dari harga jual pasar/kompetitor',
      'Baru: Bank Harga Bahan (Master Bahan) dengan update harga otomatis ke seluruh produk tertaut (cascade recalculate) dan badge peringatan Margin tipis',
      'Dukungan backup JSON v2.0.0 (produk + Master Bahan) dengan kompatibilitas penuh impor backup v1.0.0 serta auto-unlink aman saat bahan dihapus',
      'Hardening keamanan & stabilitas: proteksi anti-crash PPN + komisi >= 100%, batas file impor 2 MB, atomic write di Windows, dan HTTP Security Headers di web',
    ],
  },
  {
    version: '1.0.0',
    date: '27 Des 2026',
    platforms: 'Android & Windows',
    changes: [
      'Hitung HPP per unit/porsi/paket dari bahan, kemasan, dan overhead batch',
      'Konversi satuan otomatis (berat, volume, panjang, jumlah)',
      'Simulasi harga jual 7 kanal + Custom, dengan PPN 11% atas komisi dan pembulatan psikologis',
      'Peringatan margin tipis, penyimpanan lokal, duplikat produk, salin ringkasan, ekspor/impor JSON',
      'AI Smart Paste (opsional) dengan penanda perlu_cek dan pemroses cadangan lokal',
    ],
  },
]
