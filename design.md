# Design System Specification

## 1. Overview and Aesthetic Direction
- **Style Archetype**: High-Contrast Dark Minimalist, editorial product presentation with rounded surface cards.
- **Core Mood**: Calm, precise, quiet-confidence, uncluttered.
- **Primary Viewport & Density**: Desktop spacious (max content width `1120px`), collapses to mobile-first compact below `860px`; generous vertical rhythm between major sections.
- **Visual Signature**: Near-black canvas, near-white primary ink, translucent white borders, soft radial ambient glow behind the opening section, large tightly-tracked display type, pill-shaped controls, and a restrained blue→violet gradient used only for emphasis.

## 2. Color Palette (Semantic Tokens)

| Token Name | Approximate Value | Role / Usage |
| :--- | :--- | :--- |
| `color-bg-base` | `#050608` | Main page background |
| `color-surface-card` | `#101116` | Standard card and container surface |
| `color-surface-raised` | `#16171D` | Secondary / nested surface |
| `color-surface-overlay` | `rgba(10, 11, 16, 0.82)` | Sticky header when scrolled, mobile menu sheet |
| `color-surface-overlay-soft` | `rgba(10, 11, 16, 0.55)` | Sticky header at rest |
| `color-surface-border` | `rgba(255, 255, 255, 0.08)` | Structural dividers and header border |
| `color-surface-inset` | `rgba(255, 255, 255, 0.06)` | Inner 1px outline on cards (`inset 0 0 0 1px`) |
| `color-surface-inset-strong` | `rgba(62, 224, 155, 0.55)` | Highlighted card inset ring (1.5px) |
| `color-text-main` | `#F5F5F7` | Primary text and headings |
| `color-text-secondary` | `rgba(245, 245, 247, 0.64)` | Body copy, descriptions, muted navigation |
| `color-text-subtle` | `rgba(245, 245, 247, 0.58)` | Small captions and metadata requiring AA contrast |
| `color-text-decorative` | `rgba(245, 245, 247, 0.42)` | Non-essential decorative labels only (below 4.5:1) |
| `color-inverse-ink` | `#050608` | Text on light primary buttons |
| `color-primary` | `#F5F5F7` | Primary action button fill |
| `color-primary-hover` | `#FFFFFF` | Primary action hover fill |
| `color-link` | `#3EE09B` | Inline links and secondary text actions (money green) |
| `color-focus` | `#3EE09B` | Keyboard focus ring |
| `color-accent-gradient` | `linear-gradient(90deg, #0B8A5B, #16C47F 50%, #3EE09B 78%, #A7F3D0)` | Ambient glow, decorative emphasis |
| `color-accent-label-gradient` | `linear-gradient(90deg, #3EE09B, #A7F3D0)` | Subtle green gradient-clipped version / status labels |
| `color-accent-badge-gradient` | `linear-gradient(90deg, #0B8A5B, #3EE09B)` | Gradient pill badges |
| `color-status-success` | `#2ED98E` | Positive indicators, checkmarks |
| `color-status-warning` | `#FF9F0A` | Caution indicators |
| `color-status-danger` | `#FF453A` | Error and destructive indicators |
| `color-code-bg` | `#000000` | Code / checksum block background |

> Contrast note: `color-text-main` on `color-bg-base` is ≈ 19:1; `color-text-secondary` ≈ 7:1; `color-text-subtle` ≈ 5.8:1. Do not use `color-text-decorative` for essential reading text.

## 3. Typography
- **Font Family**:
  - Primary: `Inter`, `"Segoe UI"`, `system-ui`, `-apple-system`, `sans-serif` (self-hosted WOFF2 for Latin and Latin-ext; no external font requests)
  - Monospace: `ui-monospace`, `Consolas`, `monospace`
- **Type Scale**:

| Role | Size | Weight | Line Height | Letter Spacing |
| :--- | :--- | :--- | :--- | :--- |
| `Display / H1` | `clamp(48px, 8vw, 104px)` | 800 | 0.98 | `-0.045em` |
| `Heading / H2` | `clamp(38px, 5.4vw, 72px)` | 800 | 1.02 | `-0.045em` |
| `Heading / H3` | `clamp(28px, 3vw, 36px)` | 700–800 | 1.1 | `-0.03em` |
| `Card Title` | `23px–30px` | 700 | 1.1 | `-0.02em` |
| `Lede` | `clamp(18px, 2vw, 23px)` | 400 | 1.45 | `0` |
| `Eyebrow / Kick` | `19px` | 600 | 1.4 | `0` (gradient-clipped) |
| `Body Regular` | `17px` | 400 | 1.5 | `0` |
| `Prose` | `18px` | 400 | 1.65 | `0` |
| `Body Small` | `15px–16px` | 400 | 1.5 | `0` |
| `Caption / Small` | `12px–14px` | 400–700 | 1.4 | `0.06em` (uppercase labels) |
| `Code` | `13px` | 400 | 1.5 | `0` (monospace) |

- **Prose measure**: `max-width: 760px`, centered.

## 4. Spacing and Layout Architecture
- **Base Grid Unit**: 4px / 8px scale
  - `space-xs`: 4px
  - `space-sm`: 8px
  - `space-md`: 12px
  - `space-lg`: 16px
  - `space-xl`: 24px
  - `space-2xl`: 32px
  - `space-3xl`: 48px
  - `space-4xl`: 64px
  - `space-section`: `clamp(80px, 12vw, 150px)`
- **Container**: `width: min(1120px, calc(100% - 48px)); margin: 0 auto`. At `≤ 420px`, horizontal padding tightens proportionally while preserving `≥ 16px` side gutters.
- **Grid Rules**:
  - Bento grid: 6 equal columns, `24px` gap; cards span 6, 3, or 2 columns; collapses to 1 column at `≤ 860px`.
  - Two-column action grid and tile grid: 2 or 3 columns, `24px` gap; collapses to 1 column at `≤ 860px`.
  - Comparison / row list: `1fr 110px 110px` grid, collapses to `1fr 70px 70px` on mobile.
- **Section Spacing**: `clamp(80px, 12vw, 150px)` between major groups; `24px–56px` between heading block and its content grid.
- **Scroll Behavior**: `scroll-behavior: smooth`, `scroll-padding-top: 80px`; `overflow-x: clip` on `html, body`.

## 5. Shape, Elevation, and Borders
- **Border Radii**:
  - Small controls (badges, compact pills, code blocks, inputs): `12px–17px` or `9999px`
  - Standard cards / tiles: `24px–30px` (`--radius-card: 30px`)
  - Large surfaces / panels: `30px`
  - Buttons: full pill (`27px` for `54px` height, `17px` for `34px` height)
- **Borders**: `1px solid color-surface-border`; card inner outline uses `inset 0 0 0 1px color-surface-inset`.
- **Shadows / Elevation**:
  - Flat: `none`
  - Standard card: `inset 0 0 0 1px rgba(255,255,255,0.06)`
  - Highlighted card: `inset 0 0 0 1.5px rgba(127,178,255,0.55), 0 30px 80px -40px rgba(70,90,255,0.30)`
  - Ambient hero glow: radial gradient `min(800px, 60%) 360px at 50% 40%`, blue/violet center fading to transparent
  - Mockup stage glow: `0 60px 140px -60px rgba(70,90,255,0.45)`
- **Motion Tokens**:
  - Easing: `cubic-bezier(.2, .8, .2, 1)`
  - Reveal: `opacity 0→1`, `translateY(24px)→0`, `0.9s`; headings additionally `blur(8px)→none`
  - Button press: `scale(.97)` over `0.2s`; card hover: `translateY(-2px)` over `0.25s`
  - Only animate `transform` and `opacity` (plus one-time heading blur); respect `prefers-reduced-motion: reduce` by disabling motion and transitions.

## 6. Generic Component Specifications

### Header / Topbar
- Height: `64px`, `position: sticky`, `top: 0`, `z-index: 50`.
- Background: `color-surface-overlay-soft` + `backdrop-filter: blur(20px) saturate(1.6)`; becomes `color-surface-overlay` with `1px solid color-surface-border` bottom border when scrolled.
- Inner container: `wrap` with `justify-content: space-between`, `gap: 20px`.
- Brand mark: `32px × 32px` rounded icon (`8px` radius) + `19px` weight 700 label.
- Navigation links: `15px`, `30px` gap, `color-text-secondary`, hover/active → `color-text-main`.
- Mobile (`≤ 860px`): inline links hidden, replaced by `36px` circular menu button; expanded panel drops below header with `1px` top dividers and `14px` vertical link padding.

### Buttons
- **Primary (Light Pill)**: height `54px`, padding `0 26px`, radius `27px`, background `color-primary`, text `color-inverse-ink`, `18px` weight 600, `12px` icon gap. Hover → `color-primary-hover`; active → `scale(.97)`.
- **Secondary (Ghost Pill)**: same geometry, background `rgba(255,255,255,0.10)`, text `color-text-main`. Hover → `rgba(255,255,255,0.16)`.
- **Compact Pill**: height `34px`, padding `0 16px`, radius `17px`, `14px` weight 600; used in header actions.
- **Text Action**: `18px` weight 600, `color-link`, trailing `›` chevron; underline on hover.
- **Disabled**: opacity `0.5`, `cursor: default`, no hover transform.

### Badges & Labels
- **Pill Tag**: padding `4px 10px`, radius `9999px`, `12px` weight 700, letter-spacing `0.06em`, uppercase, white text on `color-accent-badge-gradient` or `color-status-success`.
- **Gradient Eyebrow**: `19px` weight 600 with `color-accent-label-gradient` background-clipped to text.
- **Recommended Emblem**: small inline label (`12px`) inside a primary button on a subtle translucent chip.

### Cards & Surface Containers
- **Standard Card**: background `color-surface-card`, `inset 0 0 0 1px color-surface-inset`, radius `30px`, padding `30px 32px`, min-height `420px` (flex column), hover `translateY(-2px)`. Internal heading `30px` weight 700, body `17px` `color-text-secondary`, `max-width: 560px`.
- **Highlighted Card**: same as Standard Card plus `color-surface-inset-strong` ring and soft blue glow.
- **Tile**: radius `28px`, padding `32px`, `24px` gap in grid; optional `44px × 44px` rounded icon container (`12px` radius, `rgba(255,255,255,0.07)`), `23px` weight 700 title, `16px` body.
- **Action / Metadata Card**: radius `30px`, padding `34px`, `28px` title, `15px` metadata line (`color-text-decorative` for non-essential meta), body `color-text-secondary`.
- **Row / Comparison Container**: radius `30px`, background `color-surface-card`, inset border; rows `18px 28px` padding, `1px solid rgba(255,255,255,0.07)` top divider, `18px` text, header row `13px` weight 700 uppercase `color-text-decorative`.

### Numbered Step List
- Stacked `16px` gap; each step is a `24px`-radius card (`padding: 24px 26px`), `grid-template-columns: 52px 1fr` with `18px` gap.
- Number bubble: `44px × 44px`, radius `22px`, solid `#0B8A5B`, `#FFFFFF` text, `20px` weight 800, centered.
- Step title `20px` weight 600 `color-text-main`; description `color-text-secondary`, `1.5` line-height, `6px` top margin.

### Disclosure / Accordion
- `1px solid color-surface-border` top and bottom borders; `18px 0` padding per item.
- Trigger: `19px` weight 600 `color-text-main`, `justify-content: space-between`, trailing `+` glyph in `color-text-decorative` that rotates `45deg` when open.
- Content: `12px` top margin, `color-text-secondary`, `1.6` line-height.

### Form Controls & Code Blocks
- **Input**: height `52px`, radius `14px`, background `#0B0C10`, `1px solid rgba(255,255,255,0.14)`, `16px` text `color-text-main`, padding `0 16px`.
- **Focus**: border `color-focus`, `0 0 0 4px rgba(62,224,155,0.25)` ring, no default outline.
- **Code / Hash Block**: background `color-code-bg`, radius `12px`, padding `12px 14px`, `13px` monospace `color-text-main`, `word-break: break-all`.
- **Inline Keycap**: radius `7px`, `rgba(255,255,255,0.10)` fill, `0.9em` weight 600 monospace-ish.

### Navigation Shells / Anchors
- Header as specified above; section anchors target `#section-id`.
- Footer: `1px solid color-surface-border` top border, `30px 0 50px` padding, `14px` `color-text-decorative`, flex `space-between` with wrap, muted links.

### Iconography
- Stroke-based SVG icons, `1.8px–2.2px` stroke, `round` linecap/linejoin, `currentColor`.
- Default sizes: `16px` inline, `20px–22px` in buttons, `24px` in tiles, `32px` brand mark.

## 7. AI Agent Guardrails (Rules for Consistency)
- **Feature-Agnostic Application**: Apply these tokens and component styles to any screen or feature without importing domain copy, labels, mock data, or functional modules from a visual reference.
- **Token Enforcement**: Always use semantic tokens (`var(--color-...)`) instead of hardcoded hex values in component code.
- **Spatial Consistency**: Use only 4px / 8px multiples from the spacing scale; keep `24px` grid gaps and `30px–32px` card padding consistent across sibling cards.
- **Radius Harmony**: Full pills for buttons, badges, and compact actions; `24px–30px` for large surfaces; `12px–14px` for inputs and code blocks. Do not nest sharper corners inside rounder containers.
- **Hierarchy**: One primary light pill per view; secondary actions use ghost pill or text link. Gradient accent is reserved for eyebrows, ambient glow, and highlighted cards — never for body text.
- **Accessibility**: Body text ≥ 4.5:1 contrast (`color-text-main`, `color-text-secondary`, `color-text-subtle`); visible `2px` focus ring on all interactive elements; semantic landmarks, alt text on informative images, and full `prefers-reduced-motion` support.
- **Performance**: Self-host fonts; animate only `transform` and `opacity`; avoid heavy scroll-pinned animation rigs unless explicitly requested.

## 8. App UI — Android & Windows (Terang, Hijau Uang)
Aplikasi memakai struktur kartu bertumpuk dan tab bawah dari referensi UI mobile yang ditetapkan pengguna, dengan palet hijau uang sebagai warna utama. Web tetap memakai token gelap di atas; aksen hijau menyatukan keduanya.

| Token | Nilai | Peran |
| :--- | :--- | :--- |
| `app-canvas` | `#F6F8F5` | Latar utama terang berbias hijau lembut |
| `app-card` | `#FFFFFF` | Kartu bagian (batch, daftar biaya, kanal) |
| `app-inset` | `#EFF3EE` | Field input & baris biaya inset |
| `app-ink` | `#101612` | Judul & teks utama |
| `app-muted` | `#5A665E` | Teks sekunder (≈ 6:1 di atas putih) |
| `app-green` | `#0B8A5B` | Warna utama: isi CTA (19px bold), angka besar, brand mark (4,37:1 di atas putih) |
| `app-green-deep` | `#076B46` | Teks kecil di atas putih / `app-green-soft` (6,56:1 / 5,74:1), state tekan |
| `app-green-soft` | `#E2F4EA` | Tint kartu aman, chip & tab aktif |
| `app-green-bright` | `#16C47F` | Aksen brand mark & progress |
| `app-danger` | `#D43F3A` | Peringatan margin & hapus |
| `app-warning` | `#9A570C` | Penanda `perlu_cek` (5,06:1 di atas `app-warning-soft`) |

- **Susunan**: judul halaman 28–32px weight 800 → kartu "Batch & target" → kartu "Daftar biaya (n)" dengan baris inline (nama, jumlah + stepper `−`/`+`, satuan, harga) → CTA pill hijau penuh → tab bawah 4 item.
- **Kanal**: hasil per kanal tampil sebagai baris ringkas di bawah CTA; uang bersih di bawah `HPP × 1,15` diberi teks peringatan, bukan hanya warna.
- **Modal progres**: indikator hijau berputar + teks "Menghitung…" saat kalkulasi/ekspor berjalan.
- **Radius**: kartu `24px`, field `12px`, pill `999px`; tanpa bayangan bertumpuk.
