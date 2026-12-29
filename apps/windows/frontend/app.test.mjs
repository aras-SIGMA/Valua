import test from 'node:test';
import assert from 'node:assert/strict';
import fs from 'node:fs';
import path from 'node:path';
import vm from 'node:vm';
import { fileURLToPath } from 'node:url';

const DIR = path.dirname(fileURLToPath(import.meta.url));
const SOURCE = fs.readFileSync(path.join(DIR, 'app.js'), 'utf8');

class FakeNode {
  constructor(tagName = '#text', text = '') {
    this.tagName = tagName.toUpperCase();
    this.nodeType = tagName === '#text' ? 3 : 1;
    this._text = String(text);
    this.children = [];
    this.parentNode = null;
    this.attributes = new Map();
    this.dataset = new Proxy({}, {
      set: (target, key, value) => {
        target[key] = String(value);
        this.attributes.set(`data-${key.replace(/[A-Z]/g, (c) => `-${c.toLowerCase()}`)}`, String(value));
        return true;
      },
    });
    this.listeners = new Map();
    this.value = '';
    this.checked = false;
    this.files = [];
    this.open = false;
  }
  get className() { return this.attributes.get('class') || ''; }
  set className(v) { this.attributes.set('class', String(v)); }
  get id() { return this.attributes.get('id') || ''; }
  get textContent() {
    return this.nodeType === 3 ? this._text : this.children.map((c) => c.textContent).join('');
  }
  set textContent(v) {
    this.children = [];
    if (String(v)) this.append(new FakeNode('#text', v));
  }
  get classList() {
    const node = this;
    return {
      contains(c) { return node.className.split(/\s+/).includes(c); },
      add(c) { if (!this.contains(c)) node.className = `${node.className} ${c}`.trim(); },
      remove(c) { node.className = node.className.split(/\s+/).filter((x) => x && x !== c).join(' '); },
      toggle(c, on) { if (on === undefined) on = !this.contains(c); on ? this.add(c) : this.remove(c); },
    };
  }
  setAttribute(name, value) {
    this.attributes.set(name, String(value));
    if (name === 'value') this.value = String(value);
    if (name === 'class') this._syncClass();
  }
  getAttribute(name) { return this.attributes.has(name) ? this.attributes.get(name) : null; }
  removeAttribute(name) { this.attributes.delete(name); }
  _syncClass() {
    const cls = new Set(this.className.split(/\s+/).filter(Boolean));
    Object.keys(this.dataset).forEach((k) => delete this.dataset[k]);
    this.attributes.forEach((value, name) => {
      if (!name.startsWith('data-')) return;
      const key = name.slice(5).replace(/-([a-z])/g, (_, c) => c.toUpperCase());
      this.dataset[key] = value;
    });
    this._classSet = cls;
  }
  append(...items) {
    for (const item of items) {
      if (item === null || item === undefined || item === false) continue;
      const child = item instanceof FakeNode ? item : new FakeNode('#text', item);
      child.parentNode = this;
      this.children.push(child);
    }
  }
  replaceChildren(...items) {
    this.children = [];
    this.append(...items);
  }
  addEventListener(type, fn) {
    if (!this.listeners.has(type)) this.listeners.set(type, []);
    this.listeners.get(type).push(fn);
  }
  dispatchEvent(event) {
    event.target = event.target || this;
    let node = this;
    while (node) {
      for (const fn of node.listeners.get(event.type) || []) fn(event);
      node = node.parentNode;
    }
    return !event.defaultPrevented;
  }
  click() { this.dispatchEvent({ type: 'click' }); }
  remove() {
    if (this.parentNode) this.parentNode.children = this.parentNode.children.filter((c) => c !== this);
    this.parentNode = null;
  }
  replaceWith(node) {
    if (!this.parentNode) return;
    const i = this.parentNode.children.indexOf(this);
    this.parentNode.children[i] = node;
    node.parentNode = this.parentNode;
    this.parentNode = null;
  }
  close() { this.open = false; this.dispatchEvent({ type: 'close' }); }
  showModal() { this.open = true; }
  matches(selector) {
    if (this.nodeType !== 1) return false;
    return selector.split(',').some((part) => matchesSimple(this, part.trim()));
  }
  closest(selector) {
    let node = this;
    while (node && node.nodeType === 1) {
      if (node.matches(selector)) return node;
      node = node.parentNode;
    }
    return null;
  }
  querySelectorAll(selector) {
    const out = [];
    const walk = (node) => {
      for (const child of node.children) {
        if (child.nodeType === 1 && matchesDescendant(child, selector)) out.push(child);
        walk(child);
      }
    };
    walk(this);
    return out;
  }
  querySelector(selector) { return this.querySelectorAll(selector)[0] || null; }
}

function matchesSimple(node, selector) {
  const parts = selector.match(/([.#]?[\w-]+)|(\[[^\]]+\])/g) || [];
  return parts.every((part) => {
    if (part.startsWith('#')) return node.id === part.slice(1);
    if (part.startsWith('.')) return node.classList.contains(part.slice(1));
    if (part.startsWith('[')) {
      const m = part.match(/^\[([\w-]+)(?:([~*^$]?=)"?([^"\]]+)"?)?\]$/);
      if (!m) return false;
      const actual = node.getAttribute(m[1]);
      if (actual === null) return false;
      if (!m[2]) return true;
      if (m[2] === '*=') return actual.includes(m[3]);
      if (m[2] === '^=') return actual.startsWith(m[3]);
      return actual === m[3];
    }
    return node.tagName === part.toUpperCase();
  });
}

function matchesDescendant(node, selector) {
  const segments = selector.trim().split(/\s+/);
  if (!matchesSimple(node, segments.at(-1))) return false;
  let parent = node.parentNode;
  for (let i = segments.length - 2; i >= 0; i--) {
    while (parent && !matchesSimple(parent, segments[i])) parent = parent.parentNode;
    if (!parent) return false;
    parent = parent.parentNode;
  }
  return true;
}

function createHarness({ store = '[]' } = {}) {
  const root = new FakeNode('body');
  const byId = (tag, id) => {
    const node = new FakeNode(tag);
    node.setAttribute('id', id);
    root.append(node);
    return node;
  };
  const topbarProduct = byId('span', 'topbar-product');
  const view = byId('main', 'view');
  const themeToggle = byId('button', 'theme-toggle');
  const newProduct = byId('button', 'new-product');
  const importFile = byId('input', 'import-file');
  const toast = byId('div', 'toast');
  const tabbar = new FakeNode('nav');
  tabbar.setAttribute('class', 'tabbar');
  for (const name of ['hitung', 'kanal', 'produk', 'bahan', 'data']) {
    const btn = new FakeNode('button');
    btn.setAttribute('data-tab', name);
    btn.setAttribute('class', 'tab');
    tabbar.append(btn);
  }
  root.append(tabbar);

  const writes = [];
  const materialWrites = [];
  const factors = { g: 1, ons: 100, kg: 1000, ml: 1, L: 1000, cm: 1, m: 100, pcs: 1, unit: 1, porsi: 1, lembar: 1, kaleng: 1, batch: 1, lusin: 12, kodi: 20, gross: 144 };
  const dims = { g: 'mass', ons: 'mass', kg: 'mass', ml: 'volume', L: 'volume', cm: 'length', m: 'length', pcs: 'count', unit: 'count', porsi: 'count', lembar: 'count', kaleng: 'count', batch: 'count', lusin: 'count', kodi: 'count', gross: 'count' };

  const invoke = async (cmd, args = {}) => {
    if (cmd === 'read_store') return store;
    if (cmd === 'write_store') { writes.push(args.contents); return null; }
    if (cmd === 'read_materials') return '[]';
    if (cmd === 'write_materials') { materialWrites.push(args.contents); return null; }
    if (cmd === 'export_backup') return 'C:/Users/Prasanto/Documents/Valua/backup.json';
    if (cmd === 'open_path') return null;
    if (cmd === 'calculate_hpp') {
      const input = args.input;
      if (input.outputQuantity <= 0) throw new Error('Jumlah output per batch harus lebih dari 0.');
      const totals = { bahan: 0, kemasan: 0, overhead: 0, batch: 0 };
      for (const line of input.costLines) {
        if (dims[line.unit] !== dims[line.priceUnit]) throw new Error('Satuan tidak sejenis');
        const cost = Math.round(line.quantity * factors[line.unit] / factors[line.priceUnit] * line.unitPrice);
        totals[line.group] += cost;
        totals.batch += cost;
      }
      const hppPerUnit = totals.batch / input.outputQuantity;
      const ppn = input.ppnOnCommission ? 0.11 : 0;
      const channels = input.channels.map((ch) => {
        const raw = (input.targetNet + ch.fixedFee * (1 + ppn)) / (1 - ch.commissionRate * (1 + ppn));
        const price = Math.ceil(raw / input.roundingStep) * input.roundingStep;
        const net = price * (1 - ch.commissionRate) - ch.fixedFee;
        return { id: ch.id, rawPrice: raw, price, netReceived: net, warning: net < hppPerUnit * 1.15 };
      });
      return { totals, hppPerUnit, channels };
    }
    if (cmd === 'evaluate_market_price') {
      const input = args.input;
      const sellingPrice = Number(args.sellingPrice);
      if (!(sellingPrice > 0)) throw new Error('Harga jual pasar harus lebih dari 0.');
      const base = await invoke('calculate_hpp', { input });
      const ppnRate = input.ppnOnCommission ? 0.11 : 0;
      const channels = input.channels.map((ch) => {
        const commission = sellingPrice * ch.commissionRate;
        const ppn = (commission + ch.fixedFee) * ppnRate;
        const netReceived = sellingPrice - commission - ch.fixedFee - ppn;
        const profit = netReceived - base.hppPerUnit;
        const marginPercent = (profit / sellingPrice) * 100;
        return {
          id: ch.id,
          sellingPrice,
          netReceived,
          profit,
          marginPercent,
          warning: netReceived < base.hppPerUnit * 1.15,
        };
      });
      return { totals: base.totals, hppPerUnit: base.hppPerUnit, sellingPrice, channels };
    }
    return null;
  };

  const documentElement = new FakeNode('html');
  const document = {
    documentElement,
    createElement: (tag) => new FakeNode(tag),
    createTextNode: (text) => new FakeNode('#text', text),
    getElementById: (id) => root.children.find((n) => n.id === id)
      || root.querySelectorAll('[id]').find((n) => n.id === id) || null,
    querySelector: (sel) => root.querySelector(sel),
    querySelectorAll: (sel) => root.querySelectorAll(sel),
    body: root,
  };

  class FakeEvent {
    constructor(type, options = {}) { this.type = type; this.bubbles = Boolean(options.bubbles); }
  }
  const context = vm.createContext({
    Event: FakeEvent,
    window: { __TAURI_INTERNALS__: { invoke } },
    document,
    navigator: { clipboard: { writeText: async () => {} } },
    Node: FakeNode,
    console,
    setTimeout,
    clearTimeout,
    confirm: () => true,
  });
  vm.runInContext(SOURCE, context, { filename: 'app.js' });
  return { root, document, documentElement, themeToggle, writes, materialWrites, invoke, topbarProduct, view, toast, importFile, newProduct };
}

const settle = () => new Promise((r) => setTimeout(r, 20));

test('memuat contoh Kopi Susu dengan HPP Rp 8.500 dari kontrak', async () => {
  const h = createHarness();
  await settle();
  assert.equal(h.document.querySelector('.hpp-amount')?.textContent, 'Rp 8.500');
  assert.match(h.document.querySelector('#view .tiny')?.textContent || '', /Total batch Rp 85\.000 · Bahan Rp 59\.000/);
  assert.equal(h.view.querySelectorAll('.cost-row').length, 8);
});

test('CTA menampilkan modal Menghitung lalu membuka kanal dengan GoFood Rp 16.500', async () => {
  const h = createHarness();
  await settle();
  h.document.querySelector('[data-action="calculate"]').click();
  assert.match(h.root.textContent, /Menghitung…/);
  await new Promise((r) => setTimeout(r, 400));
  assert.equal(h.document.querySelector('.page-title')?.textContent, 'Harga per kanal');
  const gofood = h.view.querySelectorAll('.channel-row').find((n) => n.textContent.includes('GoFood'));
  assert.ok(gofood, 'baris GoFood tampil');
  assert.equal(gofood.querySelector('.channel-price').textContent, 'Rp 16.500');
});

test('mengubah nama dan kategori produk tersimpan dan tampil di daftar produk', async () => {
  const h = createHarness();
  await settle();
  const nameInput = h.view.querySelector('[data-field="name"]');
  const categorySelect = h.view.querySelector('[data-field="category"]');
  assert.ok(nameInput, 'field nama produk tersedia');
  assert.ok(categorySelect, 'pilihan kategori tersedia');
  nameInput.value = 'Kopi Susu Baru';
  nameInput.dispatchEvent({ type: 'input' });
  categorySelect.value = 'Jasa';
  categorySelect.dispatchEvent({ type: 'change' });
  await settle();
  assert.equal(h.topbarProduct.textContent, 'Kopi Susu Baru');
  const saved = JSON.parse(h.writes.at(-1));
  assert.equal(saved[0].name, 'Kopi Susu Baru');
  assert.equal(saved[0].category, 'Jasa');
  h.document.querySelector('[data-tab="produk"]').click();
  assert.match(h.view.textContent, /Kopi Susu Baru/);
  assert.match(h.view.textContent, /Jasa ·/);
});

test('tombol + pada stepper output mengubah HPP dan menyimpan data', async () => {
  const h = createHarness();
  await settle();
  const stepper = h.document.getElementById('output-stepper');
  stepper.querySelector('[aria-label^="Tambah"]').click();
  await settle();
  assert.equal(stepper.querySelector('.val').value, '11');
  assert.equal(h.document.querySelector('.hpp-amount').textContent, 'Rp 7.727,27');
  assert.equal(JSON.parse(h.writes.at(-1))[0].outputQuantity, 11);
});

test('tempel catatan menandai baris ambigu perlu_cek dan menambahkannya ke biaya', async () => {
  const h = createHarness();
  await settle();
  h.view.querySelector('[data-action="paste-sheet"]').click();
  const dialog = h.root.querySelector('dialog');
  const textarea = dialog.querySelector('textarea');
  textarea.value = 'Kopi bubuk 250 g @96000/kg\n1 ikat bayam 15000';
  dialog.querySelector('[class*="pill-ghost"]').click();
  assert.match(dialog.textContent, /perlu_cek/);
  dialog.querySelector('[data-action="apply-paste"]').click();
  await settle();
  assert.equal(h.view.querySelectorAll('.cost-row').length, 10);
  assert.equal(h.root.querySelector('dialog'), null);
});

test('jumlah biaya bisa diketik tepat lalu tombol + memakai nilai yang diketik', async () => {
  const h = createHarness();
  await settle();
  const row = h.view.querySelectorAll('.cost-row')[0];
  const qty = row.querySelector('.stepper input');
  assert.ok(qty, 'jumlah bisa diketik');
  qty.value = '250';
  qty.dispatchEvent({ type: 'input' });
  await settle();
  assert.equal(JSON.parse(h.writes.at(-1))[0].costLines[0].quantity, 250);
  row.querySelector('[aria-label^="Tambah"]').click();
  await settle();
  assert.equal(JSON.parse(h.writes.at(-1))[0].costLines[0].quantity, 300);
});

test('border kartu HPP mengikuti peringatan margin saat target diubah', async () => {
  const h = createHarness();
  await settle();
  const target = h.view.querySelector('[data-field="targetNet"]');
  target.value = '1000';
  target.dispatchEvent({ type: 'input' });
  await settle();
  assert.match(h.document.getElementById('summary-card').className, /danger-border/);
  target.value = '12000';
  target.dispatchEvent({ type: 'input' });
  await settle();
  assert.doesNotMatch(h.document.getElementById('summary-card').className, /danger-border/);
});

test('langkah stepper biaya mengikuti satuan setelah diganti', async () => {
  const h = createHarness();
  await settle();
  const row = h.view.querySelectorAll('.cost-row')[0];
  const unit = row.querySelector('[data-prop="unit"]');
  unit.value = 'kg';
  unit.dispatchEvent({ type: 'input' });
  await settle();
  row.querySelector('[aria-label^="Tambah"]').click();
  await settle();
  assert.equal(JSON.parse(h.writes.at(-1))[0].costLines[0].quantity, 251);
});

test('mengklik baris kanal membuka dialog tarif dan perubahan tersimpan tanpa mereset tab', async () => {
  const h = createHarness();
  await settle();
  h.document.querySelector('[data-tab="kanal"]').click();
  const row = h.view.querySelectorAll('.channel-row').find((n) => n.textContent.includes('GoFood'));
  row.click();
  await settle();
  const dialog = h.root.querySelector('dialog');
  assert.match(dialog.textContent, /Komisi/);
  dialog.querySelectorAll('input')[0].value = '25';
  dialog.querySelectorAll('button').find((b) => b.textContent === 'Simpan').click();
  await settle();
  assert.equal(JSON.parse(h.writes.at(-1))[0].channels.find((c) => c.id === 'gofood').commissionRate, 0.25);
  assert.equal(h.document.querySelector('.page-title')?.textContent, 'Harga per kanal');
});

test('CTA tidak membuka kanal ketika input produk tidak valid', async () => {
  const h = createHarness();
  await settle();
  const output = h.view.querySelector('[data-field="outputQuantity"]');
  output.value = '0';
  output.dispatchEvent({ type: 'input' });
  await settle();
  h.document.querySelector('[data-action="calculate"]').click();
  await settle();
  assert.doesNotMatch(h.root.textContent, /Menghitung…/);
  assert.notEqual(h.document.querySelector('.page-title')?.textContent, 'Perbandingan kanal');
  assert.match(h.toast.textContent, /Periksa input produk/);
});

test('impor menolak file backup melebihi batas 2 MB sebelum memproses isi', async () => {
  const h = createHarness();
  await settle();
  let textCalled = false;
  h.importFile.files = [{
    size: 3 * 1024 * 1024,
    text: async () => { textCalled = true; return '{}'; },
  }];
  h.importFile.dispatchEvent({ type: 'change' });
  await settle();
  assert.equal(textCalled, false, 'file.text() tidak boleh dipanggil untuk file terlalu besar');
  assert.match(h.toast.textContent, /melebihi batas 2 MB/);
});

test('impor menolak objek produk rusak tanpa merusak state produk yang ada', async () => {
  const h = createHarness();
  await settle();
  const beforeCount = JSON.parse(h.writes.at(-1) || '[]').length || 2;
  h.importFile.files = [{
    size: 200,
    text: async () => JSON.stringify({
      schemaVersion: '1.0.0',
      products: [{ id: 'rusak', costLines: [{ group: 'tidak_dikenal', quantity: -1, unitPrice: 0 }] }],
    }),
  }];
  h.importFile.dispatchEvent({ type: 'change' });
  await settle();
  assert.match(h.toast.textContent, /rusak atau melebihi batas/);
  h.document.querySelector('[data-tab="produk"]').click();
  assert.equal(h.view.querySelectorAll('.product-item').length, beforeCount);
});

test('mode Cek Harga Pasar menampilkan uang bersih, margin, dan peringatan merah', async () => {
  const h = createHarness();
  await settle();
  h.document.querySelector('[data-tab="kanal"]').click();
  h.view.querySelector('[data-action="channel-mode"][data-mode="market"]').click();
  await settle();
  const priceInput = h.view.querySelector('[data-field="marketPrice"]');
  assert.ok(priceInput, 'input harga pasar tampil');
  priceInput.value = '12000';
  priceInput.dispatchEvent({ type: 'input' });
  await settle();
  const gofood = h.view.querySelectorAll('.channel-row').find((n) => n.textContent.includes('GoFood'));
  assert.ok(gofood, 'baris GoFood tampil di mode pasar');
  assert.match(gofood.className, /\bwarn\b/);
  assert.equal(gofood.querySelector('.channel-price').textContent, 'Rp 8.600');
  assert.match(gofood.textContent, /untung Rp 100/);
});

test('Master Bahan: simpan, update harga cascade hitung ulang, dan auto-unlink saat dihapus', async () => {
  const h = createHarness();
  await settle();
  // Simpan Kopi bubuk ke Master Bahan
  h.view.querySelector('[data-action="save-line-master"][data-index="0"]').click();
  await settle();
  assert.equal(JSON.parse(h.materialWrites.at(-1)).length, 1);

  // Buka tab Bahan dan naikkan harga Kopi bubuk jadi Rp 240.000/kg agar margin tipis
  h.document.querySelector('[data-tab="bahan"]').click();
  h.view.querySelector('[data-action="edit-material"]').click();
  const dialog = h.root.querySelector('dialog');
  dialog.querySelector('input[type="number"]').value = '240000';
  dialog.querySelectorAll('button').find((b) => b.textContent === 'Simpan').click();
  await settle();

  assert.match(h.toast.textContent, /1 produk terhitung ulang/);
  // Cek tab Produk memunculkan badge Margin tipis
  h.document.querySelector('[data-tab="produk"]').click();
  assert.match(h.view.textContent, /Margin tipis/);

  // Hapus Master Bahan -> auto-unlink, harga terakhir di produk tetap aman (240000)
  h.document.querySelector('[data-tab="bahan"]').click();
  h.view.querySelector('[data-action="delete-material"]').click();
  await settle();
  const savedProducts = JSON.parse(h.writes.at(-1));
  assert.equal(savedProducts[0].costLines[0].unitPrice, 240000);
  assert.equal(savedProducts[0].costLines[0].materialId, undefined);
});

test('toggle tema mengubah mode antara terang dan gelap', async () => {
  const h = createHarness();
  await settle();
  assert.equal(h.documentElement.dataset.theme, 'light');
  h.themeToggle.click();
  assert.equal(h.documentElement.dataset.theme, 'dark');
  assert.match(h.themeToggle.textContent, /Terang/);
  h.themeToggle.click();
  assert.equal(h.documentElement.dataset.theme, 'light');
  assert.match(h.themeToggle.textContent, /Gelap/);
});
