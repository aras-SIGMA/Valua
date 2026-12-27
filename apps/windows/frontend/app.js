const invoke = (cmd, args = {}) => window.__TAURI_INTERNALS__.invoke(cmd, args);

const CATEGORIES = ['Kuliner', 'Fashion/Konveksi', 'Toko Online', 'Jasa', 'Lainnya'];
const UNITS = [
  'g', 'ons', 'kg', 'ml', 'L', 'cm', 'm',
  'pcs', 'unit', 'porsi', 'lembar', 'kaleng', 'batch', 'lusin', 'kodi', 'gross',
];
const GROUPS = [
  { id: 'bahan', title: 'Bahan baku', defaultUnit: 'pcs' },
  { id: 'kemasan', title: 'Kemasan & packing', defaultUnit: 'pcs' },
  { id: 'overhead', title: 'Overhead batch', defaultUnit: 'batch' },
];
const CHANNEL_DEFAULTS = [
  { id: 'jual_langsung', label: 'Jual Langsung (Tunai/QRIS)', commissionRate: 0, fixedFee: 0 },
  { id: 'gofood', label: 'GoFood', commissionRate: 0.20, fixedFee: 1000 },
  { id: 'grabfood', label: 'GrabFood', commissionRate: 0.25, fixedFee: 0 },
  { id: 'shopeefood', label: 'ShopeeFood', commissionRate: 0.20, fixedFee: 0 },
  { id: 'shopee', label: 'Shopee', commissionRate: 0.08, fixedFee: 0 },
  { id: 'tokopedia', label: 'Tokopedia', commissionRate: 0.08, fixedFee: 0 },
  { id: 'tiktok_shop', label: 'TikTok Shop', commissionRate: 0.08, fixedFee: 0 },
  { id: 'custom', label: 'Custom', commissionRate: 0.08, fixedFee: 0 },
];

const state = {
  products: [],
  selectedId: null,
  tab: 'hitung',
  result: null,
  error: null,
  hppCache: new Map(),
  pasteDraft: null,
  pasteError: null,
  lastBackupPath: null,
};

function el(tag, props = {}, children = []) {
  const node = document.createElement(tag);
  for (const [k, v] of Object.entries(props)) {
    if (k === 'text') node.textContent = String(v);
    else if (k === 'class') node.className = v;
    else if (k === 'dataset') Object.assign(node.dataset, v);
    else if (k.startsWith('on')) node.addEventListener(k.slice(2).toLowerCase(), v);
    else if (v !== null && v !== undefined && v !== false) node.setAttribute(k, v === true ? '' : String(v));
  }
  for (const child of [].concat(children)) {
    if (child === null || child === undefined || child === false) continue;
    node.append(child instanceof Node ? child : document.createTextNode(String(child)));
  }
  return node;
}

function rupiah(value) {
  const rounded = Math.round(Number(value) || 0);
  const sign = rounded < 0 ? '-' : '';
  return `Rp ${sign}${Math.abs(rounded).toLocaleString('id-ID')}`;
}

function rupiahDesimal(value) {
  const n = Number(value) || 0;
  const hasFraction = Math.abs(n - Math.round(n)) > 0.005;
  if (!hasFraction) return rupiah(n);
  const cents = Math.round(Math.abs(n - Math.trunc(n)) * 100);
  return `${rupiah(n)},${String(cents).padStart(2, '0')}`;
}

function uid() {
  return `${Date.now()}-${Math.random().toString(36).slice(2, 8)}`;
}

function clone(value) {
  return JSON.parse(JSON.stringify(value));
}

function currentProduct() {
  return state.products.find((p) => p.id === state.selectedId) || null;
}

function toHppInput(p) {
  return {
    costLines: p.costLines,
    outputQuantity: Number(p.outputQuantity),
    roundingStep: Number(p.roundingStep),
    targetNet: Number(p.targetNet),
    ppnOnCommission: Boolean(p.ppnOnCommission),
    channels: p.channels.map((c) => ({
      id: c.id,
      commissionRate: Number(c.commissionRate),
      fixedFee: Number(c.fixedFee),
    })),
  };
}

function emptyProduct() {
  return {
    id: uid(),
    name: 'Produk Baru',
    category: 'Kuliner',
    costLines: [
      { group: 'bahan', name: 'Bahan utama', quantity: 1, unit: 'kg', unitPrice: 0, priceUnit: 'kg' },
      { group: 'kemasan', name: 'Kemasan', quantity: 1, unit: 'pcs', unitPrice: 0, priceUnit: 'pcs' },
      { group: 'overhead', name: 'Gas & listrik', quantity: 1, unit: 'batch', unitPrice: 0, priceUnit: 'batch' },
    ],
    outputQuantity: 1,
    outputUnit: 'porsi',
    roundingStep: 500,
    targetNet: 0,
    ppnOnCommission: false,
    channels: clone(CHANNEL_DEFAULTS),
    updatedAt: Date.now(),
  };
}

function sampleKopiSusu() {
  return {
    id: 'contoh-kopi-susu',
    name: 'Kopi Susu 1 Liter',
    category: 'Kuliner',
    costLines: [
      { group: 'bahan', name: 'Kopi bubuk', quantity: 250, unit: 'g', unitPrice: 96000, priceUnit: 'kg' },
      { group: 'bahan', name: 'Gula pasir', quantity: 500, unit: 'g', unitPrice: 14000, priceUnit: 'kg' },
      { group: 'bahan', name: 'Susu kental manis', quantity: 1, unit: 'kaleng', unitPrice: 18000, priceUnit: 'kaleng' },
      { group: 'bahan', name: 'Air & es', quantity: 5, unit: 'L', unitPrice: 2000, priceUnit: 'L' },
      { group: 'kemasan', name: 'Cup 250 ml', quantity: 10, unit: 'pcs', unitPrice: 1200, priceUnit: 'pcs' },
      { group: 'kemasan', name: 'Sedotan', quantity: 10, unit: 'pcs', unitPrice: 300, priceUnit: 'pcs' },
      { group: 'kemasan', name: 'Kantong packing', quantity: 5, unit: 'pcs', unitPrice: 500, priceUnit: 'pcs' },
      { group: 'overhead', name: 'Gas & listrik', quantity: 1, unit: 'batch', unitPrice: 8500, priceUnit: 'batch' },
    ],
    outputQuantity: 10,
    outputUnit: 'porsi',
    roundingStep: 500,
    targetNet: 12000,
    ppnOnCommission: false,
    channels: clone(CHANNEL_DEFAULTS),
    updatedAt: Date.now(),
  };
}

function sampleTotebag() {
  return {
    id: 'contoh-totebag',
    name: 'Totebag Kanvas Custom',
    category: 'Fashion/Konveksi',
    costLines: [
      { group: 'bahan', name: 'Kain kanvas', quantity: 6, unit: 'm', unitPrice: 45000, priceUnit: 'm' },
      { group: 'bahan', name: 'Tali', quantity: 2, unit: 'lusin', unitPrice: 18000, priceUnit: 'lusin' },
      { group: 'bahan', name: 'Label & kancing', quantity: 1, unit: 'gross', unitPrice: 60000, priceUnit: 'gross' },
      { group: 'kemasan', name: 'Plastik OPP', quantity: 20, unit: 'pcs', unitPrice: 500, priceUnit: 'pcs' },
      { group: 'kemasan', name: 'Kartu label', quantity: 20, unit: 'lembar', unitPrice: 750, priceUnit: 'lembar' },
      { group: 'overhead', name: 'Listrik & jahit', quantity: 1, unit: 'batch', unitPrice: 25000, priceUnit: 'batch' },
    ],
    outputQuantity: 20,
    outputUnit: 'pcs',
    roundingStep: 1000,
    targetNet: 25000,
    ppnOnCommission: false,
    channels: clone(CHANNEL_DEFAULTS),
    updatedAt: Date.now(),
  };
}

let toastTimer = null;
function toast(message, isError = false) {
  const node = document.getElementById('toast');
  node.textContent = message;
  node.className = `toast show${isError ? ' error' : ''}`;
  clearTimeout(toastTimer);
  toastTimer = setTimeout(() => { node.className = 'toast'; }, 4200);
}

async function persist() {
  try {
    await invoke('write_store', { contents: JSON.stringify(state.products) });
  } catch (e) {
    toast(String(e), true);
  }
}

async function recompute() {
  state.hppCache = new Map();
  for (const p of state.products) {
    try {
      state.hppCache.set(p.id, await invoke('calculate_hpp', { input: toHppInput(p) }));
    } catch {
      state.hppCache.delete(p.id);
    }
  }
  const p = currentProduct();
  state.result = p ? state.hppCache.get(p.id) || null : null;
  state.error = state.result ? null : 'Periksa input produk.';
}

function dangerSummary() {
  const r = state.result;
  const warnings = r ? r.channels.filter((c) => c.warning).length : 0;
  return Boolean(state.error || warnings > 0);
}

function syncTabs() {
  document.querySelectorAll('.tab').forEach((b) => {
    const active = b.dataset.tab === state.tab;
    b.classList.toggle('active', active);
    if (active) b.setAttribute('aria-current', 'page');
    else b.removeAttribute('aria-current');
  });
}

function refreshFragments() {
  const topbar = document.getElementById('topbar-product');
  const p = currentProduct();
  if (topbar) topbar.textContent = p ? p.name || 'Tanpa nama' : '';
  const summary = document.getElementById('summary-card');
  if (summary && state.tab === 'hitung') {
    summary.replaceChildren(...headlineChildren());
    summary.classList.toggle('danger-border', dangerSummary());
  }
  const channels = document.getElementById('channels-card');
  if (channels && state.tab === 'kanal') channels.replaceChildren(...channelSectionChildren());
  syncTabs();
}

function render() {
  const view = document.getElementById('view');
  view.replaceChildren();
  const topbar = document.getElementById('topbar-product');
  const p = currentProduct();
  if (topbar) topbar.textContent = p ? p.name || 'Tanpa nama' : '';
  syncTabs();
  if (state.tab === 'hitung') view.append(...hitungChildren());
  else if (state.tab === 'kanal') view.append(...kanalChildren());
  else if (state.tab === 'produk') view.append(...produkChildren());
  else view.append(...dataChildren());
}

function headlineChildren() {
  const p = currentProduct();
  const r = state.result;
  const warnings = r ? r.channels.filter((c) => c.warning).length : 0;
  return [
    el('span', { class: 'tag', text: `HPP per ${p.outputUnit || 'unit'}` }),
    el('div', { class: 'hpp-amount', text: r ? rupiahDesimal(r.hppPerUnit) : '—' }),
    el('div', { class: 'tiny', text: r
      ? `Total batch ${rupiah(r.totals.batch)} · Bahan ${rupiah(r.totals.bahan)} · Kemasan ${rupiah(r.totals.kemasan)} · Overhead ${rupiah(r.totals.overhead)}`
      : 'Total batch —' }),
    state.error
      ? el('div', { class: 'alert danger', text: state.error })
      : warnings
        ? el('div', { class: 'alert danger', text: `${warnings} kanal punya uang bersih di bawah HPP + 15%. Naikkan target atau cek komisi.` })
        : el('div', { class: 'alert safe', text: 'Margin aman di semua kanal ✓' }),
  ];
}

function formatQty(value) {
  const val = Number(value) || 0;
  return val === Math.round(val) ? String(Math.round(val)) : String(Math.round(val * 100) / 100).replace('.', ',');
}

function qtyStep(unit) {
  return unit === 'g' || unit === 'ml' || unit === 'cm' ? 50 : 1;
}

function outputStep(unit) {
  return unit === 'porsi' || unit === 'pcs' ? 1 : 0.5;
}

function stepperNode(value, step, dataset, label = 'Jumlah') {
  const valNode = el('input', {
    type: 'number', step: 'any', min: '0', class: 'val',
    'aria-label': label, value: formatQty(value).replace(',', '.'), dataset,
  });
  const change = (delta) => {
    const current = Number(valNode.value) || 0;
    const next = Math.max(0, Math.round((current + delta) * 1000) / 1000);
    valNode.value = formatQty(next).replace(',', '.');
    applyDataset(dataset, next);
  };
  return el('div', { class: 'stepper' }, [
    el('button', { type: 'button', 'aria-label': `Kurangi ${label}`, text: '−', onclick: () => change(-step) }),
    valNode,
    el('button', { type: 'button', 'aria-label': `Tambah ${label}`, text: '+', onclick: () => change(step) }),
  ]);
}

async function applyDataset(ds, value) {
  const p = currentProduct();
  if (!p) return;
  if (ds.line !== undefined) {
    p.costLines[Number(ds.line)][ds.prop] = value;
    const sub = document.getElementById(`subtotal-${ds.line}`);
    if (sub) sub.textContent = `± ${rupiah(p.costLines[Number(ds.line)].quantity * p.costLines[Number(ds.line)].unitPrice)}`;
  } else if (ds.field) {
    p[ds.field] = value;
  }
  p.updatedAt = Date.now();
  await persist();
  await recompute();
  refreshFragments();
}

function unitSelect(value, dataset, label = 'Satuan') {
  const options = UNITS.includes(value) ? UNITS : [value, ...UNITS];
  return el('label', { class: 'field' }, [
    el('span', { text: label }),
    el('select', { dataset }, options.map((u) => el('option', { value: u, selected: u === value, text: u }))),
  ]);
}

function hitungChildren() {
  const p = currentProduct();
  if (!p) return [el('h1', { class: 'page-title', text: 'Belum ada produk' })];
  const step = outputStep(p.outputUnit);
  return [
    el('h1', { class: 'page-title', text: 'Hitung HPP' }),
    el('div', { class: 'identity-row' }, [
      el('label', { class: 'field grow' }, [
        el('span', { text: 'Nama produk' }),
        el('input', { type: 'text', value: p.name, dataset: { field: 'name' } }),
      ]),
      el('label', { class: 'field category-field' }, [
        el('span', { text: 'Kategori' }),
        el('select', { dataset: { field: 'category' } }, CATEGORIES.map((c) =>
          el('option', { value: c, selected: c === p.category, text: c }))),
      ]),
    ]),
    el('div', { class: `card${state.error ? ' danger-border' : ''}`, id: 'summary-card' }, headlineChildren()),
    el('div', { class: 'card' }, [
      el('div', { class: 'section-head' }, [el('h2', { text: 'Batch & target' })]),
      el('span', { class: 'field-label', text: 'Jumlah output per batch' }),
      el('div', { class: 'grid-2' }, [
        stepperNode(p.outputQuantity, step, { field: 'outputQuantity' }, 'Jumlah output'),
        unitSelect(p.outputUnit, { field: 'outputUnit' }, 'Satuan output'),
      ]),
      el('label', { class: 'field', style: 'margin-top:12px' }, [
        el('span', { text: 'Target uang bersih per unit (Rp)' }),
        el('input', { type: 'number', step: 'any', min: '0', value: p.targetNet, dataset: { field: 'targetNet' } }),
      ]),
      el('span', { class: 'field-label', text: 'Pembulatan harga ke atas' }),
      el('div', { class: 'chip-row' }, [500, 1000].map((s) =>
        el('button', {
          type: 'button', class: `chip${Number(p.roundingStep) === s ? ' selected' : ''}`,
          dataset: { action: 'rounding', step: String(s) }, text: `Rp ${s}`,
        }))),
      el('div', { class: 'switch-row' }, [
        el('div', {}, [
          el('div', { style: 'font-weight:700', text: 'PPN 11% atas komisi' }),
          el('div', { class: 'tiny', text: 'Bila kanal memungut PPN atas potongan.' }),
        ]),
        el('input', { type: 'checkbox', checked: p.ppnOnCommission, dataset: { field: 'ppnOnCommission' } }),
      ]),
    ]),
    el('div', { class: 'card' }, [
      el('div', { class: 'section-head' }, [
        el('h2', { text: `Daftar biaya (${p.costLines.length})` }),
        el('button', {
          type: 'button', class: 'pill pill-ghost pill-sm',
          dataset: { action: 'add-line', group: 'bahan' }, text: '+ Tambah biaya',
        }),
      ]),
      ...GROUPS.flatMap((g) => {
        const indexes = p.costLines.map((line, i) => (line.group === g.id ? i : -1)).filter((i) => i >= 0);
        return [
          el('div', { class: 'group-label', text: g.title }),
          ...indexes.map((i) => costLineNode(i, p.costLines[i])),
          ...(indexes.length ? [] : [el('p', { class: 'tiny', text: 'Belum ada baris.' })]),
        ];
      }),
    ]),
    el('div', { class: 'card' }, [
      el('div', { class: 'section-head' }, [el('h2', { text: 'Tempel catatan belanja' })]),
      el('p', { class: 'section-desc', text: 'Pemroses lokal (offline) membuat draf biaya. Baris yang tidak pasti ditandai perlu_cek.' }),
      el('button', {
        type: 'button', class: 'pill pill-ghost pill-sm',
        dataset: { action: 'paste-sheet' }, text: 'Tempel & buat draf',
      }),
    ]),
    el('button', {
      type: 'button', class: 'pill pill-primary',
      dataset: { action: 'calculate' }, text: 'Hitung & lihat kanal',
    }),
  ];
}

function costLineNode(index, line) {
  const sub = el('span', { class: 'tiny', id: `subtotal-${index}`, text: `± ${rupiah(line.quantity * line.unitPrice)}` });
  const step = qtyStep(line.unit);
  return el('div', { class: 'cost-row' }, [
    el('div', { class: 'cost-row-top' }, [
      el('label', { class: 'field grow' }, [
        el('span', { text: 'Nama item' }),
        el('input', { type: 'text', value: line.name, dataset: { line: index, prop: 'name' } }),
      ]),
      el('button', {
        type: 'button', class: 'icon-btn', title: 'Hapus baris',
        dataset: { action: 'remove-line', index: String(index) }, text: '×',
      }),
    ]),
    el('div', { class: 'grid-2' }, [
      stepperNode(line.quantity, step, { line: index, prop: 'quantity' }, `Jumlah ${line.name}`),
      unitSelect(line.unit, { line: index, prop: 'unit' }, 'Satuan'),
    ]),
    el('div', { class: 'grid-4', style: 'margin-top:10px' }, [
      el('label', { class: 'field', style: 'margin:0' }, [
        el('span', { text: 'Harga satuan (Rp)' }),
        el('input', { type: 'number', step: 'any', min: '0', value: line.unitPrice, dataset: { line: index, prop: 'unitPrice' } }),
      ]),
      unitSelect(line.priceUnit, { line: index, prop: 'priceUnit' }, 'per satuan'),
    ]),
    el('div', { class: 'cost-row-foot' }, [el('span', { text: 'Perkiraan (belum konversi)' }), sub]),
  ]);
}

function channelSectionChildren() {
  const p = currentProduct();
  const byId = new Map((state.result?.channels || []).map((r) => [r.id, r]));
  const list = el('div', { class: 'channel-list' });
  for (const ch of p.channels) {
    const r = byId.get(ch.id);
    const warn = Boolean(r?.warning);
    const cls = warn ? 'warn' : r && r.price > 0 ? 'safe' : '';
    list.append(el('div', { class: `channel-row ${cls}`, dataset: { action: 'edit-channel', id: ch.id } }, [
      el('div', {}, [
        el('div', { class: 'channel-name', text: ch.label }),
        el('div', {
          class: 'channel-sub',
          text: `${Math.round(ch.commissionRate * 100)}% + ${rupiah(ch.fixedFee)}${r ? ` · bersih ${rupiah(r.netReceived)}` : ''}${warn ? ' · peringatan margin' : ''}`,
        }),
      ]),
      el('div', { class: 'channel-price', text: r ? rupiah(r.price) : '—' }),
      el('div', { class: 'channel-actions' }, [
        el('button', {
          type: 'button', class: 'pill pill-ghost pill-sm', text: 'Ubah tarif',
        }),
      ]),
    ]));
  }
  return [
    el('div', { class: 'section-head' }, [el('h2', { text: 'Perbandingan kanal' })]),
    el('p', { class: 'section-desc', text: 'Ketuk kanal untuk mengubah komisi dan biaya tetap sesuai tarif tokomu.' }),
    list,
  ];
}

function kanalChildren() {
  const p = currentProduct();
  if (!p) return [el('h1', { class: 'page-title', text: 'Belum ada produk' })];
  return [
    el('h1', { class: 'page-title', text: 'Harga per kanal' }),
    el('div', { class: 'page-sub' }, [el('span', { text: p.name || 'Tanpa nama' })]),
    el('div', { class: `card${state.error ? ' danger-border' : ''}`, id: 'summary-card' }, headlineChildren()),
    el('div', { class: 'card', id: 'channels-card' }, channelSectionChildren()),
    el('button', {
      type: 'button', class: 'pill pill-ghost',
      dataset: { action: 'copy-summary' }, text: 'Salin ringkasan',
    }),
  ];
}

function produkChildren() {
  return [
    el('h1', { class: 'page-title', text: 'Produk' }),
    el('div', { class: 'page-sub', text: `${state.products.length} produk tersimpan lokal di komputer ini.` }),
    el('button', { type: 'button', class: 'pill pill-primary', dataset: { action: 'new-product' }, text: '+ Produk baru' }),
    el('div', { style: 'height:14px' }),
    ...state.products.map((p) => {
      const cached = state.hppCache.get(p.id);
      return el('div', { class: 'product-item' }, [
        el('div', { class: 'name' }, [
          el('span', { text: p.name || 'Tanpa nama' }),
          p.id === state.selectedId ? el('span', { class: 'category-chip', style: 'margin-left:8px', text: 'Aktif' }) : null,
        ]),
        el('div', { class: 'meta' }, [
          el('span', { text: `${p.category} · ${p.outputQuantity} ${p.outputUnit} / batch` }),
          el('span', { class: 'hpp', text: cached ? `${rupiahDesimal(cached.hppPerUnit)} / ${p.outputUnit}` : 'Periksa input' }),
        ]),
        el('div', { class: 'chip-row', style: 'margin-top:12px' }, [
          el('button', {
            type: 'button', class: 'pill pill-ghost pill-sm',
            dataset: { action: 'select-product', id: p.id }, text: 'Buka',
          }),
          el('button', {
            type: 'button', class: 'pill pill-ghost pill-sm',
            dataset: { action: 'duplicate', id: p.id }, text: 'Duplikat',
          }),
          el('button', {
            type: 'button', class: 'pill pill-danger pill-sm',
            dataset: { action: 'delete', id: p.id }, text: 'Hapus',
          }),
        ]),
      ]);
    }),
  ];
}

function dataChildren() {
  return [
    el('h1', { class: 'page-title', text: 'Data & cadangan' }),
    el('div', { class: 'page-sub', text: 'Semua data tetap di komputermu. Tanpa akun, tanpa internet.' }),
    el('div', { class: 'card' }, [
      el('div', { class: 'section-head' }, [el('h2', { text: 'Backup JSON' })]),
      el('p', { class: 'section-desc', text: 'Ekspor semua produk untuk disimpan di Documents/Valua, lalu impor kembali bila perlu.' }),
      el('div', { class: 'chip-row' }, [
        el('button', { type: 'button', class: 'pill pill-primary', style: 'width:auto', dataset: { action: 'export' }, text: 'Ekspor backup' }),
        el('button', { type: 'button', class: 'pill pill-ghost', dataset: { action: 'import' }, text: 'Impor backup' }),
      ]),
    ]),
    el('div', { class: 'card' }, [
      el('div', { class: 'section-head' }, [el('h2', { text: 'Tentang Valua' })]),
      el('p', { class: 'section-desc', text: 'Valua 1.0.0 · Gratis untuk UMKM' }),
      el('p', { class: 'tiny', text: 'Hitung HPP per unit, konversi satuan, dan bandingkan harga per kanal penjualan secara offline.' }),
    ]),
  ];
}

const AMBIGUOUS = ['ikat', 'pak', 'secukupnya', 'sejumput', 'sedikit', '?'];
const PACKAGING = ['cup', 'gelas', 'plastik', 'kantong', 'sedotan', 'box', 'karton', 'bubble', 'label', 'kertas', 'kemasan'];
const OVERHEAD = ['gas', 'listrik', 'sewa', 'ongkir', 'bensin', 'air', 'es', 'transport', 'overhead'];

function parsePaste(raw) {
  const text = raw.trim();
  if (text.length < 10 || text.length > 2000) {
    return { lines: [], error: 'Tempel 10–2.000 karakter catatan belanja.' };
  }
  const lines = [];
  for (const line of text.split(/[\r\n]+/).map((s) => s.trim())) {
    if (!line) continue;
    const lower = line.toLowerCase();
    if (['belanja', 'catatan belanja'].includes(lower) || /^(total|struk|tanggal)\b/.test(lower)) continue;
    const priceMatch = line.match(/(?:@|rp\s*)?([\d.]+)(?:\s*\/\s*([a-zA-Z]+))?\s*$/i);
    if (!priceMatch) continue;
    let prefix = line.slice(0, priceMatch.index).trim();
    const unitPrice = Number(priceMatch[1].replace(/[.,]/g, '')) || 0;
    let priceUnit = priceMatch[2] || null;
    const reasons = [];
    const qtyMatch = prefix.match(/(\d+(?:[.,]\d+)?)\s*([a-zA-Z]+)?\s*$/);
    let quantity = 1;
    let unit = null;
    if (qtyMatch) {
      quantity = Number(qtyMatch[1].replace(',', '.')) || 1;
      unit = qtyMatch[2] || null;
      prefix = prefix.slice(0, qtyMatch.index).trim();
    } else {
      reasons.push('jumlah tidak tertulis');
    }
    if (!unit || !UNITS.includes(unit)) {
      reasons.push(`satuan "${unit || '-'}" perlu diperiksa`);
      unit = unit || 'pcs';
    }
    if (!priceUnit || !UNITS.includes(priceUnit)) {
      if (priceUnit) reasons.push(`satuan harga "${priceUnit}" perlu diperiksa`);
      priceUnit = UNITS.includes(unit) ? unit : 'pcs';
    }
    if (AMBIGUOUS.some((w) => lower.includes(w))) reasons.push('kata tidak pasti (ikat/pak/secukupnya)');
    if (unitPrice <= 0) reasons.push('harga belum tertulis');
    const group = PACKAGING.some((w) => lower.includes(w))
      ? 'kemasan' : OVERHEAD.some((w) => lower.includes(w)) ? 'overhead' : 'bahan';
    lines.push({
      group, name: prefix || 'Item belum bernama', quantity, unit, unitPrice, priceUnit,
      needsCheck: reasons.length > 0, reason: reasons.length ? reasons.join('; ') : null,
    });
  }
  if (!lines.length) {
    return { lines: [], error: 'Tidak ada baris biaya yang terbaca. Contoh: "Kopi bubuk 250 g @96000/kg"' };
  }
  return { lines, error: null };
}

function renderPasteResult(host) {
  host.replaceChildren();
  if (state.pasteError) {
    host.append(el('div', { class: 'alert danger', text: state.pasteError }));
    return;
  }
  const drafts = state.pasteDraft;
  if (!drafts || !drafts.length) return;
  host.append(el('div', { class: 'section-desc', text: `${drafts.length} baris draf · periksa baris bertanda perlu_cek sebelum ditambahkan.` }));
  const list = el('div', { class: 'draft-list' });
  for (const d of drafts) {
    list.append(el('div', { class: `draft${d.needsCheck ? ' check' : ''}` }, [
      el('div', { class: 'draft-title' }, [
        el('span', { text: d.name }),
        d.needsCheck ? el('span', { class: 'warning', text: 'perlu_cek' }) : null,
      ]),
      el('div', { class: 'draft-meta', text: `${d.quantity} ${d.unit} × ${rupiah(d.unitPrice)}/${d.priceUnit} · ${d.group}` }),
      d.reason ? el('div', { class: 'draft-reason', text: d.reason }) : null,
    ]));
  }
  host.append(list, el('button', {
    type: 'button', class: 'pill pill-primary', style: 'width:auto',
    dataset: { action: 'apply-paste' }, text: 'Tambahkan draf ke produk',
  }));
}

function showPasteSheet() {
  const dialog = el('dialog', { style: 'max-width:520px;width:92%' });
  const textarea = el('textarea', { placeholder: 'Kopi bubuk 250 g @96000/kg\nGula pasir 500 g @14000/kg\nCup 10 pcs @1200/pcs' });
  const result = el('div');
  state.pasteDraft = null;
  state.pasteError = null;
  dialog.append(
    el('h2', { text: 'Tempel catatan belanja' }),
    el('p', { class: 'section-desc', text: 'Pemroses lokal (offline) membuat draf biaya. Baris yang tidak pasti ditandai perlu_cek.' }),
    textarea,
    el('div', { style: 'margin-top:12px' }, [
      el('button', {
        type: 'button', class: 'pill pill-ghost pill-sm',
        onclick: () => {
          const parsed = parsePaste(textarea.value);
          state.pasteDraft = parsed.lines;
          state.pasteError = parsed.error;
          renderPasteResult(result);
        },
        text: 'Buat draf',
      }),
    ]),
    result,
    el('div', { style: 'margin-top:14px;display:flex;justify-content:flex-end' }, [
      el('button', { type: 'button', class: 'pill pill-ghost pill-sm', onclick: () => dialog.close(), text: 'Tutup' }),
    ]),
  );
  dialog.addEventListener('close', () => dialog.remove());
  document.body.append(dialog);
  dialog.showModal();
}

async function showCalculatingAndChannels() {
  if (state.error) {
    toast(state.error, true);
    return;
  }
  const dialog = el('dialog', { class: 'calc-dialog', style: 'max-width:320px;width:86%' }, [
    el('div', { class: 'spinner', 'aria-hidden': 'true' }),
    el('div', { style: 'font-weight:800;font-size:17px', text: 'Menghitung…' }),
  ]);
  document.body.append(dialog);
  dialog.showModal();
  await new Promise((r) => setTimeout(r, 320));
  dialog.close();
  dialog.remove();
  state.tab = 'kanal';
  render();
}

function openChannelDialog(ch) {
  const dialog = el('dialog', { style: 'max-width:420px;width:92%' });
  const rate = el('input', { type: 'number', step: '0.1', min: '0', max: '99', value: Math.round(ch.commissionRate * 1000) / 10 });
  const fee = el('input', { type: 'number', step: '1', min: '0', value: ch.fixedFee });
  dialog.append(
    el('h2', { text: ch.label }),
    el('label', { class: 'field' }, [el('span', { text: 'Komisi (%)' }), rate]),
    el('label', { class: 'field' }, [el('span', { text: 'Biaya tetap (Rp per transaksi)' }), fee]),
    el('div', { class: 'chip-row', style: 'justify-content:flex-end;margin-top:12px' }, [
      el('button', { type: 'button', class: 'pill pill-ghost pill-sm', onclick: () => dialog.close(), text: 'Batal' }),
      el('button', {
        type: 'button', class: 'pill pill-primary', style: 'width:auto',
        onclick: async () => {
          const p = currentProduct();
          const target = p.channels.find((c) => c.id === ch.id);
          if (target) {
            target.commissionRate = Math.max(0, Math.min(0.99, (Number(rate.value) || 0) / 100));
            target.fixedFee = Math.max(0, Number(fee.value) || 0);
            p.updatedAt = Date.now();
            await persist();
            await recompute();
            refreshFragments();
          }
          dialog.close();
        },
        text: 'Simpan',
      }),
    ]),
  );
  dialog.addEventListener('close', () => dialog.remove());
  document.body.append(dialog);
  dialog.showModal();
}

function copySummary() {
  const p = currentProduct();
  const r = state.result;
  if (!r) return;
  const lines = [
    `Valua · ${p.name}`,
    `HPP per ${p.outputUnit}: ${rupiahDesimal(r.hppPerUnit)}`,
    `Total batch: ${rupiah(r.totals.batch)}`,
    `Target bersih: ${rupiah(p.targetNet)}`,
    'Harga jual per kanal:',
    ...r.channels.map((ch) => {
      const label = p.channels.find((c) => c.id === ch.id)?.label || ch.id;
      return `• ${label}: ${rupiah(ch.price)} (bersih ${rupiah(ch.netReceived)}${ch.warning ? ' · PERINGATAN MARGIN' : ''})`;
    }),
  ];
  navigator.clipboard.writeText(lines.join('\n'))
    .then(() => toast('Ringkasan disalin.'))
    .catch(() => toast('Gagal menyalin ke clipboard.', true));
}

document.querySelectorAll('.tab').forEach((btn) => {
  btn.addEventListener('click', () => {
    state.tab = btn.dataset.tab;
    render();
  });
});

document.getElementById('view').addEventListener('input', async (event) => {
  const target = event.target;
  const p = currentProduct();
  if (!p) return;
  const ds = target.dataset;
  if (ds.line !== undefined) {
    const index = Number(ds.line);
    const prop = ds.prop;
    p.costLines[index][prop] = prop === 'name' || prop === 'unit' || prop === 'priceUnit'
      ? target.value : Number(target.value) || 0;
    const sub = document.getElementById(`subtotal-${index}`);
    if (sub) sub.textContent = `± ${rupiah(p.costLines[index].quantity * p.costLines[index].unitPrice)}`;
    if (prop === 'unit') {
      const stepper = target.closest('.cost-row')?.querySelector('.stepper');
      if (stepper) stepper.replaceWith(stepperNode(p.costLines[index].quantity,
        qtyStep(p.costLines[index].unit), { line: index, prop: 'quantity' }, `Jumlah ${p.costLines[index].name}`));
    }
  } else if (ds.field) {
    const field = ds.field;
    p[field] = ['name', 'category', 'outputUnit'].includes(field)
      ? target.value
      : field === 'ppnOnCommission' ? target.checked : Number(target.value) || 0;
    if (field === 'outputUnit') {
      const stepper = document.querySelector('#view .card .stepper');
      if (stepper) stepper.replaceWith(stepperNode(p.outputQuantity,
        outputStep(p.outputUnit), { field: 'outputQuantity' }, 'Jumlah output'));
    }
  } else {
    return;
  }
  p.updatedAt = Date.now();
  await persist();
  await recompute();
  refreshFragments();
});

document.getElementById('view').addEventListener('change', (event) => {
  const t = event.target;
  if (t.tagName === 'SELECT' || t.type === 'checkbox') {
    t.dispatchEvent(new Event('input', { bubbles: true }));
  }
});

document.body.addEventListener('click', async (event) => {
  const btn = event.target.closest('[data-action]');
  if (!btn) return;
  const p = currentProduct();
  const action = btn.dataset.action;

  if (action === 'calculate') {
    await showCalculatingAndChannels();
    return;
  }
  if (action === 'paste-sheet') { showPasteSheet(); return; }
  if (action === 'copy-summary') { copySummary(); return; }
  if (action === 'export') { await exportBackup(); return; }
  if (action === 'import') { document.getElementById('import-file').click(); return; }
  if (action === 'new-product' || (!p && action === 'select-product')) { await addProduct(); return; }
  if (action === 'select-product') {
    state.selectedId = btn.dataset.id;
    state.tab = 'hitung';
    await recompute();
    render();
    return;
  }
  if (!p) return;

  if (action === 'add-line') {
    const group = btn.dataset.group;
    const unit = group === 'overhead' ? 'batch' : 'pcs';
    p.costLines.push({ group, name: 'Item baru', quantity: 1, unit, unitPrice: 0, priceUnit: unit });
    p.updatedAt = Date.now();
    await persist();
    await recompute();
    render();
  } else if (action === 'remove-line') {
    p.costLines.splice(Number(btn.dataset.index), 1);
    p.updatedAt = Date.now();
    await persist();
    await recompute();
    render();
  } else if (action === 'rounding') {
    p.roundingStep = Number(btn.dataset.step);
    p.updatedAt = Date.now();
    await persist();
    await recompute();
    render();
  } else if (action === 'apply-paste') {
    for (const d of state.pasteDraft || []) {
      p.costLines.push({
        group: d.group, name: d.name, quantity: d.quantity,
        unit: d.unit, unitPrice: d.unitPrice, priceUnit: d.priceUnit,
      });
    }
    state.pasteDraft = null;
    state.pasteError = null;
    p.updatedAt = Date.now();
    await persist();
    await recompute();
    render();
    btn.closest('dialog')?.close();
    toast(`${p.costLines.length} baris biaya kini ada. Periksa baris perlu_cek.`);
  } else if (action === 'edit-channel') {
    const ch = p.channels.find((c) => c.id === btn.dataset.id);
    if (ch) openChannelDialog(ch);
  } else if (action === 'duplicate') {
    const src = state.products.find((x) => x.id === btn.dataset.id) || p;
    const copy = { ...clone(src), id: uid(), name: `${src.name} (salinan)`, updatedAt: Date.now() };
    state.products.push(copy);
    state.selectedId = copy.id;
    state.tab = 'hitung';
    await persist();
    await recompute();
    render();
    toast('Produk diduplikat.');
  } else if (action === 'delete') {
    const src = state.products.find((x) => x.id === btn.dataset.id) || p;
    if (!confirm(`Hapus "${src.name}" dari komputer ini?`)) return;
    state.products = state.products.filter((x) => x.id !== src.id);
    state.selectedId = state.products[0]?.id || null;
    await persist();
    await recompute();
    render();
    toast('Produk dihapus.');
  }
});

async function addProduct() {
  const p = emptyProduct();
  state.products.push(p);
  state.selectedId = p.id;
  state.tab = 'hitung';
  await persist();
  await recompute();
  render();
}

async function exportBackup() {
  try {
    const backup = { schemaVersion: '1.0.0', exportedAt: Date.now(), products: state.products };
    const path = await invoke('export_backup', { contents: JSON.stringify(backup) });
    state.lastBackupPath = path;
    toast('Backup tersimpan di Documents/Valua.');
    await invoke('open_path', { path });
  } catch (e) {
    toast(String(e), true);
  }
}

document.getElementById('new-product').addEventListener('click', addProduct);

document.getElementById('import-file').addEventListener('change', async (event) => {
  const file = event.target.files?.[0];
  if (!file) return;
  try {
    const decoded = JSON.parse(await file.text());
    if (decoded.schemaVersion !== '1.0.0' || !Array.isArray(decoded.products)) {
      throw new Error('Format backup tidak dikenal.');
    }
    let added = 0;
    for (const item of decoded.products) {
      if (!item || typeof item.id !== 'string' || !Array.isArray(item.costLines)) continue;
      const index = state.products.findIndex((p) => p.id === item.id);
      if (index >= 0) state.products[index] = item;
      else { state.products.push(item); added++; }
    }
    if (!state.selectedId) state.selectedId = state.products[0]?.id || null;
    await persist();
    await recompute();
    render();
    toast(`Impor selesai: ${decoded.products.length} produk (${added} baru).`);
  } catch (e) {
    toast(String(e.message || e), true);
  } finally {
    event.target.value = '';
  }
});

async function init() {
  try {
    const raw = await invoke('read_store');
    const parsed = JSON.parse(raw);
    state.products = Array.isArray(parsed) ? parsed : [];
  } catch (e) {
    toast(`Gagal memuat data: ${e}`, true);
    state.products = [];
  }
  if (!state.products.length) {
    state.products = [sampleKopiSusu(), sampleTotebag()];
    await persist();
  }
  state.selectedId = state.products[0].id;
  await recompute();
  render();
}

init();
