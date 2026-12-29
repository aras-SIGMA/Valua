const invoke = (cmd, args = {}) => window.__TAURI_INTERNALS__.invoke(cmd, args);

const MAX_BACKUP_BYTES = 2 * 1024 * 1024;
const MAX_PRODUCTS = 500;
const MAX_MATERIALS = 500;
const MAX_COST_LINES = 200;
const MAX_CHANNELS = 50;
const MAX_TEXT_LEN = 120;
const MAX_PASTE_LINES = 100;
const MAX_PASTE_LINE_LEN = 300;
const VALID_GROUPS = new Set(['bahan', 'kemasan', 'overhead']);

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
  materials: [],
  selectedId: null,
  tab: 'hitung',
  channelMode: 'target',
  result: null,
  error: null,
  marketResult: null,
  marketError: null,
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
    marketPrice: 0,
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
    marketPrice: 15000,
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
    marketPrice: 30000,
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

function sanitizeMaterial(raw) {
  if (!raw || typeof raw !== 'object') return null;
  if (typeof raw.id !== 'string' || !raw.id.trim() || raw.id.length > MAX_TEXT_LEN) return null;
  if (!VALID_GROUPS.has(raw.group)) return null;
  const unitPrice = Number(raw.unitPrice);
  if (!Number.isFinite(unitPrice) || unitPrice < 0) return null;
  if (typeof raw.priceUnit !== 'string' || !raw.priceUnit || raw.priceUnit.length > 24) return null;
  return {
    id: raw.id.trim(),
    name: typeof raw.name === 'string' && raw.name.trim() ? raw.name.trim().slice(0, MAX_TEXT_LEN) : 'Bahan',
    group: raw.group,
    unitPrice,
    priceUnit: raw.priceUnit,
    updatedAt: Number.isFinite(Number(raw.updatedAt)) ? Math.trunc(Number(raw.updatedAt)) : Date.now(),
  };
}

function sanitizeProduct(raw) {
  if (!raw || typeof raw !== 'object') return null;
  if (typeof raw.id !== 'string' || !raw.id.trim() || raw.id.length > MAX_TEXT_LEN) return null;
  if (!Array.isArray(raw.costLines) || raw.costLines.length > MAX_COST_LINES) return null;
  if (raw.channels !== undefined && (!Array.isArray(raw.channels) || raw.channels.length > MAX_CHANNELS)) return null;

  const costLines = [];
  for (const line of raw.costLines) {
    if (!line || typeof line !== 'object' || !VALID_GROUPS.has(line.group)) return null;
    const quantity = Number(line.quantity);
    const unitPrice = Number(line.unitPrice);
    if (!Number.isFinite(quantity) || !Number.isFinite(unitPrice) || quantity < 0 || unitPrice < 0) return null;
    if (typeof line.unit !== 'string' || !line.unit || line.unit.length > 24) return null;
    if (typeof line.priceUnit !== 'string' || !line.priceUnit || line.priceUnit.length > 24) return null;
    costLines.push({
      group: line.group,
      name: typeof line.name === 'string' ? line.name.slice(0, MAX_TEXT_LEN) : 'Item',
      quantity,
      unit: line.unit,
      unitPrice,
      priceUnit: line.priceUnit,
      ...(typeof line.materialId === 'string' && line.materialId.trim() && line.materialId.length <= MAX_TEXT_LEN
        ? { materialId: line.materialId.trim() }
        : {}),
    });
  }

  let channels = clone(CHANNEL_DEFAULTS);
  if (Array.isArray(raw.channels) && raw.channels.length > 0) {
    const parsedChannels = [];
    for (const ch of raw.channels) {
      if (!ch || typeof ch !== 'object' || typeof ch.id !== 'string' || !ch.id || ch.id.length > 48) return null;
      const commissionRate = Number(ch.commissionRate);
      const fixedFee = Number(ch.fixedFee);
      if (!Number.isFinite(commissionRate) || !Number.isFinite(fixedFee)) return null;
      parsedChannels.push({
        id: ch.id,
        label: typeof ch.label === 'string' && ch.label ? ch.label.slice(0, MAX_TEXT_LEN) : ch.id,
        commissionRate,
        fixedFee,
      });
    }
    channels = parsedChannels;
  }

  const outputQuantity = Number(raw.outputQuantity);
  const roundingStep = Number(raw.roundingStep);
  const targetNet = Number(raw.targetNet);
  const marketPrice = raw.marketPrice === undefined ? 0 : Number(raw.marketPrice);
  if (
    !Number.isFinite(outputQuantity) ||
    !Number.isFinite(roundingStep) ||
    !Number.isFinite(targetNet) ||
    !Number.isFinite(marketPrice) ||
    marketPrice < 0
  ) {
    return null;
  }

  return {
    id: raw.id.trim(),
    name: typeof raw.name === 'string' ? raw.name.slice(0, MAX_TEXT_LEN) : 'Produk',
    category: typeof raw.category === 'string' && CATEGORIES.includes(raw.category) ? raw.category : 'Lainnya',
    costLines,
    outputQuantity,
    outputUnit: typeof raw.outputUnit === 'string' && raw.outputUnit && raw.outputUnit.length <= 24 ? raw.outputUnit : 'porsi',
    roundingStep: Math.trunc(roundingStep),
    targetNet,
    marketPrice,
    ppnOnCommission: Boolean(raw.ppnOnCommission),
    channels,
    updatedAt: Number.isFinite(Number(raw.updatedAt)) ? Math.trunc(Number(raw.updatedAt)) : Date.now(),
  };
}

let persistInFlight = false;
let persistQueued = false;
async function persist() {
  if (persistInFlight) {
    persistQueued = true;
    return;
  }
  persistInFlight = true;
  try {
    do {
      persistQueued = false;
      await invoke('write_store', { contents: JSON.stringify(state.products) });
    } while (persistQueued);
  } catch (e) {
    toast(String(e), true);
  } finally {
    persistInFlight = false;
  }
}

let persistMaterialsInFlight = false;
let persistMaterialsQueued = false;
async function persistMaterials() {
  if (persistMaterialsInFlight) {
    persistMaterialsQueued = true;
    return;
  }
  persistMaterialsInFlight = true;
  try {
    do {
      persistMaterialsQueued = false;
      await invoke('write_materials', { contents: JSON.stringify(state.materials) });
    } while (persistMaterialsQueued);
  } catch (e) {
    toast(String(e), true);
  } finally {
    persistMaterialsInFlight = false;
  }
}

async function applyMaterialCascade(material) {
  let affected = 0;
  for (const p of state.products) {
    let touched = false;
    for (const line of p.costLines) {
      if (line.materialId === material.id) {
        line.unitPrice = material.unitPrice;
        line.priceUnit = material.priceUnit;
        touched = true;
      }
    }
    if (touched) {
      p.updatedAt = Date.now();
      affected++;
    }
  }
  await persistMaterials();
  if (affected > 0) await persist();
  await recompute();
  let warned = 0;
  for (const p of state.products) {
    const uses = p.costLines.some((l) => l.materialId === material.id);
    const cached = state.hppCache.get(p.id);
    if (uses && cached?.channels?.some((c) => c.warning)) warned++;
  }
  return { affected, warned };
}

async function unlinkMaterialFromProducts(materialId) {
  let unlinked = 0;
  for (const p of state.products) {
    let touched = false;
    for (const line of p.costLines) {
      if (line.materialId === materialId) {
        delete line.materialId;
        touched = true;
        unlinked++;
      }
    }
    if (touched) p.updatedAt = Date.now();
  }
  state.materials = state.materials.filter((m) => m.id !== materialId);
  await persistMaterials();
  if (unlinked > 0) await persist();
  return unlinked;
}

async function recompute(onlyId = null) {
  const targets = onlyId
    ? state.products.filter((p) => p.id === onlyId)
    : state.products;
  if (!onlyId) state.hppCache = new Map();
  let lastErr = null;
  for (const p of targets) {
    try {
      state.hppCache.set(p.id, await invoke('calculate_hpp', { input: toHppInput(p) }));
    } catch (e) {
      state.hppCache.delete(p.id);
      if (p.id === state.selectedId) lastErr = String(e?.message || e || '');
    }
  }
  const p = currentProduct();
  state.result = p ? state.hppCache.get(p.id) || null : null;
  state.error = state.result
    ? null
    : (lastErr ? `Periksa input produk. ${lastErr}` : 'Periksa input produk.');

  if (p && state.channelMode === 'market') {
    const sellingPrice = Number(p.marketPrice) || 0;
    if (sellingPrice > 0) {
      try {
        state.marketResult = await invoke('evaluate_market_price', {
          input: toHppInput(p),
          sellingPrice,
        });
        state.marketError = null;
      } catch (e) {
        state.marketResult = null;
        state.marketError = String(e?.message || e || 'Periksa harga jual pasar.');
      }
    } else {
      state.marketResult = null;
      state.marketError = 'Masukkan harga jual pasar lebih dari Rp 0.';
    }
  } else {
    state.marketResult = null;
    state.marketError = null;
  }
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
  if (summary && (state.tab === 'hitung' || state.tab === 'kanal')) {
    summary.replaceChildren(...headlineChildren());
    summary.classList.toggle('danger-border', dangerSummary());
  }
  const channelsList = document.getElementById('channels-list-host');
  if (channelsList && state.tab === 'kanal') {
    channelsList.replaceChildren(...channelListChildren());
  }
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
  else if (state.tab === 'bahan') view.append(...bahanChildren());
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

function stepperNode(value, step, dataset, label = 'Jumlah', id = null) {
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
  return el('div', { class: 'stepper', ...(id ? { id } : {}) }, [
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
  await recompute(p.id);
  refreshFragments();
}

function unitSelect(value, dataset, label = 'Satuan') {
  const options = UNITS.includes(value) ? UNITS : [value, ...UNITS];
  return el('label', { class: 'field' }, [
    el('span', { text: label }),
    el('select', { dataset }, options.map((u) => el('option', { value: u, selected: u === value, text: u }))),
  ]);
}

function stepHeading(num, title) {
  return el('div', { class: 'step-heading' }, [
    el('span', { class: 'step-num', 'aria-hidden': 'true', text: String(num) }),
    el('h2', { text: title }),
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
        el('input', { type: 'text', maxlength: String(MAX_TEXT_LEN), value: p.name, dataset: { field: 'name' } }),
      ]),
      el('label', { class: 'field category-field' }, [
        el('span', { text: 'Kategori' }),
        el('select', { dataset: { field: 'category' } }, CATEGORIES.map((c) =>
          el('option', { value: c, selected: c === p.category, text: c }))),
      ]),
    ]),
    el('div', { class: `card${dangerSummary() ? ' danger-border' : ''}`, id: 'summary-card' }, headlineChildren()),
    el('div', { class: 'card' }, [
      el('div', { class: 'section-head' }, [
        stepHeading(1, `Catat biaya produksi (${p.costLines.length})`),
        el('button', {
          type: 'button', class: 'pill pill-ghost pill-sm',
          dataset: { action: 'paste-sheet' }, text: 'Tempel catatan',
        }),
      ]),
      el('p', {
        class: 'section-desc',
        text: 'Masukkan semua biaya dalam satu kali produksi (batch): bahan baku, kemasan/packing, dan overhead.',
      }),
      ...GROUPS.flatMap((g) => {
        const indexes = p.costLines.map((line, i) => (line.group === g.id ? i : -1)).filter((i) => i >= 0);
        return [
          el('div', { class: 'group-head' }, [
            el('div', { class: 'group-label', text: g.title }),
            el('button', {
              type: 'button', class: 'pill pill-ghost pill-sm',
              dataset: { action: 'add-line', group: g.id }, text: `+ ${g.title.split(' ')[0]}`,
            }),
          ]),
          ...indexes.map((i) => costLineNode(i, p.costLines[i])),
          ...(indexes.length ? [] : [el('p', { class: 'tiny', text: 'Belum ada baris di kelompok ini.' })]),
        ];
      }),
    ]),
    el('div', { class: 'card' }, [
      el('div', { class: 'section-head' }, [stepHeading(2, 'Hasil produksi (output per batch)')]),
      el('p', {
        class: 'section-desc',
        text: 'Dari total biaya di atas, berapa porsi, pcs, atau paket yang dihasilkan?',
      }),
      el('div', { class: 'grid-2' }, [
        el('div', {}, [
          el('span', { class: 'field-label', text: 'Jumlah hasil' }),
          stepperNode(p.outputQuantity, step, { field: 'outputQuantity' }, 'Jumlah output', 'output-stepper'),
        ]),
        unitSelect(p.outputUnit, { field: 'outputUnit' }, 'Satuan output'),
      ]),
    ]),
    el('div', { class: 'card' }, [
      el('div', { class: 'section-head' }, [stepHeading(3, 'Target untung & aturan harga')]),
      el('label', { class: 'field' }, [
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
          el('div', { class: 'tiny', text: 'Aktifkan bila ojol/marketplace memungut PPN atas potongan.' }),
        ]),
        el('input', { type: 'checkbox', checked: p.ppnOnCommission, dataset: { field: 'ppnOnCommission' } }),
      ]),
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
        el('input', { type: 'text', maxlength: String(MAX_TEXT_LEN), value: line.name, dataset: { line: index, prop: 'name' } }),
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
    el('div', { class: 'cost-row-master' }, line.materialId
      ? [
          el('span', { class: 'badge-master', text: 'Tertaut Master' }),
          el('button', {
            type: 'button',
            class: 'pill pill-ghost pill-sm',
            dataset: { action: 'unlink-line', index: String(index) },
            text: 'Lepas tautan',
          }),
        ]
      : [
          el('button', {
            type: 'button',
            class: 'pill pill-primary pill-sm',
            dataset: { action: 'save-line-master', index: String(index) },
            text: 'Simpan ke Master',
          }),
          state.materials.length > 0
            ? el('button', {
                type: 'button',
                class: 'pill pill-ghost pill-sm',
                dataset: { action: 'pick-line-master', index: String(index) },
                text: 'Ambil dari Master',
              })
            : null,
        ]),
  ]);
}

function channelListChildren() {
  const p = currentProduct();
  const isMarket = state.channelMode === 'market';
  if (isMarket && state.marketError) {
    return [el('div', { class: 'alert danger', text: state.marketError })];
  }
  const byId = new Map(
    ((isMarket ? state.marketResult?.channels : state.result?.channels) || []).map((r) => [r.id, r]),
  );
  const list = el('div', { class: 'channel-list' });
  for (const ch of p.channels) {
    const r = byId.get(ch.id);
    const warn = Boolean(r?.warning);
    const cls = warn ? 'warn' : r ? 'safe' : '';
    const subText = isMarket
      ? `${Math.round(ch.commissionRate * 100)}% + ${rupiah(ch.fixedFee)}${
          r
            ? ` · untung ${rupiah(r.profit)} (${r.marginPercent.toFixed(1).replace('.', ',')}%)`
            : ''
        }${warn ? ' · peringatan margin' : ''}`
      : `${Math.round(ch.commissionRate * 100)}% + ${rupiah(ch.fixedFee)}${
          r ? ` · bersih ${rupiah(r.netReceived)}` : ''
        }${warn ? ' · peringatan margin' : ''}`;
    const primaryAmount = isMarket
      ? (r ? rupiah(r.netReceived) : '—')
      : (r ? rupiah(r.price) : '—');
    list.append(el('div', { class: `channel-row ${cls}`, dataset: { action: 'edit-channel', id: ch.id } }, [
      el('div', {}, [
        el('div', { class: 'channel-name', text: ch.label }),
        el('div', { class: 'channel-sub', text: subText }),
      ]),
      el('div', { class: 'channel-price', text: primaryAmount }),
      el('div', { class: 'channel-actions' }, [
        el('button', {
          type: 'button', class: 'pill pill-ghost pill-sm', text: 'Ubah tarif',
        }),
      ]),
    ]));
  }
  return [list];
}

function channelSectionChildren() {
  const p = currentProduct();
  const isMarket = state.channelMode === 'market';
  return [
    el('div', { class: 'section-head' }, [el('h2', { text: 'Perbandingan kanal' })]),
    el('div', { class: 'chip-row', style: 'margin-bottom:14px' }, [
      el('button', {
        type: 'button',
        class: `chip${!isMarket ? ' selected' : ''}`,
        dataset: { action: 'channel-mode', mode: 'target' },
        text: 'Target untung',
      }),
      el('button', {
        type: 'button',
        class: `chip${isMarket ? ' selected' : ''}`,
        dataset: { action: 'channel-mode', mode: 'market' },
        text: 'Cek harga pasar',
      }),
    ]),
    isMarket
      ? el('label', { class: 'field' }, [
          el('span', { text: 'Harga jual pasar / kompetitor (Rp)' }),
          el('input', {
            type: 'number',
            step: '500',
            min: '0',
            value: p.marketPrice || '',
            placeholder: 'Contoh: 15000',
            dataset: { field: 'marketPrice' },
          }),
        ])
      : null,
    el('p', {
      class: 'section-desc',
      text: isMarket
        ? 'Angka di kanan menunjukkan uang bersih diterima setelah potongan. Ketuk kanal untuk ubah tarif.'
        : 'Ketuk kanal untuk mengubah komisi dan biaya tetap sesuai tarif tokomu.',
    }),
    el('div', { id: 'channels-list-host' }, channelListChildren()),
  ].filter(Boolean);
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
      const hasWarning = Boolean(cached?.channels?.some((c) => c.warning));
      return el('div', { class: 'product-item' }, [
        el('div', { class: 'name' }, [
          el('span', { text: p.name || 'Tanpa nama' }),
          p.id === state.selectedId ? el('span', { class: 'category-chip', text: 'Aktif' }) : null,
          hasWarning ? el('span', { class: 'badge-danger', text: 'Margin tipis' }) : null,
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

function bahanChildren() {
  return [
    el('h1', { class: 'page-title', text: 'Master Bahan' }),
    el('div', {
      class: 'page-sub',
      text: `${state.materials.length} bahan tersimpan. Ubah harga sekali, semua produk tertaut otomatis terhitung ulang.`,
    }),
    el('button', {
      type: 'button',
      class: 'pill pill-primary',
      dataset: { action: 'new-material' },
      text: '+ Tambah bahan',
    }),
    el('div', { style: 'height:14px' }),
    ...(state.materials.length
      ? state.materials.map((m) => {
          const usedCount = state.products.filter((p) => p.costLines.some((l) => l.materialId === m.id)).length;
          return el('div', { class: 'product-item' }, [
            el('div', { class: 'name' }, [
              el('span', { text: m.name }),
              el('span', { class: 'category-chip', text: m.group }),
            ]),
            el('div', { class: 'meta' }, [
              el('span', { text: `Dipakai ${usedCount} produk` }),
              el('span', { class: 'hpp', text: `${rupiah(m.unitPrice)} / ${m.priceUnit}` }),
            ]),
            el('div', { class: 'chip-row', style: 'margin-top:12px' }, [
              el('button', {
                type: 'button',
                class: 'pill pill-ghost pill-sm',
                dataset: { action: 'edit-material', id: m.id },
                text: 'Ubah harga',
              }),
              el('button', {
                type: 'button',
                class: 'pill pill-danger pill-sm',
                dataset: { action: 'delete-material', id: m.id },
                text: 'Hapus',
              }),
            ]),
          ]);
        })
      : [
          el('div', { class: 'card' }, [
            el('p', {
              class: 'section-desc',
              style: 'margin:0',
              text: 'Belum ada bahan di Master. Tambahkan bahan di sini atau tekan "Simpan ke Master" pada baris biaya produk.',
            }),
          ]),
        ]),
  ];
}

function dataChildren() {
  return [
    el('h1', { class: 'page-title', text: 'Data & cadangan' }),
    el('div', { class: 'page-sub', text: 'Semua data tetap di komputermu. Tanpa akun, tanpa internet.' }),
    el('div', { class: 'card' }, [
      el('div', { class: 'section-head' }, [el('h2', { text: 'Cadangan & Pindah Data' })]),
      el('p', { class: 'section-desc', text: 'Simpan salinan daftar produk dan Master Bahan ke satu file di Documents/Valua agar aman saat pindah komputer.' }),
      el('div', { class: 'chip-row' }, [
        el('button', { type: 'button', class: 'pill pill-primary', style: 'width:auto', dataset: { action: 'export' }, text: 'Simpan Salinan Data' }),
        el('button', { type: 'button', class: 'pill pill-ghost', dataset: { action: 'import' }, text: 'Muat Salinan Data' }),
      ]),
    ]),
    el('div', { class: 'card' }, [
      el('div', { class: 'section-head' }, [el('h2', { text: 'Tentang Valua' })]),
      el('p', { class: 'section-desc', text: 'Valua 1.1.0-beta · Gratis untuk UMKM' }),
      el('p', { class: 'tiny', text: 'Hitung HPP per unit, bank harga bahan, cek harga pasar, dan bandingkan kanal penjualan secara offline.' }),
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
  const splitLines = text.split(/[\r\n]+/);
  if (splitLines.length > MAX_PASTE_LINES) {
    return { lines: [], error: `Catatan terlalu panjang (maksimal ${MAX_PASTE_LINES} baris).` };
  }
  const lines = [];
  for (const rawLine of splitLines) {
    const line = rawLine.trim();
    if (!line || line.length > MAX_PASTE_LINE_LEN) continue;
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
  const textarea = el('textarea', {
    maxlength: '2000',
    placeholder: 'Kopi bubuk 250 g @96000/kg\nGula pasir 500 g @14000/kg\nCup 10 pcs @1200/pcs',
  });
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

function openMaterialDialog(existing = null) {
  const dialog = el('dialog', { style: 'max-width:440px;width:92%' });
  const nameInput = el('input', {
    type: 'text',
    maxlength: String(MAX_TEXT_LEN),
    value: existing ? existing.name : '',
    placeholder: 'Contoh: Gula pasir',
  });
  const groupSelect = el('select', { value: existing?.group || 'bahan' }, GROUPS.map((g) =>
    el('option', { value: g.id, selected: (existing?.group || 'bahan') === g.id, text: g.title })));
  const priceInput = el('input', {
    type: 'number',
    step: 'any',
    min: '0',
    value: existing ? existing.unitPrice : '',
    placeholder: 'Contoh: 16000',
  });
  const unitSelectEl = el('select', { value: existing?.priceUnit || 'kg' }, UNITS.map((u) =>
    el('option', { value: u, selected: (existing?.priceUnit || 'kg') === u, text: u })));

  dialog.append(
    el('h2', { text: existing ? 'Ubah Master Bahan' : 'Tambah Master Bahan' }),
    el('label', { class: 'field' }, [el('span', { text: 'Nama bahan' }), nameInput]),
    el('label', { class: 'field' }, [el('span', { text: 'Kelompok' }), groupSelect]),
    el('div', { class: 'grid-2' }, [
      el('label', { class: 'field' }, [el('span', { text: 'Harga satuan (Rp)' }), priceInput]),
      el('label', { class: 'field' }, [el('span', { text: 'per satuan' }), unitSelectEl]),
    ]),
    el('div', { class: 'chip-row', style: 'justify-content:flex-end;margin-top:12px' }, [
      el('button', { type: 'button', class: 'pill pill-ghost pill-sm', onclick: () => dialog.close(), text: 'Batal' }),
      el('button', {
        type: 'button',
        class: 'pill pill-primary',
        style: 'width:auto',
        onclick: async () => {
          const name = nameInput.value.trim().slice(0, MAX_TEXT_LEN);
          const unitPrice = Number(priceInput.value);
          if (!name || !Number.isFinite(unitPrice) || unitPrice < 0) {
            toast('Isi nama bahan dan harga satuan yang valid.', true);
            return;
          }
          if (existing) {
            existing.name = name;
            existing.group = groupSelect.value;
            existing.unitPrice = unitPrice;
            existing.priceUnit = unitSelectEl.value;
            existing.updatedAt = Date.now();
            const { affected, warned } = await applyMaterialCascade(existing);
            render();
            dialog.close();
            toast(
              affected > 0
                ? `Harga bahan diperbarui · ${affected} produk terhitung ulang${warned > 0 ? ` (${warned} margin tipis)` : ''}.`
                : 'Master bahan diperbarui.',
            );
          } else {
            if (state.materials.length >= MAX_MATERIALS) {
              toast(`Maksimal ${MAX_MATERIALS} master bahan.`, true);
              return;
            }
            state.materials.push({
              id: `mat-${uid()}`,
              name,
              group: groupSelect.value,
              unitPrice,
              priceUnit: unitSelectEl.value,
              updatedAt: Date.now(),
            });
            await persistMaterials();
            render();
            dialog.close();
            toast('Master bahan ditambahkan.');
          }
        },
        text: 'Simpan',
      }),
    ]),
  );
  dialog.addEventListener('close', () => dialog.remove());
  document.body.append(dialog);
  dialog.showModal();
}

function openPickMaterialDialog(lineIndex) {
  const p = currentProduct();
  if (!p || !p.costLines[lineIndex]) return;
  const dialog = el('dialog', { style: 'max-width:440px;width:92%' });
  dialog.append(
    el('h2', { text: 'Ambil dari Master Bahan' }),
    el('div', { class: 'draft-list' }, state.materials.map((m) =>
      el('button', {
        type: 'button',
        class: 'product-item',
        style: 'margin:0',
        onclick: async () => {
          const line = p.costLines[lineIndex];
          line.name = m.name;
          line.group = m.group;
          line.unitPrice = m.unitPrice;
          line.priceUnit = m.priceUnit;
          line.materialId = m.id;
          p.updatedAt = Date.now();
          await persist();
          await recompute(p.id);
          render();
          dialog.close();
          toast(`Tertaut ke Master: ${m.name}.`);
        },
      }, [
        el('div', { class: 'name', text: m.name }),
        el('div', { class: 'meta' }, [
          el('span', { text: m.group }),
          el('span', { class: 'hpp', text: `${rupiah(m.unitPrice)} / ${m.priceUnit}` }),
        ]),
      ]),
    )),
    el('div', { style: 'margin-top:12px;display:flex;justify-content:flex-end' }, [
      el('button', { type: 'button', class: 'pill pill-ghost pill-sm', onclick: () => dialog.close(), text: 'Tutup' }),
    ]),
  );
  dialog.addEventListener('close', () => dialog.remove());
  document.body.append(dialog);
  dialog.showModal();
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
            await recompute(p.id);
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
  const isMarket = state.channelMode === 'market';
  const r = isMarket ? state.marketResult : state.result;
  if (!r) return;
  const lines = isMarket
    ? [
        `Valua · ${p.name} (Cek Harga Pasar)`,
        `HPP per ${p.outputUnit}: ${rupiahDesimal(r.hppPerUnit)}`,
        `Harga jual pasar: ${rupiah(r.sellingPrice)}`,
        'Hasil bersih & margin per kanal:',
        ...r.channels.map((ch) => {
          const label = p.channels.find((c) => c.id === ch.id)?.label || ch.id;
          return `• ${label}: bersih ${rupiah(ch.netReceived)} · untung ${rupiah(ch.profit)} (${ch.marginPercent.toFixed(1).replace('.', ',')}%${ch.warning ? ' · PERINGATAN MARGIN' : ''})`;
        }),
      ]
    : [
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
    p.costLines[index][prop] = prop === 'name'
      ? target.value.slice(0, MAX_TEXT_LEN)
      : prop === 'unit' || prop === 'priceUnit'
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
    p[field] = field === 'name'
      ? target.value.slice(0, MAX_TEXT_LEN)
      : ['category', 'outputUnit'].includes(field)
        ? target.value
        : field === 'ppnOnCommission' ? target.checked : Number(target.value) || 0;
    if (field === 'outputUnit') {
      const stepper = document.getElementById('output-stepper');
      if (stepper) stepper.replaceWith(stepperNode(p.outputQuantity,
        outputStep(p.outputUnit), { field: 'outputQuantity' }, 'Jumlah output', 'output-stepper'));
    }
  } else {
    return;
  }
  p.updatedAt = Date.now();
  await persist();
  await recompute(p.id);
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
  if (action === 'channel-mode') {
    state.channelMode = btn.dataset.mode === 'market' ? 'market' : 'target';
    if (state.channelMode === 'market' && p && !(Number(p.marketPrice) > 0)) {
      p.marketPrice = Number(p.targetNet) > 0 ? Number(p.targetNet) : 0;
    }
    await recompute(p?.id || null);
    render();
    return;
  }
  if (action === 'paste-sheet') { showPasteSheet(); return; }
  if (action === 'copy-summary') { copySummary(); return; }
  if (action === 'export') { await exportBackup(); return; }
  if (action === 'import') { document.getElementById('import-file').click(); return; }
  if (action === 'new-material') { openMaterialDialog(null); return; }
  if (action === 'edit-material') {
    const m = state.materials.find((x) => x.id === btn.dataset.id);
    if (m) openMaterialDialog(m);
    return;
  }
  if (action === 'delete-material') {
    const m = state.materials.find((x) => x.id === btn.dataset.id);
    if (!m || !confirm(`Hapus "${m.name}" dari Master Bahan? Produk tertaut tetap menyimpan harga terakhir.`)) return;
    const unlinked = await unlinkMaterialFromProducts(m.id);
    render();
    toast(unlinked > 0 ? `Master bahan dihapus (${unlinked} baris dilepas tautannya).` : 'Master bahan dihapus.');
    return;
  }
  if (action === 'new-product' || (!p && action === 'select-product')) { await addProduct(); return; }
  if (action === 'select-product') {
    state.selectedId = btn.dataset.id;
    state.tab = 'hitung';
    await recompute(state.selectedId);
    render();
    return;
  }
  if (!p) return;

  if (action === 'add-line') {
    if (p.costLines.length >= MAX_COST_LINES) {
      toast(`Maksimal ${MAX_COST_LINES} baris biaya per produk.`, true);
      return;
    }
    const group = btn.dataset.group;
    const unit = group === 'overhead' ? 'batch' : 'pcs';
    p.costLines.push({ group, name: 'Item baru', quantity: 1, unit, unitPrice: 0, priceUnit: unit });
    p.updatedAt = Date.now();
    await persist();
    await recompute(p.id);
    render();
  } else if (action === 'remove-line') {
    p.costLines.splice(Number(btn.dataset.index), 1);
    p.updatedAt = Date.now();
    await persist();
    await recompute(p.id);
    render();
  } else if (action === 'save-line-master') {
    const line = p.costLines[Number(btn.dataset.index)];
    if (!line) return;
    if (state.materials.length >= MAX_MATERIALS) {
      toast(`Maksimal ${MAX_MATERIALS} master bahan.`, true);
      return;
    }
    const mat = {
      id: `mat-${uid()}`,
      name: (line.name || 'Bahan').slice(0, MAX_TEXT_LEN),
      group: line.group,
      unitPrice: Number(line.unitPrice) || 0,
      priceUnit: line.priceUnit,
      updatedAt: Date.now(),
    };
    state.materials.push(mat);
    line.materialId = mat.id;
    p.updatedAt = Date.now();
    await persistMaterials();
    await persist();
    render();
    toast(`"${mat.name}" disimpan ke Master Bahan.`);
  } else if (action === 'pick-line-master') {
    openPickMaterialDialog(Number(btn.dataset.index));
  } else if (action === 'unlink-line') {
    const line = p.costLines[Number(btn.dataset.index)];
    if (!line) return;
    delete line.materialId;
    p.updatedAt = Date.now();
    await persist();
    render();
    toast('Tautan Master Bahan dilepas.');
  } else if (action === 'rounding') {
    p.roundingStep = Number(btn.dataset.step);
    p.updatedAt = Date.now();
    await persist();
    await recompute(p.id);
    render();
  } else if (action === 'apply-paste') {
    const drafts = state.pasteDraft || [];
    if (p.costLines.length + drafts.length > MAX_COST_LINES) {
      toast(`Maksimal ${MAX_COST_LINES} baris biaya per produk.`, true);
      return;
    }
    for (const d of drafts) {
      p.costLines.push({
        group: d.group, name: d.name.slice(0, MAX_TEXT_LEN), quantity: d.quantity,
        unit: d.unit, unitPrice: d.unitPrice, priceUnit: d.priceUnit,
      });
    }
    state.pasteDraft = null;
    state.pasteError = null;
    p.updatedAt = Date.now();
    await persist();
    await recompute(p.id);
    render();
    btn.closest('dialog')?.close();
    toast(`${p.costLines.length} baris biaya kini ada. Periksa baris perlu_cek.`);
  } else if (action === 'edit-channel') {
    const ch = p.channels.find((c) => c.id === btn.dataset.id);
    if (ch) openChannelDialog(ch);
  } else if (action === 'duplicate') {
    if (state.products.length >= MAX_PRODUCTS) {
      toast(`Maksimal ${MAX_PRODUCTS} produk tersimpan.`, true);
      return;
    }
    const src = state.products.find((x) => x.id === btn.dataset.id) || p;
    const copy = { ...clone(src), id: uid(), name: `${src.name} (salinan)`.slice(0, MAX_TEXT_LEN), updatedAt: Date.now() };
    state.products.push(copy);
    state.selectedId = copy.id;
    state.tab = 'hitung';
    await persist();
    await recompute(copy.id);
    render();
    toast('Produk diduplikat.');
  } else if (action === 'delete') {
    const src = state.products.find((x) => x.id === btn.dataset.id) || p;
    if (!confirm(`Hapus "${src.name}" dari komputer ini?`)) return;
    state.products = state.products.filter((x) => x.id !== src.id);
    state.selectedId = state.products[0]?.id || null;
    await persist();
    await recompute(state.selectedId);
    render();
    toast('Produk dihapus.');
  }
});

async function addProduct() {
  if (state.products.length >= MAX_PRODUCTS) {
    toast(`Maksimal ${MAX_PRODUCTS} produk tersimpan.`, true);
    return;
  }
  const p = emptyProduct();
  state.products.push(p);
  state.selectedId = p.id;
  state.tab = 'hitung';
  await persist();
  await recompute(p.id);
  render();
}

async function exportBackup() {
  try {
    const backup = {
      schemaVersion: '2.0.0',
      exportedAt: Date.now(),
      products: state.products,
      materials: state.materials,
    };
    const path = await invoke('export_backup', { contents: JSON.stringify(backup) });
    state.lastBackupPath = path;
    toast('Backup tersimpan di Documents/Valua.');
    await invoke('open_path', { path });
  } catch (e) {
    toast(String(e), true);
  }
}

function resolveInitialTheme() {
  try {
    const saved = typeof localStorage !== 'undefined' ? localStorage.getItem('valua_theme') : null;
    if (saved === 'dark' || saved === 'light') return saved;
  } catch {}
  return 'light';
}

const SUN_ICON_SVG = '<svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><circle cx="12" cy="12" r="4"/><path d="M12 2v2M12 20v2M4.93 4.93l1.41 1.41M17.66 17.66l1.41 1.41M2 12h2M20 12h2M6.34 17.66l-1.41 1.41M19.07 4.93l-1.41 1.41"/></svg>';
const MOON_ICON_SVG = '<svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M12 3a6 6 0 0 0 9 9 9 9 0 1 1-9-9Z"/></svg>';

function applyTheme(theme) {
  const mode = theme === 'dark' ? 'dark' : 'light';
  if (document.documentElement) {
    if (document.documentElement.dataset) document.documentElement.dataset.theme = mode;
    else if (typeof document.documentElement.setAttribute === 'function') {
      document.documentElement.setAttribute('data-theme', mode);
    }
  }
  const btn = document.getElementById('theme-toggle');
  if (btn) {
    const label = mode === 'dark' ? 'Ganti ke tema terang' : 'Ganti ke tema gelap';
    btn.setAttribute('aria-label', label);
    btn.setAttribute('aria-pressed', String(mode === 'dark'));
    btn.setAttribute('title', label);
    if ('innerHTML' in btn) {
      const iconClass = mode === 'dark' ? 'theme-toggle-icon is-sun' : 'theme-toggle-icon is-moon';
      const svg = mode === 'dark' ? SUN_ICON_SVG : MOON_ICON_SVG;
      btn.innerHTML = `<span class="${iconClass}">${svg}</span>`;
    } else {
      btn.textContent = mode === 'dark' ? '☀ Terang' : '☾ Gelap';
    }
  }
  try {
    if (typeof localStorage !== 'undefined') localStorage.setItem('valua_theme', mode);
  } catch {}
}

let currentTheme = resolveInitialTheme();
applyTheme(currentTheme);

const themeToggleBtn = document.getElementById('theme-toggle');
if (themeToggleBtn) {
  themeToggleBtn.addEventListener('click', async () => {
    const nextTheme = currentTheme === 'dark' ? 'light' : 'dark';
    const commit = () => {
      currentTheme = nextTheme;
      applyTheme(currentTheme);
    };

    const reduceMotion = typeof window !== 'undefined'
      && typeof window.matchMedia === 'function'
      && window.matchMedia('(prefers-reduced-motion: reduce)').matches;
    const canViewTransition = typeof document.startViewTransition === 'function'
      && typeof document.documentElement?.animate === 'function'
      && typeof themeToggleBtn.getBoundingClientRect === 'function'
      && !reduceMotion;

    if (!canViewTransition) {
      commit();
      return;
    }

    const rect = themeToggleBtn.getBoundingClientRect();
    const centerX = rect.left + rect.width / 2;
    const centerY = rect.top + rect.height / 2;
    const maxDistance = Math.hypot(
      Math.max(centerX, window.innerWidth - centerX),
      Math.max(centerY, window.innerHeight - centerY),
    );

    const transition = document.startViewTransition(commit);
    await transition.ready;
    document.documentElement.animate(
      {
        clipPath: [
          `circle(0px at ${centerX}px ${centerY}px)`,
          `circle(${maxDistance}px at ${centerX}px ${centerY}px)`,
        ],
      },
      {
        duration: 700,
        easing: 'ease-in-out',
        pseudoElement: '::view-transition-new(root)',
      },
    );
  });
}

document.getElementById('new-product').addEventListener('click', addProduct);

document.getElementById('import-file').addEventListener('change', async (event) => {
  const file = event.target.files?.[0];
  if (!file) return;
  try {
    if (typeof file.size === 'number' && file.size > MAX_BACKUP_BYTES) {
      throw new Error('Ukuran file backup melebihi batas 2 MB.');
    }
    const rawText = await file.text();
    if (rawText.length > MAX_BACKUP_BYTES) {
      throw new Error('Ukuran file backup melebihi batas 2 MB.');
    }
    const decoded = JSON.parse(rawText);
    const validVersion = decoded && (decoded.schemaVersion === '1.0.0' || decoded.schemaVersion === '2.0.0');
    if (!validVersion || !Array.isArray(decoded.products)) {
      throw new Error('Format backup tidak dikenal.');
    }
    if (decoded.products.length > MAX_PRODUCTS) {
      throw new Error(`Jumlah produk backup melebihi batas ${MAX_PRODUCTS} item.`);
    }
    const validItems = [];
    for (const rawItem of decoded.products) {
      const clean = sanitizeProduct(rawItem);
      if (!clean) {
        throw new Error('File backup memiliki data produk yang rusak atau melebihi batas.');
      }
      validItems.push(clean);
    }
    const validMaterials = [];
    if (decoded.materials !== undefined) {
      if (!Array.isArray(decoded.materials) || decoded.materials.length > MAX_MATERIALS) {
        throw new Error(`Daftar master bahan backup tidak valid atau melebihi ${MAX_MATERIALS} item.`);
      }
      for (const rawMat of decoded.materials) {
        const cleanMat = sanitizeMaterial(rawMat);
        if (!cleanMat) throw new Error('File backup memiliki data master bahan yang rusak.');
        validMaterials.push(cleanMat);
      }
    }
    const nextProducts = state.products.slice();
    let added = 0;
    for (const item of validItems) {
      const index = nextProducts.findIndex((p) => p.id === item.id);
      if (index >= 0) nextProducts[index] = item;
      else { nextProducts.push(item); added++; }
    }
    if (nextProducts.length > MAX_PRODUCTS) {
      throw new Error(`Total produk melebihi batas ${MAX_PRODUCTS} item.`);
    }
    const nextMaterials = state.materials.slice();
    for (const mat of validMaterials) {
      const idx = nextMaterials.findIndex((m) => m.id === mat.id);
      if (idx >= 0) nextMaterials[idx] = mat;
      else nextMaterials.push(mat);
    }
    if (nextMaterials.length > MAX_MATERIALS) {
      throw new Error(`Total master bahan melebihi batas ${MAX_MATERIALS} item.`);
    }
    state.products = nextProducts;
    state.materials = nextMaterials;
    if (!state.selectedId) state.selectedId = state.products[0]?.id || null;
    await persistMaterials();
    await persist();
    await recompute();
    render();
    toast(`Impor selesai: ${validItems.length} produk (${added} baru)${validMaterials.length ? ` & ${validMaterials.length} bahan` : ''}.`);
  } catch (e) {
    toast(String(e.message || e), true);
  } finally {
    event.target.value = '';
  }
});

async function init() {
  let hasStoredData = false;
  try {
    const raw = await invoke('read_store');
    const parsed = JSON.parse(raw);
    if (Array.isArray(parsed)) {
      hasStoredData = raw.trim() !== '[]';
      state.products = parsed.slice(0, MAX_PRODUCTS).map(sanitizeProduct).filter(Boolean);
    } else {
      state.products = [];
    }
  } catch (e) {
    toast(`Gagal memuat data: ${e}`, true);
    state.products = [];
  }
  try {
    const rawMat = await invoke('read_materials');
    const parsedMat = rawMat ? JSON.parse(rawMat) : [];
    state.materials = Array.isArray(parsedMat)
      ? parsedMat.slice(0, MAX_MATERIALS).map(sanitizeMaterial).filter(Boolean)
      : [];
  } catch {
    state.materials = [];
  }
  if (!state.products.length && !hasStoredData) {
    state.products = [sampleKopiSusu(), sampleTotebag()];
    await persist();
  }
  state.selectedId = state.products[0]?.id || null;
  await recompute();
  render();
}

init();
