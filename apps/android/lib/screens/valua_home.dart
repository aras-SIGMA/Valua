import 'package:flutter/material.dart';
import 'package:valua_hpp_core/hpp.dart';

import '../models/product.dart';
import '../services/paste_parser.dart';
import '../services/storage.dart';
import '../theme.dart';
import '../widgets/app_ui.dart';
import 'calc_tab.dart';
import 'channels_tab.dart';

class ValuaHome extends StatefulWidget {
  const ValuaHome({super.key});

  @override
  State<ValuaHome> createState() => _ValuaHomeState();
}

class _ValuaHomeState extends State<ValuaHome> {
  final _storage = ProductStorage();
  final _calculator = const HppCalculator();
  List<Product> _products = [];
  String? _selectedId;
  int _tab = 0;
  bool _loading = true;
  HppResult? _result;
  String? _error;

  Product? get _current {
    final id = _selectedId;
    if (id == null) return null;
    for (final p in _products) {
      if (p.id == id) return p;
    }
    return null;
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final products = await _storage.load();
      if (!mounted) return;
      setState(() {
        _products = products;
        _selectedId = products.isNotEmpty ? products.first.id : null;
        _loading = false;
      });
      _recompute();
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      _snack('Gagal memuat data: $e');
    }
  }

  void _recompute() {
    final p = _current;
    if (p == null) {
      _result = null;
      _error = null;
      return;
    }
    try {
      _result = _calculator.calculate(p.toHppInput());
      _error = null;
    } on HppValidationError catch (e) {
      _result = null;
      _error = e.message;
    }
  }

  Future<void> _persist(List<Product> next) async {
    setState(() => _products = next);
    _recompute();
    try {
      await _storage.save(next);
    } catch (e) {
      _snack('Gagal menyimpan: $e');
    }
  }

  void _update(Product next) {
    final updated = [
      for (final p in _products) p.id == next.id ? next : p,
    ];
    _persist(updated);
  }

  void _snack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _calculateAndShowChannels() async {
    if (_current == null) return;
    if (_error != null) {
      _snack(_error!);
      return;
    }
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        backgroundColor: ValuaTheme.card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(ValuaTheme.radiusCard)),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(color: ValuaTheme.green),
            SizedBox(height: 18),
            Text('Menghitung…', style: TextStyle(color: ValuaTheme.ink, fontSize: 17, fontWeight: FontWeight.w700)),
          ],
        ),
      ),
    );
    await Future<void>.delayed(const Duration(milliseconds: 320));
    if (!mounted) return;
    Navigator.pop(context);
    setState(() => _tab = 1);
  }

  void _newProduct() async {
    final p = Product.empty();
    await _persist([..._products, p]);
    setState(() {
      _selectedId = p.id;
      _tab = 0;
    });
    _recompute();
  }

  void _duplicate(Product product) {
    final copy = Product(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      name: '${product.name} (salinan)',
      category: product.category,
      costLines: product.costLines,
      outputQuantity: product.outputQuantity,
      outputUnit: product.outputUnit,
      roundingStep: product.roundingStep,
      targetNet: product.targetNet,
      ppnOnCommission: product.ppnOnCommission,
      channels: product.channels,
      updatedAt: DateTime.now().millisecondsSinceEpoch,
    );
    _persist([..._products, copy]);
    _snack('Produk diduplikat.');
  }

  Future<void> _confirmDelete(Product product) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: ValuaTheme.card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(ValuaTheme.radiusCard)),
        title: const Text('Hapus produk?'),
        content: Text('"${product.name}" akan dihapus dari perangkat ini.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: ValuaTheme.danger),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    final next = _products.where((p) => p.id != product.id).toList();
    await _persist(next);
    setState(() => _selectedId = next.firstOrNull?.id);
    _recompute();
    _snack('Produk dihapus.');
  }

  Future<void> _export() async {
    try {
      await _storage.shareBackup(_products);
    } catch (e) {
      _snack('Gagal mengekspor: $e');
    }
  }

  Future<void> _import() async {
    try {
      final imported = await _storage.pickAndParseBackup();
      final next = List<Product>.from(_products);
      for (final item in imported) {
        final index = next.indexWhere((p) => p.id == item.id);
        if (index >= 0) {
          next[index] = item;
        } else {
          next.add(item);
        }
      }
      await _persist(next);
      setState(() => _selectedId ??= next.firstOrNull?.id);
      _recompute();
      _snack('${imported.length} produk berhasil diimpor.');
    } on StorageException catch (e) {
      _snack(e.message);
    } catch (e) {
      _snack('Gagal mengimpor: $e');
    }
  }

  Future<void> _editChannel(ChannelConfig channel) async {
    final rateCtrl = TextEditingController(text: (channel.commissionRate * 100).toStringAsFixed(0));
    final feeCtrl = TextEditingController(text: channel.fixedFee.toStringAsFixed(0));
    final saved = await showDialog<ChannelConfig>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: ValuaTheme.card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(ValuaTheme.radiusCard)),
        title: Text(channel.label),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: rateCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Komisi (%)'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: feeCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Biaya tetap (Rp per transaksi)'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
          FilledButton(
            onPressed: () {
              final rate = (double.tryParse(rateCtrl.text.replaceAll(',', '.')) ?? 0) / 100;
              final fee = double.tryParse(feeCtrl.text.replaceAll(RegExp(r'[.,]'), '')) ?? 0;
              Navigator.pop(ctx, channel.copyWith(commissionRate: rate, fixedFee: fee));
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
    final p = _current;
    if (saved == null || p == null) return;
    _update(p.copyWith(channels: [
      for (final c in p.channels) c.id == saved.id ? saved : c,
    ]));
  }

  Future<void> _showPasteSheet() async {
    final p = _current;
    if (p == null) return;
    final controller = TextEditingController();
    PasteParseResult? parsed;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: ValuaTheme.card,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => Padding(
          padding: EdgeInsets.only(
            left: 18, right: 18, top: 20,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SectionTitle('Tempel catatan belanja'),
                const SizedBox(height: 8),
                const Text(
                  'Pemroses lokal (offline) membuat draf biaya. Baris yang tidak pasti ditandai perlu_cek.',
                  style: TextStyle(color: ValuaTheme.muted, fontSize: 13, height: 1.45),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: controller,
                  maxLines: 6,
                  minLines: 4,
                  decoration: const InputDecoration(
                    hintText: 'Kopi bubuk 250 g @96000/kg\nGula pasir 500 g @14000/kg\nCup 10 pcs @1200/pcs',
                  ),
                ),
                const SizedBox(height: 12),
                if (parsed?.error != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Text(parsed!.error!, style: const TextStyle(color: ValuaTheme.danger, fontSize: 13)),
                  ),
                GreenPillButton('Buat draf', icon: Icons.auto_fix_high_outlined, onPressed: () =>
                    setSheet(() => parsed = PasteParser.parse(controller.text))),
                if (parsed != null && parsed!.lines.isNotEmpty) ...[
                  const SizedBox(height: 18),
                  Text('${parsed!.lines.length} baris draf',
                      style: const TextStyle(color: ValuaTheme.ink, fontSize: 16, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 10),
                  for (final line in parsed!.lines)
                    Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: line.needsCheck ? ValuaTheme.warningSoft : ValuaTheme.inset,
                        borderRadius: BorderRadius.circular(ValuaTheme.radiusControl),
                        border: Border.all(color: line.needsCheck ? ValuaTheme.warning.withValues(alpha: 0.5) : ValuaTheme.insetBorder),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(child: Text(line.name, style: const TextStyle(color: ValuaTheme.ink, fontSize: 14, fontWeight: FontWeight.w700))),
                              if (line.needsCheck)
                                const Text('perlu_cek', style: TextStyle(color: ValuaTheme.warning, fontSize: 11, fontWeight: FontWeight.w700)),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text('${line.quantity} ${line.unit} × ${ValuaTheme.rupiah(line.unitPrice)}/${line.priceUnit} · ${line.group.name}',
                              style: const TextStyle(color: ValuaTheme.muted, fontSize: 12)),
                          if (line.reason != null)
                            Text(line.reason!, style: const TextStyle(color: ValuaTheme.warning, fontSize: 12)),
                        ],
                      ),
                    ),
                  const SizedBox(height: 8),
                  FilledButton(
                    onPressed: () {
                      final p = _current;
                      if (p == null) return;
                      _update(p.copyWith(costLines: [...p.costLines, ...parsed!.lines.map((d) => d.toCostLine())]));
                      Navigator.pop(ctx);
                      _snack('${parsed!.lines.length} baris ditambahkan. Periksa baris bertanda perlu_cek.');
                    },
                    child: const Text('Tambahkan draf ke produk'),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _hppLabel(Product p) {
    try {
      return '${ValuaTheme.rupiahDesimal(_calculator.calculate(p.toHppInput()).hppPerUnit)} / ${p.outputUnit}';
    } on HppValidationError {
      return 'Periksa input';
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = _current;
    return Scaffold(
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: ValuaTheme.green))
          : SafeArea(
              child: IndexedStack(
                index: _tab,
                children: [
                  if (p != null)
                    CalcTab(
                      key: ValueKey('calc-${p.id}'),
                      product: p,
                      result: _result,
                      error: _error,
                      onUpdate: _update,
                      onPaste: _showPasteSheet,
                      onCalculate: _calculateAndShowChannels,
                    )
                  else
                    const SizedBox.shrink(),
                  if (p != null)
                    ChannelsTab(
                      key: ValueKey('channels-${p.id}'),
                      product: p,
                      result: _result,
                      error: _error,
                      onEditChannel: _editChannel,
                    )
                  else
                    const SizedBox.shrink(),
                  _productsTab(),
                  _dataTab(),
                ],
              ),
            ),
      bottomNavigationBar: _loading
          ? null
          : NavigationBar(
              labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
              selectedIndex: _tab,
              onDestinationSelected: (i) => setState(() => _tab = i),
              destinations: const [
                NavigationDestination(icon: Icon(Icons.calculate_outlined), label: 'Hitung'),
                NavigationDestination(icon: Icon(Icons.storefront_outlined), label: 'Kanal'),
                NavigationDestination(icon: Icon(Icons.inventory_2_outlined), label: 'Produk'),
                NavigationDestination(icon: Icon(Icons.backup_outlined), label: 'Data'),
              ],
            ),
    );
  }

  Widget _productsTab() => ListView(
        padding: const EdgeInsets.fromLTRB(18, 14, 18, 28),
        children: [
          Text('Produk', style: Theme.of(context).textTheme.headlineLarge),
          const SizedBox(height: 6),
          Text('${_products.length} produk tersimpan lokal di perangkat ini.',
              style: const TextStyle(color: ValuaTheme.muted, fontSize: 14)),
          const SizedBox(height: ValuaTheme.sectionGap),
          GreenPillButton('Produk baru', icon: Icons.add, onPressed: _newProduct),
          const SizedBox(height: ValuaTheme.gap),
          for (final product in _products) ...[
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(child: Text(product.name,
                          style: const TextStyle(color: ValuaTheme.ink, fontSize: 17, fontWeight: FontWeight.w800))),
                      if (product.id == _selectedId)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                          decoration: BoxDecoration(color: ValuaTheme.greenSoft, borderRadius: BorderRadius.circular(999)),
                          child: const Text('Aktif', style: TextStyle(color: ValuaTheme.greenDeep, fontSize: 11, fontWeight: FontWeight.w700)),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(_hppLabel(product),
                      style: const TextStyle(color: ValuaTheme.green, fontSize: 22, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 4),
                  Text('${product.category} · ${product.outputQuantity} ${product.outputUnit} / batch',
                      style: const TextStyle(color: ValuaTheme.muted, fontSize: 12)),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () {
                            setState(() {
                              _selectedId = product.id;
                              _tab = 0;
                            });
                            _recompute();
                          },
                          child: const Text('Buka'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton(
                        tooltip: 'Duplikat',
                        onPressed: () => _duplicate(product),
                        icon: const Icon(Icons.copy_outlined, color: ValuaTheme.muted),
                      ),
                      IconButton(
                        tooltip: 'Hapus',
                        onPressed: () => _confirmDelete(product),
                        icon: const Icon(Icons.delete_outline, color: ValuaTheme.danger),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: ValuaTheme.gap),
          ],
        ],
      );

  Widget _dataTab() => ListView(
        padding: const EdgeInsets.fromLTRB(18, 14, 18, 28),
        children: [
          Text('Data & cadangan', style: Theme.of(context).textTheme.headlineLarge),
          const SizedBox(height: 6),
          const Text('Semua data tetap di perangkatmu. Tanpa akun, tanpa internet.',
              style: TextStyle(color: ValuaTheme.muted, fontSize: 14)),
          const SizedBox(height: ValuaTheme.sectionGap),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SectionTitle('Backup JSON'),
                const SizedBox(height: 8),
                const Text('Ekspor semua produk untuk disimpan, lalu impor kembali bila perlu.',
                    style: TextStyle(color: ValuaTheme.muted, fontSize: 13, height: 1.45)),
                const SizedBox(height: 14),
                GreenPillButton('Ekspor backup', icon: Icons.download_outlined, onPressed: _export),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: _import,
                  icon: const Icon(Icons.upload_outlined, size: 18),
                  label: const Text('Impor backup'),
                ),
              ],
            ),
          ),
          const SizedBox(height: ValuaTheme.gap),
          const AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SectionTitle('Tentang Valua'),
                SizedBox(height: 8),
                Text('Valua 1.0.0 · Gratis untuk UMKM', style: TextStyle(color: ValuaTheme.greenDeep, fontSize: 13, fontWeight: FontWeight.w700)),
                SizedBox(height: 4),
                Text('Hitung HPP per unit, konversi satuan, dan bandingkan harga per kanal penjualan secara offline.',
                    style: TextStyle(color: ValuaTheme.muted, fontSize: 13, height: 1.45)),
              ],
            ),
          ),
        ],
      );
}
