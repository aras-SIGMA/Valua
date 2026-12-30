import { useEffect, useState, type CSSProperties } from 'react'
import {
  CHANGELOG,
  CHANNEL_PRESETS,
  CONVERSIONS,
  FAQ,
  GLOSSARY,
  SECTOR_GUIDES,
  STEPS,
} from './content'
import logoMark from './assets/brand/logo-mark.svg'
import mascot from './assets/brand/mascot.svg'

interface ManifestPlatform {
  platform: 'android' | 'windows'
  version: string
  releaseDate: string
  fileName: string
  sizeBytes: number
  sha256: string
  available: boolean
  minRequirement: string
  releaseNotes: string
}

interface Manifest {
  version: string
  releaseDate: string
  notice: string
  platforms: ManifestPlatform[]
}

const INITIAL_MANIFEST: Manifest = {
  version: '1.1.0-beta',
  releaseDate: '2026-12-29',
  notice: 'Memuat status rilis terbaru…',
  platforms: [],
}

const NAV_LINKS = [
  { href: '#fitur', label: 'Fitur' },
  { href: '#cara-pakai', label: 'Cara Pakai' },
  { href: '#dokumentasi', label: 'Dokumentasi' },
  { href: '#download', label: 'Download' },
]

function formatSize(bytes: number): string {
  if (bytes <= 0) return 'Ukuran belum tersedia'
  return `${(bytes / (1024 * 1024)).toFixed(1).replace('.', ',')} MB`
}

function BrandMark() {
  return (
    <span className="brand-mark" aria-hidden="true">
      <img src={logoMark} alt="" width={32} height={32} />
    </span>
  )
}

function Header() {
  const [scrolled, setScrolled] = useState(false)
  const [menuOpen, setMenuOpen] = useState(false)

  useEffect(() => {
    const onScroll = () => setScrolled(window.scrollY > 12)
    onScroll()
    window.addEventListener('scroll', onScroll, { passive: true })
    return () => window.removeEventListener('scroll', onScroll)
  }, [])

  return (
    <header className="site-header" data-scrolled={scrolled}>
      <div className="container-valua flex h-full items-center justify-between gap-5">
        <a href="#top" className="flex items-center gap-3 no-underline" aria-label="Valua, kembali ke atas">
          <BrandMark />
          <span className="text-[19px] font-bold tracking-tight text-main">Valua</span>
        </a>

        <nav className="hidden items-center gap-[30px] md:flex" aria-label="Navigasi utama">
          {NAV_LINKS.map((link) => (
            <a
              key={link.href}
              href={link.href}
              className="text-[15px] text-secondary no-underline transition-colors hover:text-main"
            >
              {link.label}
            </a>
          ))}
        </nav>

        <div className="hidden md:block">
          <a href="#download" className="pill pill-primary pill-compact no-underline">
            Unduh Valua
          </a>
        </div>

        <button
          type="button"
          className="flex h-9 w-9 items-center justify-center rounded-full border border-surface-border text-main md:hidden"
          aria-label={menuOpen ? 'Tutup menu' : 'Buka menu'}
          aria-expanded={menuOpen}
          aria-controls="mobile-nav"
          onClick={() => setMenuOpen((open) => !open)}
        >
          <svg width="18" height="18" viewBox="0 0 18 18" fill="none" aria-hidden="true">
            {menuOpen ? (
              <path d="M4 4l10 10M14 4L4 14" stroke="currentColor" strokeWidth="1.8" strokeLinecap="round" />
            ) : (
              <path d="M2 5h14M2 9h14M2 13h14" stroke="currentColor" strokeWidth="1.8" strokeLinecap="round" />
            )}
          </svg>
        </button>
      </div>

      {menuOpen && (
        <nav
          id="mobile-nav"
          aria-label="Navigasi seluler"
          className="border-t border-surface-border bg-surface-overlay px-4 py-2 backdrop-blur-xl md:hidden"
        >
          {NAV_LINKS.map((link) => (
            <a
              key={link.href}
              href={link.href}
              onClick={() => setMenuOpen(false)}
              className="block border-b border-surface-border py-[14px] text-[15px] text-secondary no-underline last:border-b-0 hover:text-main"
            >
              {link.label}
            </a>
          ))}
        </nav>
      )}
    </header>
  )
}

function delay(s: number): CSSProperties {
  return { '--d': `${s}s` } as CSSProperties
}

function rowDelay(s: number): CSSProperties {
  return { '--rd': `${s}s` } as CSSProperties
}

function Hero({ manifest }: { manifest: Manifest }) {
  return (
    <section id="top" className="relative overflow-hidden pb-[88px] pt-[96px]">
      <div className="hero-glow live" aria-hidden="true" />
      <div className="container-valua relative flex flex-col items-center gap-[26px] text-center">
        <img className="hero-mascot live r" src={mascot} width={148} height={160} alt="" aria-hidden="true" />
        <span className="eyebrow r" style={delay(0.06)}>Valua {manifest.version} · Gratis untuk UMKM</span>
        <h1 className="h1-display max-w-[1120px] text-main r r-blur" style={delay(0.12)}>
          Hitung HPP &amp; Harga Jual
          <br className="hidden sm:block" /> Aman untuk Seluruh UMKM
        </h1>
        <p className="lede max-w-[760px] r" style={delay(0.2)}>
          Aplikasi Android &amp; Windows untuk menghitung modal riil per unit, membandingkan potongan ojol dan
          marketplace, serta menjaga margin tetap aman.
        </p>
        <div className="flex w-full flex-col items-stretch justify-center gap-3 sm:w-auto sm:flex-row sm:items-center sm:gap-3.5 r" style={delay(0.26)}>
          <a href="#download" className="pill pill-primary no-underline sm:w-auto">
            Unduh Android (.apk)
          </a>
          <a href="#download" className="pill pill-secondary no-underline sm:w-auto">
            Unduh Windows (.exe)
          </a>
          <a href="#cara-pakai" className="text-action py-2 text-center sm:py-0">
            Lihat cara pakai ›
          </a>
        </div>

        <ProductShowcase />
      </div>
    </section>
  )
}

function ProductShowcase() {
  return (
    <div
      className="showcase-glow r mt-6 h-[300px] w-full max-w-[1120px] overflow-hidden rounded-[30px] border border-surface-border bg-surface-card sm:h-[400px]"
      style={delay(0.32)}
      role="img"
      aria-label="Ilustrasi tampilan Valua: HPP Kopi Susu 1 Liter Rp 8.500 per porsi dan perbandingan harga jual per kanal penjualan"
    >
      <div className="relative h-full w-full">
        <div className="absolute left-[5%] top-[6%] hidden h-[88%] w-[216px] rounded-[28px] border border-[#2B2D38] bg-[#090A0E] p-4 text-left sm:block">
          <div className="text-[13px] font-semibold text-main">Kopi Susu 1 Liter</div>
          <div className="mt-4 text-[26px] font-extrabold tracking-tight text-main">Rp 8.500</div>
          <div className="text-[11px] text-secondary">HPP per porsi</div>
          <div className="mt-6 flex flex-col gap-2.5">
            {[0, 1, 2, 3].map((i) => (
              <div key={i} className="showcase-row h-[34px] rounded-[10px] bg-surface-raised" style={rowDelay(0.15 + i * 0.07)} />
            ))}
          </div>
          <div className="badge-pop mt-4 flex h-[30px] items-center justify-center rounded-full bg-[#12301D] text-[11px] font-semibold text-success">
            Margin aman ✓
          </div>
        </div>

        <div className="absolute left-[5%] top-[8%] h-[84%] w-[90%] rounded-[16px] border border-[#2B2D38] bg-[#090A0E] p-5 text-left sm:left-[34%] sm:w-[58%] sm:p-6">
          <div className="text-[14px] font-semibold text-main">Simulasi Harga Jual per Kanal</div>
          <div className="mt-5 flex flex-col gap-3">
            {[
              { name: 'Jual Langsung', price: 'Rp 12.000', safe: true },
              { name: 'GoFood', price: 'Rp 16.500', safe: false },
              { name: 'Shopee', price: 'Rp 13.500', safe: false },
              { name: 'TikTok Shop', price: 'Rp 13.500', safe: false },
            ].map((row, i) => (
              <div
                key={row.name}
                style={rowDelay(0.2 + i * 0.08)}
                className={`showcase-row flex h-[50px] items-center justify-between rounded-[12px] px-4 text-[13px] font-semibold ${
                  row.safe ? 'bg-[#12301D] text-success' : 'bg-surface-raised text-main'
                }`}
              >
                <span>{row.name}</span>
                <span>{row.price}</span>
              </div>
            ))}
          </div>
          <div className="mt-4 text-[11px] text-danger">
            Contoh peringatan: potongan berlebih bisa membuat sisa uang bersih di bawah ambang aman.
          </div>
        </div>
      </div>
    </div>
  )
}

function SectionHead({ kick, title, lede }: { kick: string; title: string; lede?: string }) {
  return (
    <div className="section-head">
      <span className="eyebrow r">{kick}</span>
      <h2 className="h2-section max-w-[960px] text-main r r-blur" style={delay(0.06)}>{title}</h2>
      {lede && <p className="lede max-w-[720px] r" style={delay(0.12)}>{lede}</p>}
    </div>
  )
}

function Features() {
  return (
    <section id="fitur" className="section-space">
      <div className="container-valua">
        <SectionHead
          kick="Fitur"
          title="Semuanya untuk harga yang tidak bikin rugi."
          lede="Dari catatan belanja berantakan sampai perbandingan harga per kanal, semuanya di satu aplikasi."
        />

        <div className="mt-12 grid grid-cols-1 gap-6 lg:grid-cols-6">
          <article className="card card-hover r relative min-h-[300px] p-8 lg:col-span-6">
            <h3 className="max-w-[460px] text-[24px] font-bold tracking-tight text-main sm:text-[28px]">
              Hitung HPP per unit, langsung berubah
            </h3>
            <p className="mt-4 max-w-[460px] text-[16px] leading-[1.5] text-secondary">
              Bahan baku, kemasan, dan biaya overhead dibagi otomatis ke jumlah porsi atau paket per batch.
            </p>
            <div className="mt-8 flex flex-col gap-3 lg:absolute lg:right-8 lg:top-10 lg:w-[460px]">
              {[
                ['Bahan baku', 'Rp 59.000'],
                ['Kemasan & packing', 'Rp 17.500'],
                ['Overhead batch', 'Rp 8.500'],
              ].map(([label, value], i) => (
                <div key={label} style={rowDelay(0.1 + i * 0.08)} className="showcase-row nested flex h-[52px] items-center justify-between px-4 text-[15px]">
                  <span className="text-main">{label}</span>
                  <span className="font-semibold text-main">{value}</span>
                </div>
              ))}
              <div className="badge-pop pt-1 text-right text-[18px] font-bold text-success">HPP / porsi · Rp 8.500</div>
            </div>
          </article>

          <article className="card card-hover r p-8 lg:col-span-3" style={delay(0.06)}>
            <h3 className="text-[24px] font-bold tracking-tight text-main sm:text-[26px]">Konversi satuan otomatis</h3>
            <p className="mt-4 text-[16px] leading-[1.5] text-secondary">
              Grosir per meter, liter, atau lusin dipecah ke modal per pcs tanpa hitung manual.
            </p>
            <div className="mt-8 grid grid-cols-1 gap-3 sm:grid-cols-2">
              {['kg ↔ g ↔ ons', 'L ↔ ml', 'm ↔ cm', 'pcs ↔ lusin ↔ kodi'].map((unit, i) => (
                <div
                  key={unit}
                  style={rowDelay(0.12 + i * 0.06)}
                  className="showcase-row nested flex h-[48px] items-center justify-center text-center text-[14px] font-semibold text-main"
                >
                  {unit}
                </div>
              ))}
            </div>
          </article>

          <article className="card card-hover r p-8 lg:col-span-3" style={delay(0.12)}>
            <h3 className="text-[24px] font-bold tracking-tight text-main sm:text-[26px]">
              Bandingkan 7 kanal penjualan
            </h3>
            <p className="mt-4 text-[16px] leading-[1.5] text-secondary">
              Jual Langsung, ojol, dan marketplace berdampingan dengan komisi yang bisa diedit.
            </p>
            <div className="mt-8 flex flex-col gap-2.5">
              {['Jual Langsung · Rp 12.000', 'GoFood · Rp 16.500', 'Shopee · Rp 13.500', 'TikTok Shop · Rp 13.500'].map(
                (row, i) => (
                  <div
                    key={row}
                    style={rowDelay(0.12 + i * 0.07)}
                    className={`showcase-row flex h-[34px] items-center rounded-[10px] px-4 text-[13px] font-semibold ${
                      i === 0 ? 'bg-[#12301D] text-success' : 'bg-surface-raised text-main'
                    }`}
                  >
                    {row}
                  </div>
                ),
              )}
            </div>
          </article>
        </div>

        <div className="mt-6 grid grid-cols-1 gap-6 md:grid-cols-3">
          {[
            {
              title: 'Bank Harga Bahan (Master Bahan)',
              body: 'Simpan harga bahan sekali di tab Bahan. Saat harga pasar naik, semua produk tertaut otomatis terhitung ulang dan menandai produk dengan margin tipis.',
            },
            {
              title: 'Cek Harga Pasar (Kalkulator Balik)',
              body: 'Masukkan harga jual pasar atau kompetitor di tab Kanal untuk melihat sisa uang bersih dan margin riil (%) setelah dipotong komisi & PPN 11%.',
            },
            {
              title: 'Penyimpanan lokal & backup v2',
              body: 'Simpan produk dan Master Bahan secara offline, duplikat menu, salin ringkasan ke WhatsApp, serta ekspor/impor JSON tanpa akun.',
            },
          ].map((item, i) => (
            <div key={item.title} className="card card-hover r p-7" style={delay(i * 0.07)}>
              <h3 className="text-[20px] font-bold text-main">{item.title}</h3>
              <p className="mt-3 text-[15px] leading-[1.55] text-secondary">{item.body}</p>
            </div>
          ))}
        </div>
      </div>
    </section>
  )
}

function StepsSection() {
  return (
    <section id="cara-pakai" className="section-space">
      <div className="container-valua">
        <SectionHead
          kick="Cara Pakai"
          title="Lima langkah dari belanja sampai harga jual."
          lede="Tidak perlu akun. Buka aplikasi, masukkan biaya, lalu lihat harga aman untuk tiap kanal."
        />
        <ol className="mt-12 flex flex-col gap-4">
          {STEPS.map((step, i) => (
            <li key={step.title} className="card card-hover r flex items-center gap-[18px] p-6 sm:px-[26px]" style={delay(i * 0.06)}>
              <span className="step-bubble" aria-hidden="true">
                {i + 1}
              </span>
              <div>
                <h3 className="text-[20px] font-semibold text-main">{step.title}</h3>
                <p className="mt-1.5 text-[15px] leading-[1.5] text-secondary">{step.description}</p>
              </div>
            </li>
          ))}
        </ol>
      </div>
    </section>
  )
}

function WorkedExample() {
  return (
    <section id="contoh-hitung" className="section-space">
      <div className="container-valua">
        <SectionHead
          kick="Contoh Hitung"
          title="Ikut hitung sekali, lalu cocokkan dengan aplikasi."
          lede="Contoh ini memakai angka yang sama dengan kasus uji bersama (golden test) Flutter dan Rust agar hasil di kedua aplikasi identik."
        />

        <div className="card r mt-12 p-7 sm:p-10">
          <h3 className="text-[24px] font-bold text-main">Kopi Susu 1 Liter · batch 10 porsi</h3>
          <p className="mt-2 text-[15px] text-secondary">
            Target uang bersih diterima: <strong className="text-main">Rp 12.000 per porsi</strong>. Pembulatan ke atas
            kelipatan Rp 500.
          </p>

          <div className="mt-8 overflow-x-auto">
            <table className="data-table min-w-[520px]">
              <thead>
                <tr>
                  <th scope="col">Komponen biaya</th>
                  <th scope="col">Jumlah &amp; satuan</th>
                  <th scope="col">Harga satuan</th>
                  <th scope="col">Total per batch</th>
                </tr>
              </thead>
              <tbody>
                <tr>
                  <td>Kopi bubuk</td>
                  <td>250 g (0,25 kg)</td>
                  <td>Rp 96.000 / kg</td>
                  <td>Rp 24.000</td>
                </tr>
                <tr>
                  <td>Gula pasir</td>
                  <td>500 g (0,5 kg)</td>
                  <td>Rp 14.000 / kg</td>
                  <td>Rp 7.000</td>
                </tr>
                <tr>
                  <td>Susu kental manis</td>
                  <td>1 kaleng (370 g)</td>
                  <td>Rp 18.000 / kaleng</td>
                  <td>Rp 18.000</td>
                </tr>
                <tr>
                  <td>Air &amp; es</td>
                  <td>5 L</td>
                  <td>Rp 2.000 / L</td>
                  <td>Rp 10.000</td>
                </tr>
                <tr>
                  <td>Cup 250 ml</td>
                  <td>10 pcs</td>
                  <td>Rp 1.200 / pcs</td>
                  <td>Rp 12.000</td>
                </tr>
                <tr>
                  <td>Sedotan</td>
                  <td>10 pcs</td>
                  <td>Rp 300 / pcs</td>
                  <td>Rp 3.000</td>
                </tr>
                <tr>
                  <td>Kantong packing</td>
                  <td>5 pcs</td>
                  <td>Rp 500 / pcs</td>
                  <td>Rp 2.500</td>
                </tr>
                <tr>
                  <td>Gas &amp; listrik (overhead)</td>
                  <td>1 batch</td>
                  <td>Rp 8.500 / batch</td>
                  <td>Rp 8.500</td>
                </tr>
                <tr>
                  <td>Total biaya batch</td>
                  <td>10 porsi</td>
                  <td>—</td>
                  <td className="font-bold text-success">Rp 85.000</td>
                </tr>
              </tbody>
            </table>
          </div>

          <div className="nested mt-8 p-5 text-[17px] leading-[1.6] text-secondary">
            <strong className="text-main">HPP per porsi</strong> = (Rp 59.000 bahan + Rp 17.500 kemasan + Rp 8.500
            overhead) ÷ 10 porsi = <strong className="text-success">Rp 8.500</strong>.
          </div>

          <h4 className="mt-10 text-[20px] font-bold text-main">Harga jual rekomendasi per kanal</h4>
          <p className="mt-2 text-[15px] leading-[1.55] text-secondary">
            Rumus tanpa PPN: Harga = (Target bersih + Biaya tetap) ÷ (1 − Komisi). Ambang peringatan: uang bersih di
            bawah Rp 9.775 (HPP + 15%).
          </p>
          <div className="mt-6 overflow-x-auto">
            <table className="data-table min-w-[560px]">
              <thead>
                <tr>
                  <th scope="col">Kanal</th>
                  <th scope="col">Komisi + biaya tetap</th>
                  <th scope="col">Hasil hitung</th>
                  <th scope="col">Harga dibulatkan</th>
                  <th scope="col">Uang bersih</th>
                </tr>
              </thead>
              <tbody>
                <tr>
                  <td>Jual Langsung</td>
                  <td>0% + Rp 0</td>
                  <td>Rp 12.000</td>
                  <td>Rp 12.000</td>
                  <td className="font-semibold text-success">Rp 12.000</td>
                </tr>
                <tr>
                  <td>GoFood</td>
                  <td>20% + Rp 1.000</td>
                  <td>Rp 16.250</td>
                  <td>Rp 16.500</td>
                  <td className="font-semibold text-success">Rp 12.200</td>
                </tr>
                <tr>
                  <td>Shopee</td>
                  <td>8% + Rp 0</td>
                  <td>Rp 13.043,48</td>
                  <td>Rp 13.500</td>
                  <td className="font-semibold text-success">Rp 12.420</td>
                </tr>
                <tr>
                  <td>TikTok Shop</td>
                  <td>8% + Rp 0</td>
                  <td>Rp 13.043,48</td>
                  <td>Rp 13.500</td>
                  <td className="font-semibold text-success">Rp 12.420</td>
                </tr>
              </tbody>
            </table>
          </div>

          <div className="mt-8 grid grid-cols-1 gap-4 md:grid-cols-2">
            <div className="rounded-[20px] border border-surface-border bg-surface-raised p-5">
              <div className="flex items-center gap-2 text-[15px] font-semibold text-danger">
                <span className="pulse-dot live" aria-hidden="true">●</span> Contoh peringatan merah
              </div>
              <p className="mt-2 text-[14px] leading-[1.6] text-secondary">
                Bila kamu menjual Rp 12.000 di kanal dengan komisi 20% + biaya tetap Rp 2.000, uang bersihnya hanya Rp
                7.600 — di bawah ambang Rp 9.775. Aplikasi akan menandai harga ini berisiko.
              </p>
            </div>
            <div className="rounded-[20px] border border-surface-border bg-surface-raised p-5">
              <div className="text-[15px] font-semibold text-link">Dengan PPN 11% atas komisi</div>
              <p className="mt-2 text-[14px] leading-[1.6] text-secondary">
                Rumus: (T + Biaya tetap × 1,11) ÷ (1 − Komisi × 1,11). Untuk GoFood, harga menjadi Rp 17.000 dan uang
                bersih Rp 12.116.
              </p>
            </div>
          </div>
        </div>
      </div>
    </section>
  )
}

function Documentation() {
  const [activeSector, setActiveSector] = useState(SECTOR_GUIDES[0].id)
  const sector = SECTOR_GUIDES.find((s) => s.id === activeSector) ?? SECTOR_GUIDES[0]

  return (
    <section id="dokumentasi" className="section-space">
      <div className="container-valua">
        <SectionHead
          kick="Dokumentasi"
          title="Panduan lengkap, istilah jelas, tanpa tebak-tebakan."
          lede="Pilih sektor usahamu, cek tabel konversi satuan, dan cari arti istilah yang muncul di aplikasi."
        />

        <div id="sektor" className="card r mt-12 p-7 sm:p-10">
          <h3 className="text-[24px] font-bold text-main">Panduan per sektor</h3>
          <div className="mt-6 flex flex-wrap gap-2" role="tablist" aria-label="Panduan per sektor">
            {SECTOR_GUIDES.map((item) => (
              <button
                key={item.id}
                type="button"
                role="tab"
                aria-selected={item.id === activeSector}
                aria-controls="sector-panel"
                onClick={() => setActiveSector(item.id)}
                className={`rounded-full px-4 py-2 text-[14px] font-semibold transition-colors ${
                  item.id === activeSector
                    ? 'bg-primary text-inverse-ink'
                    : 'bg-surface-raised text-secondary hover:text-main'
                }`}
              >
                {item.label}
              </button>
            ))}
          </div>
          <div id="sector-panel" key={sector.id} role="tabpanel" className="panel-fade mt-6 rounded-[20px] bg-surface-raised p-6">
            <h4 className="text-[18px] font-bold text-main">{sector.label}</h4>
            <p className="mt-3 text-[15px] font-semibold text-secondary">Yang sering terlewat dicatat:</p>
            <ul className="mt-2 list-disc space-y-1.5 pl-5 text-[15px] text-secondary">
              {sector.items.map((item) => (
                <li key={item}>{item}</li>
              ))}
            </ul>
            <p className="mt-4 text-[15px] text-secondary">
              <strong className="text-main">Satuan umum:</strong> {sector.units}
            </p>
            <p className="mt-3 text-[15px] leading-[1.6] text-link">Tips: {sector.tip}</p>
          </div>
        </div>

        <div id="konversi" className="card r mt-6 p-7 sm:p-10">
          <h3 className="text-[24px] font-bold text-main">Tabel konversi satuan yang didukung</h3>
          <div className="mt-6 overflow-x-auto">
            <table className="data-table min-w-[560px]">
              <thead>
                <tr>
                  <th scope="col">Kelompok</th>
                  <th scope="col">Satuan</th>
                  <th scope="col">Patokan</th>
                </tr>
              </thead>
              <tbody>
                {CONVERSIONS.map((row) => (
                  <tr key={row.group}>
                    <td>{row.group}</td>
                    <td>{row.rule}</td>
                    <td>{row.note}</td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
          <p className="mt-4 text-[14px] text-secondary">
            Aplikasi menolak angka negatif dan jumlah output 0 dengan pesan validasi bahasa Indonesia.
          </p>
        </div>

        <div id="glosarium" className="card r mt-6 p-7 sm:p-10">
          <h3 className="text-[24px] font-bold text-main">Glosarium</h3>
          <dl className="mt-6 grid grid-cols-1 gap-x-10 gap-y-0 md:grid-cols-2">
            {GLOSSARY.map((item) => (
              <div key={item.term} className="border-t border-surface-border py-4">
                <dt className="text-[16px] font-semibold text-main">{item.term}</dt>
                <dd className="mt-1 text-[15px] leading-[1.55] text-secondary">{item.meaning}</dd>
              </div>
            ))}
          </dl>
        </div>

        <div id="preset-kanal" className="card r mt-6 p-7 sm:p-10">
          <h3 className="text-[24px] font-bold text-main">Preset komisi awal (semuanya bisa diedit)</h3>
          <p className="mt-2 text-[15px] text-secondary">
            Tarif kemitraan tiap toko dan promo bisa berbeda. Selalu sesuaikan dengan dashboard tokomu sebelum menetapkan
            harga jual.
          </p>
          <div className="mt-6 overflow-x-auto">
            <table className="data-table min-w-[440px]">
              <thead>
                <tr>
                  <th scope="col">Kanal</th>
                  <th scope="col">Komisi</th>
                  <th scope="col">Biaya tetap</th>
                </tr>
              </thead>
              <tbody>
                {CHANNEL_PRESETS.map((row) => (
                  <tr key={row.name}>
                    <td>{row.name}</td>
                    <td>{row.commission}</td>
                    <td>{row.fee}</td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        </div>
      </div>
    </section>
  )
}

function PrivacySection() {
  return (
    <section id="privasi" className="section-space">
      <div className="container-valua">
        <SectionHead kick="Privasi" title="Data kamu tetap di perangkatmu." />
        <div className="mt-9 grid grid-cols-1 gap-6 md:grid-cols-3">
          {[
            {
              title: 'Tersimpan lokal',
              body: 'Daftar produk dan riwayat hitung disimpan di HP atau laptopmu, tidak di server kami.',
            },
            {
              title: 'Tanpa akun',
              body: 'Tidak perlu daftar atau login. Buka aplikasi dan langsung pakai, juga bisa offline.',
            },
            {
              title: 'Gratis di MVP',
              body: 'Seluruh fitur inti gratis selama fase validasi komunitas, tanpa langganan.',
            },
          ].map((tile, i) => (
            <div key={tile.title} className="card card-hover r rounded-tile p-8" style={delay(i * 0.07)}>
              <h3 className="text-[23px] font-bold text-main">{tile.title}</h3>
              <p className="mt-3 text-[16px] leading-[1.5] text-secondary">{tile.body}</p>
            </div>
          ))}
        </div>
      </div>
    </section>
  )
}

function DownloadCard({ item, onCopied }: { item: ManifestPlatform; onCopied: () => void }) {
  const [copied, setCopied] = useState(false)
  const isAndroid = item.platform === 'android'
  const label = isAndroid ? 'Android (.apk)' : 'Windows (.exe)'
  const shortHash = item.sha256 ? `${item.sha256.slice(0, 10)}…${item.sha256.slice(-6)}` : ''

  const copyHash = async () => {
    if (!item.sha256) return
    try {
      await navigator.clipboard.writeText(item.sha256)
      setCopied(true)
      onCopied()
      window.setTimeout(() => setCopied(false), 2000)
    } catch {
      setCopied(false)
    }
  }

  return (
    <article
      className={`card card-hover flex h-full flex-col p-8 ${item.available ? 'card-highlight' : ''}`}
      aria-labelledby={`dl-${item.platform}`}
    >
      <span
        className={`tag self-start ${isAndroid ? 'bg-[#12301D] text-success' : 'bg-[#0D2A20] text-link'}`}
      >
        {item.platform}
      </span>
      <h3 id={`dl-${item.platform}`} className="mt-5 text-[28px] font-bold tracking-tight text-main">
        {label}
      </h3>
      <p className="mt-2 text-[15px] text-subtle">
        Versi {item.version} · {formatSize(item.sizeBytes)} · {item.minRequirement}
      </p>
      <p className="mt-4 flex-1 text-[15px] leading-[1.55] text-secondary">
        {isAndroid
          ? 'Instalasi langsung dari situs resmi. Izinkan “Install unknown apps” bila diminta oleh sistem.'
          : 'Perlu WebView2. Bila muncul SmartScreen, cocokkan checksum lalu pilih More info → Run anyway.'}
      </p>

      <div className="mt-6 code-block flex items-center justify-between gap-3">
        <span>{item.sha256 ? `SHA-256  ${shortHash}` : 'SHA-256  belum tersedia'}</span>
        {item.sha256 && (
          <button
            type="button"
            onClick={copyHash}
            className="shrink-0 text-[12px] font-semibold text-link underline-offset-2 hover:underline"
          >
            {copied ? 'Tersalin' : 'Salin'}
          </button>
        )}
      </div>
      <p className="mt-2 text-[13px] text-subtle">
        {item.available ? 'Unduh hanya dari domain resmi Valua.' : 'Checksum diterbitkan bersama file rilis final.'}
      </p>

      <div className="mt-7 flex flex-wrap items-center gap-4">
        {item.available ? (
          <a
            href={`/downloads/${encodeURIComponent(item.fileName)}`}
            download={item.fileName}
            className={`pill no-underline ${isAndroid ? 'pill-primary' : 'pill-secondary'}`}
          >
            Unduh {isAndroid ? '.apk' : '.exe'}
          </a>
        ) : (
          <>
            <button type="button" className="pill pill-primary" disabled aria-disabled="true">
              Segera Tersedia
            </button>
            <span className="text-[14px] text-subtle">File belum dirilis</span>
          </>
        )}
      </div>
    </article>
  )
}

function DownloadSection({ manifest }: { manifest: Manifest }) {
  return (
    <section id="download" className="section-space">
      <div className="container-valua">
        <SectionHead
          kick="Download Resmi"
          title="Unduh Valua di perangkatmu."
          lede="File resmi hanya dari situs ini. Periksa nomor versi dan checksum sebelum memasang."
        />

        <div className="mt-9 grid grid-cols-1 gap-6 md:grid-cols-2">
          {manifest.platforms.map((item, i) => (
            <div key={item.platform} className="r" style={delay(i * 0.08)}>
              <DownloadCard item={item} onCopied={() => {}} />
            </div>
          ))}
        </div>

        <div className="mt-6 rounded-[20px] border border-surface-border bg-surface-card p-6 text-[15px] leading-[1.6] text-secondary">
          <strong className="text-main">Status rilis:</strong> {manifest.notice}
        </div>

        <div className="mt-10 grid grid-cols-1 gap-6 md:grid-cols-2">
          <div className="card p-7">
            <h3 className="text-[20px] font-bold text-main">Instalasi Android</h3>
            <ol className="mt-3 list-decimal space-y-2 pl-5 text-[15px] leading-[1.6] text-secondary">
              <li>Unduh file <span className="keycap">.apk</span> dari halaman ini.</li>
              <li>Buka file tersebut, lalu izinkan <em>Instal aplikasi dari sumber ini</em> bila diminta.</li>
              <li>Selesai — buka Valua dan mulai tambahkan produk.</li>
            </ol>
          </div>
          <div className="card p-7">
            <h3 className="text-[20px] font-bold text-main">Instalasi Windows</h3>
            <ol className="mt-3 list-decimal space-y-2 pl-5 text-[15px] leading-[1.6] text-secondary">
              <li>Unduh file <span className="keycap">.exe</span> dari halaman ini.</li>
              <li>Jalankan installer. Bila muncul SmartScreen, cocokkan checksum dengan angka di atas.</li>
              <li>Pilih <em>More info → Run anyway</em> hanya bila cocok. Pastikan WebView2 terpasang.</li>
            </ol>
          </div>
        </div>

        <div className="card mt-6 p-7">
          <h3 className="text-[20px] font-bold text-main">Pembaruan, cadangan &amp; verifikasi keaslian</h3>
          <ul className="mt-3 list-disc space-y-2 pl-5 text-[15px] leading-[1.6] text-secondary">
            <li>
              Sebelum memperbarui, memindahkan perangkat, atau membersihkan cache, ekspor backup JSON dari aplikasi.
            </li>
            <li>Setelah mengunduh, cocokkan checksum SHA-256 file dengan yang tertera di kartu di atas.</li>
            <li>
              Jangan mengunduh Valua dari tautan, grup chat, atau situs selain domain resmi Valua. Laporkan tautan
              mencurigakan lewat kanal komunitas.
            </li>
          </ul>
        </div>
      </div>
    </section>
  )
}

function FaqSection() {
  return (
    <section id="faq" className="section-space">
      <div className="container-valua">
        <SectionHead kick="Pertanyaan Umum" title="Pertanyaan yang sering muncul." />
        <div className="mt-9 r">
          {FAQ.map((item) => (
            <details key={item.question} className="faq-item">
              <summary>
                <span>{item.question}</span>
                <span className="faq-glyph" aria-hidden="true">
                  +
                </span>
              </summary>
              <div className="faq-answer">{item.answer}</div>
            </details>
          ))}
        </div>
      </div>
    </section>
  )
}

function ChangelogSection() {
  return (
    <section id="changelog" className="section-space">
      <div className="container-valua">
        <SectionHead kick="Riwayat Versi" title="Changelog & kebijakan privasi." />
        <div className="mt-9 grid grid-cols-1 gap-6 lg:grid-cols-2">
          <div className="card r p-7 sm:p-8">
            <h3 className="text-[22px] font-bold text-main">Changelog</h3>
            {CHANGELOG.map((entry) => (
              <div key={entry.version} className="mt-5">
                <p className="text-[16px] font-bold text-main">
                  Versi {entry.version} <span className="font-normal text-subtle">· {entry.date}</span>
                </p>
                <p className="mt-1 text-[14px] text-link">{entry.platforms}</p>
                <ul className="mt-3 list-disc space-y-2 pl-5 text-[15px] leading-[1.6] text-secondary">
                  {entry.changes.map((change) => (
                    <li key={change}>{change}</li>
                  ))}
                </ul>
              </div>
            ))}
          </div>

          <div className="card r p-7 sm:p-8" style={delay(0.08)}>
            <h3 className="text-[22px] font-bold text-main">Kebijakan privasi &amp; disclaimer</h3>
            <div className="mt-5 space-y-4 text-[15px] leading-[1.65] text-secondary">
              <p>
                Data produk dan catatan disimpan lokal di perangkat pengguna. Tidak ada akun, tidak ada sinkronisasi
                cloud di MVP.
              </p>
              <p>
                Teks catatan belanja hanya dikirim sementara ke layanan AI saat kamu memakai AI Smart Paste.{' '}
                <strong className="text-main">Jangan masukkan nama pelanggan, nomor HP, atau nomor rekening.</strong>{' '}
                Hasilnya tidak disimpan di server Valua.
              </p>
              <p>
                Halaman web ini tidak melacak isi catatan belanja. Analytics opsional bersifat cookie-free dan hanya
                mencatat nama event tanpa data pribadi.
              </p>
              <p>
                <strong className="text-main">Disclaimer tarif:</strong> komisi ojol dan marketplace adalah simulasi
                berdasarkan preset yang dapat diedit; tarif kemitraan tiap toko dan promo dapat berbeda. Hasil AI adalah
                draf yang wajib dikonfirmasi pengguna.
              </p>
              <p>
                <strong className="text-main">Bantuan:</strong> untuk laporan bug, saran fitur, atau tautan unduhan
                bermasalah, hubungi kami melalui kanal komunitas resmi Valua.
              </p>
            </div>
          </div>
        </div>
      </div>
    </section>
  )
}

function Footer() {
  return (
    <footer className="border-t border-surface-border py-[30px] pb-[50px]">
      <div className="container-valua flex flex-wrap items-center justify-between gap-5 text-[14px]">
        <p className="m-0 text-subtle">© 2026 Valua · Hitung HPP &amp; Harga Jual Aman untuk Seluruh UMKM</p>
        <nav aria-label="Navigasi footer" className="flex flex-wrap gap-5">
          {[
            ['Panduan', '#cara-pakai'],
            ['Contoh Hitung', '#contoh-hitung'],
            ['Dokumentasi', '#dokumentasi'],
            ['Download', '#download'],
            ['Changelog', '#changelog'],
            ['Privasi', '#privasi'],
          ].map(([label, href]) => (
            <a key={href} href={href} className="text-secondary no-underline hover:text-main">
              {label}
            </a>
          ))}
        </nav>
      </div>
    </footer>
  )
}

function isValidPlatformEntry(entry: unknown): entry is ManifestPlatform {
  if (!entry || typeof entry !== 'object') return false
  const p = entry as Record<string, unknown>
  return (
    (p.platform === 'android' || p.platform === 'windows') &&
    typeof p.version === 'string' &&
    typeof p.fileName === 'string' &&
    /^[A-Za-z0-9._-]+$/.test(p.fileName) &&
    typeof p.sizeBytes === 'number' &&
    Number.isFinite(p.sizeBytes) &&
    p.sizeBytes >= 0 &&
    typeof p.sha256 === 'string' &&
    typeof p.available === 'boolean' &&
    typeof p.minRequirement === 'string'
  )
}

export default function App() {
  const [manifest, setManifest] = useState<Manifest>(INITIAL_MANIFEST)

  useEffect(() => {
    const controller = new AbortController()
    const timeoutId = window.setTimeout(() => controller.abort(), 5000)

    fetch('/downloads/manifest.json', { signal: controller.signal })
      .then((res) => (res.ok ? res.json() : Promise.reject(new Error('manifest unavailable'))))
      .then((data: Manifest) => {
        if (
          !controller.signal.aborted &&
          data &&
          typeof data.version === 'string' &&
          typeof data.notice === 'string' &&
          Array.isArray(data.platforms) &&
          data.platforms.length <= 10 &&
          data.platforms.every(isValidPlatformEntry)
        ) {
          setManifest(data)
        }
      })
      .catch(() => {})
      .finally(() => window.clearTimeout(timeoutId))

    return () => {
      window.clearTimeout(timeoutId)
      controller.abort()
    }
  }, [])

  useEffect(() => {
    const revealEls = [...document.querySelectorAll('.r')]
    const liveEls = [...document.querySelectorAll('.live')]
    const reduce = window.matchMedia('(prefers-reduced-motion: reduce)').matches

    if (reduce || !('IntersectionObserver' in window)) {
      revealEls.forEach((el) => el.classList.add('in'))
      return
    }

    const revealObserver = new IntersectionObserver(
      (entries) => {
        entries.forEach((entry) => {
          if (entry.isIntersecting) {
            entry.target.classList.add('in')
            revealObserver.unobserve(entry.target)
          }
        })
      },
      { rootMargin: '0px 0px -8% 0px' },
    )
    revealEls.forEach((el) => revealObserver.observe(el))

    const liveObserver = new IntersectionObserver(
      (entries) => {
        entries.forEach((entry) => {
          entry.target.classList.toggle('paused', !entry.isIntersecting)
        })
      },
      { rootMargin: '60px' },
    )
    liveEls.forEach((el) => liveObserver.observe(el))

    return () => {
      revealObserver.disconnect()
      liveObserver.disconnect()
    }
  }, [manifest.platforms.length])

  return (
    <>
      <a
        href="#main"
        className="sr-only focus:not-sr-only focus:fixed focus:left-4 focus:top-4 focus:z-[100] focus:rounded-full focus:bg-primary focus:px-4 focus:py-2 focus:text-inverse-ink"
      >
        Lewati ke konten utama
      </a>
      <Header />
      <main id="main">
        <Hero manifest={manifest} />
        <Features />
        <StepsSection />
        <WorkedExample />
        <Documentation />
        <PrivacySection />
        <DownloadSection manifest={manifest} />
        <FaqSection />
        <ChangelogSection />
      </main>
      <Footer />
    </>
  )
}
