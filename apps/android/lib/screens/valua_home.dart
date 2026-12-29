import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:valua_hpp_core/hpp.dart';

import '../models/product.dart';
import '../services/paste_parser.dart';
import '../services/storage.dart';
import '../theme.dart';
import '../widgets/app_ui.dart';
import 'calc_tab.dart';
import 'channels_tab.dart';
import 'materials_tab.dart';

class ValuaHome extends StatefulWidget {
  const ValuaHome({super.key});

  @override
  State<ValuaHome> createState() => _ValuaHomeState();
}

class _ValuaHomeState extends State<ValuaHome> {
  final _storage = ProductStorage();
  final _calculator = const HppCalculator();
  List<Product> _products = [];
  List<MaterialItem> _materials = [];
  String? _selectedId;
  int _tab = 0;
  bool _loading = true;
  HppResult? _result;
  String? _error;
  bool _marketMode = false;
  MarketPriceResult? _marketResult;
  String? _marketError;
  bool _saveInFlight = false;
  bool _saveQueued = false;
  bool _saveMatInFlight = false;
  bool _saveMatQueued = false;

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
      final materials = await _storage.loadMaterials();
      if (!mounted) return;
      setState(() {
        _products = products;
        _materials = materials;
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
      _marketResult = null;
      _marketError = null;
      return;
    }
    try {
      _result = _calculator.calculate(p.toHppInput());
      _error = null;
    } on HppValidationError catch (e) {
      _result = null;
      _error = e.message;
    } catch (_) {
      _result = null;
      _error = 'Periksa input produk.';
    }

    if (_marketMode) {
      if (p.marketPrice <= 0) {
        _marketResult = null;
        _marketError = 'Masukkan harga jual pasar lebih dari Rp 0.';
      } else {
        try {
          _marketResult = _calculator.evaluateMarketPrice(p.toHppInput(), p.marketPrice);
          _marketError = null;
        } on HppValidationError catch (e) {
          _marketResult = null;
          _marketError = e.message;
        } catch (_) {
          _marketResult = null;
          _marketError = 'Periksa harga jual pasar.';
        }
      }
    } else {
      _marketResult = null;
      _marketError = null;
    }
  }

  Future<void> _persist(List<Product> next) async {
    setState(() => _products = next);
    _recompute();
    if (_saveInFlight) {
      _saveQueued = true;
      return;
    }
    _saveInFlight = true;
    try {
      do {
        _saveQueued = false;
        await _storage.save(_products);
      } while (_saveQueued);
    } catch (e) {
      _snack('Gagal menyimpan: $e');
    } finally {
      _saveInFlight = false;
    }
  }

  Future<void> _persistMaterials(List<MaterialItem> next) async {
    setState(() => _materials = next);
    if (_saveMatInFlight) {
      _saveMatQueued = true;
      return;
    }
    _saveMatInFlight = true;
    try {
      do {
        _saveMatQueued = false;
        await _storage.saveMaterials(_materials);
      } while (_saveMatQueued);
    } catch (e) {
      _snack('Gagal menyimpan master bahan: $e');
    } finally {
      _saveMatInFlight = false;
    }
  }

  Future<void> _saveLineToMaster(int index) async {
    final p = _current;
    if (p == null || index < 0 || index >= p.costLines.length) return;
    if (_materials.length >= ProductStorage.maxMaterials) {
      _snack('Maksimal ${ProductStorage.maxMaterials} master bahan.');
      return;
    }
    final line = p.costLines[index];
    final mat = MaterialItem(
      id: 'mat-${DateTime.now().microsecondsSinceEpoch}',
      name: line.name.isEmpty ? 'Bahan' : line.name,
      group: line.group,
      unitPrice: line.unitPrice,
      priceUnit: line.priceUnit,
      updatedAt: DateTime.now().millisecondsSinceEpoch,
    );
    await _persistMaterials([..._materials, mat]);
    final lines = List<CostLine>.from(p.costLines);
    lines[index] = CostLine(
      group: line.group,
      name: line.name,
      quantity: line.quantity,
      unit: line.unit,
      unitPrice: line.unitPrice,
      priceUnit: line.priceUnit,
      materialId: mat.id,
    );
    _update(p.copyWith(costLines: lines));
    _snack('"${mat.name}" disimpan ke Master Bahan.');
  }

  void _unlinkLine(int index) {
    final p = _current;
    if (p == null || index < 0 || index >= p.costLines.length) return;
    final line = p.costLines[index];
    final lines = List<CostLine>.from(p.costLines);
    lines[index] = CostLine(
      group: line.group,
      name: line.name,
      quantity: line.quantity,
      unit: line.unit,
      unitPrice: line.unitPrice,
      priceUnit: line.priceUnit,
      materialId: null,
    );
    _update(p.copyWith(costLines: lines));
    _snack('Tautan Master Bahan dilepas.');
  }

  Future<void> _pickLineFromMaster(int index) async {
    final p = _current;
    if (p == null || index < 0 || index >= p.costLines.length) return;
    final selected = await showDialog<MaterialItem>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Ambil dari Master Bahan'),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView(
            shrinkWrap: true,
            children: [
              for (final m in _materials)
                ListTile(
                  title: Text(m.name),
                  subtitle: Text('${m.group.name} · ${ValuaTheme.rupiah(m.unitPrice)} / ${m.priceUnit}'),
                  onTap: () => Navigator.pop(ctx, m),
                ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Tutup')),
        ],
      ),
    );
    if (selected == null) return;
    final line = p.costLines[index];
    final lines = List<CostLine>.from(p.costLines);
    lines[index] = CostLine(
      group: selected.group,
      name: selected.name,
      quantity: line.quantity,
      unit: line.unit,
      unitPrice: selected.unitPrice,
      priceUnit: selected.priceUnit,
      materialId: selected.id,
    );
    _update(p.copyWith(costLines: lines));
    _snack('Tertaut ke Master: ${selected.name}.');
  }

  Future<void> _editMaterialDialog([MaterialItem? existing]) async {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final priceCtrl = TextEditingController(
      text: existing != null ? existing.unitPrice.toStringAsFixed(0) : '',
    );
    var group = existing?.group ?? CostGroup.bahan;
    var priceUnit = existing?.priceUnit ?? 'kg';

    final saved = await showDialog<MaterialItem>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          title: Text(existing == null ? 'Tambah Master Bahan' : 'Ubah Master Bahan'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  key: const Key('material-name-field'),
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: 'Nama bahan'),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<CostGroup>(
                  value: group,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Kelompok'),
                  items: const [
                    DropdownMenuItem(value: CostGroup.bahan, child: Text('Bahan baku')),
                    DropdownMenuItem(value: CostGroup.kemasan, child: Text('Kemasan & packing')),
                    DropdownMenuItem(value: CostGroup.overhead, child: Text('Overhead batch')),
                  ],
                  onChanged: (v) {
                    if (v != null) setDlg(() => group = v);
                  },
                ),
                const SizedBox(height: 10),
                TextField(
                  key: const Key('material-price-field'),
                  controller: priceCtrl,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(labelText: 'Harga satuan (Rp)'),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  value: supportedUnits.contains(priceUnit) ? priceUnit : 'kg',
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'per satuan'),
                  items: supportedUnits.map((u) => DropdownMenuItem(value: u, child: Text(u))).toList(),
                  onChanged: (v) {
                    if (v != null) setDlg(() => priceUnit = v);
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
            FilledButton(
              onPressed: () {
                final name = nameCtrl.text.trim();
                final price = double.tryParse(priceCtrl.text.replaceAll(',', '.'));
                if (name.isEmpty || price == null || !price.isFinite || price < 0) return;
                Navigator.pop(
                  ctx,
                  existing != null
                      ? existing.copyWith(name: name, group: group, unitPrice: price, priceUnit: priceUnit)
                      : MaterialItem(
                          id: 'mat-${DateTime.now().microsecondsSinceEpoch}',
                          name: name,
                          group: group,
                          unitPrice: price,
                          priceUnit: priceUnit,
                          updatedAt: DateTime.now().millisecondsSinceEpoch,
                        ),
                );
              },
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
    if (saved == null) return;
    if (existing == null) {
      if (_materials.length >= ProductStorage.maxMaterials) {
        _snack('Maksimal ${ProductStorage.maxMaterials} master bahan.');
        return;
      }
      await _persistMaterials([..._materials, saved]);
      _snack('Master bahan ditambahkan.');
    } else {
      await _persistMaterials([
        for (final m in _materials) m.id == saved.id ? saved : m,
      ]);
      final affectedCount = _products.where((p) => p.costLines.any((l) => l.materialId == saved.id)).length;
      final nextProducts = ProductStorage.applyMaterialUpdate(_products, saved);
      await _persist(nextProducts);
      final warned = nextProducts.where((p) => p.costLines.any((l) => l.materialId == saved.id) && _hasMarginWarning(p)).length;
      _snack(
        affectedCount > 0
            ? 'Harga bahan diperbarui · $affectedCount produk terhitung ulang${warned > 0 ? ' ($warned margin tipis)' : ''}.'
            : 'Master bahan diperbarui.',
      );
    }
  }

  Future<void> _deleteMaterial(MaterialItem item) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        final c = ValuaColors.of(ctx);
        return AlertDialog(
          title: const Text('Hapus Master Bahan?'),
          content: Text('"${item.name}" akan dihapus dari Master Bahan. Produk tertaut tetap menyimpan harga terakhir.'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: c.danger, foregroundColor: Colors.white),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Hapus'),
            ),
          ],
        );
      },
    );
    if (ok != true) return;
    await _persistMaterials(_materials.where((m) => m.id != item.id).toList());
    final nextProducts = ProductStorage.unlinkMaterial(_products, item.id);
    await _persist(nextProducts);
    _snack('Master bahan dihapus.');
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
      builder: (ctx) {
        final c = ValuaColors.of(ctx);
        return AlertDialog(
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(color: c.green),
              const SizedBox(height: 18),
              Text('Menghitung…', style: TextStyle(color: c.ink, fontSize: 17, fontWeight: FontWeight.w700)),
            ],
          ),
        );
      },
    );
    await Future<void>.delayed(const Duration(milliseconds: 320));
    if (!mounted) return;
    Navigator.pop(context);
    setState(() => _tab = 1);
  }

  void _newProduct() async {
    if (_products.length >= ProductStorage.maxProducts) {
      _snack('Maksimal ${ProductStorage.maxProducts} produk tersimpan.');
      return;
    }
    final p = Product.empty();
    await _persist([..._products, p]);
    setState(() {
      _selectedId = p.id;
      _tab = 0;
    });
    _recompute();
  }

  void _duplicate(Product product) {
    if (_products.length >= ProductStorage.maxProducts) {
      _snack('Maksimal ${ProductStorage.maxProducts} produk tersimpan.');
      return;
    }
    final copyName = '${product.name} (salinan)';
    final copy = Product(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      name: copyName.length > ProductStorage.maxTextLength
          ? copyName.substring(0, ProductStorage.maxTextLength)
          : copyName,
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
      builder: (ctx) {
        final c = ValuaColors.of(ctx);
        return AlertDialog(
          title: const Text('Hapus produk?'),
          content: Text('"${product.name}" akan dihapus dari perangkat ini.'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: c.danger, foregroundColor: Colors.white),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Hapus'),
            ),
          ],
        );
      },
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
      await _storage.shareBackup(_products, _materials);
    } catch (e) {
      _snack('Gagal mengekspor: $e');
    }
  }

  Future<void> _import() async {
    try {
      final backup = await _storage.pickAndParseBackupData();
      final next = List<Product>.from(_products);
      for (final item in backup.products) {
        final index = next.indexWhere((p) => p.id == item.id);
        if (index >= 0) {
          next[index] = item;
        } else {
          next.add(item);
        }
      }
      if (next.length > ProductStorage.maxProducts) {
        _snack('Total produk melebihi batas ${ProductStorage.maxProducts} item.');
        return;
      }
      final nextMaterials = List<MaterialItem>.from(_materials);
      for (final mat in backup.materials) {
        final idx = nextMaterials.indexWhere((m) => m.id == mat.id);
        if (idx >= 0) {
          nextMaterials[idx] = mat;
        } else {
          nextMaterials.add(mat);
        }
      }
      if (nextMaterials.length > ProductStorage.maxMaterials) {
        _snack('Total master bahan melebihi batas ${ProductStorage.maxMaterials} item.');
        return;
      }
      await _persistMaterials(nextMaterials);
      await _persist(next);
      setState(() => _selectedId ??= next.firstOrNull?.id);
      _recompute();
      _snack('${backup.products.length} produk berhasil diimpor.');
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
    final cSheet = ValuaColors.of(context);
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: cSheet.cardSolid,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
      builder: (ctx) {
        final c = ValuaColors.of(ctx);
        return StatefulBuilder(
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
                  Text(
                    'Pemroses lokal (offline) membuat draf biaya. Baris yang tidak pasti ditandai perlu_cek.',
                    style: TextStyle(color: c.muted, fontSize: 13, height: 1.45),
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
                      child: Text(parsed!.error!, style: TextStyle(color: c.danger, fontSize: 13)),
                    ),
                  GreenPillButton('Buat draf', icon: Icons.auto_fix_high_outlined, onPressed: () =>
                      setSheet(() => parsed = PasteParser.parse(controller.text))),
                  if (parsed != null && parsed!.lines.isNotEmpty) ...[
                    const SizedBox(height: 18),
                    Text('${parsed!.lines.length} baris draf',
                        style: TextStyle(color: c.ink, fontSize: 16, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 10),
                    for (final line in parsed!.lines)
                      Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: line.needsCheck ? c.warningSoft : c.inset,
                          borderRadius: BorderRadius.circular(ValuaTheme.radiusControl),
                          border: Border.all(color: line.needsCheck ? c.warning.withValues(alpha: 0.5) : c.insetBorder),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(child: Text(line.name, style: TextStyle(color: c.ink, fontSize: 14, fontWeight: FontWeight.w700))),
                                if (line.needsCheck)
                                  Text('perlu_cek', style: TextStyle(color: c.warning, fontSize: 11, fontWeight: FontWeight.w700)),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text('${line.quantity} ${line.unit} × ${ValuaTheme.rupiah(line.unitPrice)}/${line.priceUnit} · ${line.group.name}',
                                style: TextStyle(color: c.muted, fontSize: 12)),
                            if (line.reason != null)
                              Text(line.reason!, style: TextStyle(color: c.warning, fontSize: 12)),
                          ],
                        ),
                      ),
                    const SizedBox(height: 8),
                    FilledButton(
                      onPressed: () {
                        final p = _current;
                        if (p == null) return;
                        if (p.costLines.length + parsed!.lines.length > ProductStorage.maxCostLines) {
                          _snack('Maksimal ${ProductStorage.maxCostLines} baris biaya per produk.');
                          return;
                        }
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
        );
      },
    );
  }

  bool _hasMarginWarning(Product p) {
    try {
      return _calculator.calculate(p.toHppInput()).channels.any((c) => c.warning);
    } catch (_) {
      return false;
    }
  }

  String _hppLabel(Product p) {
    try {
      return '${ValuaTheme.rupiahDesimal(_calculator.calculate(p.toHppInput()).hppPerUnit)} / ${p.outputUnit}';
    } catch (_) {
      return 'Periksa input';
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = ValuaColors.of(context);
    final p = _current;
    return ValuaBackdrop(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: _loading
            ? Center(child: CircularProgressIndicator(color: c.green))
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
                        materials: _materials,
                        onUpdate: _update,
                        onSaveLineToMaster: _saveLineToMaster,
                        onPickLineFromMaster: _pickLineFromMaster,
                        onUnlinkLine: _unlinkLine,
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
                        marketMode: _marketMode,
                        marketResult: _marketResult,
                        marketError: _marketError,
                        onToggleMarketMode: (isMarket) {
                          setState(() => _marketMode = isMarket);
                          if (isMarket && p.marketPrice <= 0 && p.targetNet > 0) {
                            _update(p.copyWith(marketPrice: p.targetNet));
                          } else {
                            setState(_recompute);
                          }
                        },
                        onMarketPriceChanged: (price) => _update(p.copyWith(marketPrice: price)),
                        onEditChannel: _editChannel,
                      )
                    else
                      const SizedBox.shrink(),
                    _productsTab(c),
                    MaterialsTab(
                      materials: _materials,
                      products: _products,
                      onAdd: () => _editMaterialDialog(),
                      onEdit: _editMaterialDialog,
                      onDelete: _deleteMaterial,
                    ),
                    _dataTab(c),
                  ],
                ),
              ),
        bottomNavigationBar: _loading
            ? null
            : ClipRRect(
                borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: c.navBar,
                      border: Border(top: BorderSide(color: c.navBarBorder)),
                    ),
                    child: NavigationBar(
                      labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
                      selectedIndex: _tab,
                      onDestinationSelected: (i) => setState(() => _tab = i),
                      destinations: const [
                        NavigationDestination(icon: Icon(Icons.calculate_outlined), label: 'Hitung'),
                        NavigationDestination(icon: Icon(Icons.storefront_outlined), label: 'Kanal'),
                        NavigationDestination(icon: Icon(Icons.inventory_2_outlined), label: 'Produk'),
                        NavigationDestination(icon: Icon(Icons.inventory_outlined), label: 'Bahan'),
                        NavigationDestination(icon: Icon(Icons.backup_outlined), label: 'Data'),
                      ],
                    ),
                  ),
                ),
              ),
      ),
    );
  }

  Widget _productsTab(ValuaColors c) => ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: [
          const BrandHeading('Produk'),
          const SizedBox(height: ValuaTheme.spaceSm),
          Text('${_products.length} produk tersimpan lokal di perangkat ini.',
              style: TextStyle(color: c.muted, fontSize: 14)),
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
                      Expanded(
                        child: Text(
                          product.name,
                          style: TextStyle(color: c.ink, fontSize: 17, fontWeight: FontWeight.w800),
                        ),
                      ),
                      if (product.id == _selectedId)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                          decoration: BoxDecoration(color: c.greenSoft, borderRadius: BorderRadius.circular(999)),
                          child: Text('Aktif', style: TextStyle(color: c.greenDeep, fontSize: 11, fontWeight: FontWeight.w700)),
                        ),
                    ],
                  ),
                  if (_hasMarginWarning(product)) ...[
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                      decoration: BoxDecoration(color: c.dangerSoft, borderRadius: BorderRadius.circular(999)),
                      child: Text('Margin tipis', style: TextStyle(color: c.danger, fontSize: 11, fontWeight: FontWeight.w700)),
                    ),
                  ],
                  const SizedBox(height: 8),
                  Text(_hppLabel(product),
                      style: TextStyle(
                        color: c.greenDeep,
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      )),
                  const SizedBox(height: 4),
                  Text('${product.category} · ${product.outputQuantity} ${product.outputUnit} / batch',
                      style: TextStyle(color: c.muted, fontSize: 12)),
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
                        icon: Icon(Icons.copy_outlined, color: c.muted),
                      ),
                      IconButton(
                        tooltip: 'Hapus',
                        onPressed: () => _confirmDelete(product),
                        icon: Icon(Icons.delete_outline, color: c.danger),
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

  Widget _dataTab(ValuaColors c) => ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: [
          const BrandHeading('Data & cadangan'),
          const SizedBox(height: ValuaTheme.spaceSm),
          Text('Semua data tetap di perangkatmu. Tanpa akun, tanpa internet.',
              style: TextStyle(color: c.muted, fontSize: 14)),
          const SizedBox(height: ValuaTheme.sectionGap),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SectionTitle('Cadangan & Pindah Data'),
                const SizedBox(height: 8),
                Text(
                  'Simpan salinan daftar produk dan Master Bahan ke satu file agar aman saat ganti HP atau hapus aplikasi.',
                  style: TextStyle(color: c.muted, fontSize: 13, height: 1.45),
                ),
                const SizedBox(height: 16),
                GreenPillButton('Simpan Salinan Data', icon: Icons.download_outlined, onPressed: _export),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: _import,
                  icon: const Icon(Icons.upload_outlined, size: 18),
                  label: const Text('Muat Salinan Data'),
                ),
              ],
            ),
          ),
          const SizedBox(height: ValuaTheme.gap),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SectionTitle('Tentang Valua'),
                const SizedBox(height: 8),
                Text('Valua 1.1.0-beta · Gratis untuk UMKM',
                    style: TextStyle(color: c.greenDeep, fontSize: 13, fontWeight: FontWeight.w800)),
                const SizedBox(height: 4),
                Text('Hitung HPP per unit, bank harga bahan, cek harga pasar, dan bandingkan kanal penjualan secara offline.',
                    style: TextStyle(color: c.muted, fontSize: 13, height: 1.45)),
              ],
            ),
          ),
        ],
      );
}
