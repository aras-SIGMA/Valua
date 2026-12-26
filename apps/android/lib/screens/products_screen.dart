import 'package:flutter/material.dart';
import 'package:valua_hpp_core/hpp.dart';

import '../models/product.dart';
import '../services/storage.dart';
import '../theme.dart';
import 'product_editor_screen.dart';

class ProductsScreen extends StatefulWidget {
  const ProductsScreen({super.key});

  @override
  State<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends State<ProductsScreen> {
  final _storage = ProductStorage();
  final _calculator = const HppCalculator();
  List<Product> _products = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final products = await _storage.load();
      if (mounted) {
        setState(() {
          _products = products;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _loading = false);
        _snack('Gagal memuat data: $e');
      }
    }
  }

  Future<void> _persist(List<Product> next) async {
    setState(() => _products = next);
    try {
      await _storage.save(next);
    } catch (e) {
      _snack('Gagal menyimpan: $e');
    }
  }

  void _snack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  void _openEditor(Product product) async {
    final updated = await Navigator.of(context).push<Product>(
      MaterialPageRoute(
        builder: (_) => ProductEditorScreen(product: product, calculator: _calculator),
      ),
    );
    if (updated == null) return;
    final next = List<Product>.from(_products);
    final index = next.indexWhere((p) => p.id == updated.id);
    if (index >= 0) {
      next[index] = updated;
    } else {
      next.add(updated);
    }
    await _persist(next);
  }

  void _createProduct() => _openEditor(Product.empty());

  void _duplicate(Product product) {
    final now = DateTime.now().microsecondsSinceEpoch.toString();
    final copy = Product(
      id: now,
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
        title: const Text('Hapus produk?'),
        content: Text('"${product.name}" akan dihapus dari perangkat ini.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: ValuaTheme.danger),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await _persist(_products.where((p) => p.id != product.id).toList());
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
      _snack('${imported.length} produk berhasil diimpor.');
    } on StorageException catch (e) {
      _snack(e.message);
    } catch (e) {
      _snack('Gagal mengimpor: $e');
    }
  }

  String _hppLabel(Product product) {
    try {
      final result = _calculator.calculate(product.toHppInput());
      return '${ValuaTheme.rupiahDesimal(result.hppPerUnit)} / ${product.outputUnit}';
    } on HppValidationError {
      return 'Periksa input';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _brandMark(),
            const SizedBox(width: 10),
            const Text('Valua'),
          ],
        ),
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert),
            color: ValuaTheme.card,
            onSelected: (value) => value == 'export' ? _export() : _import(),
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'export', child: Text('Ekspor backup JSON')),
              PopupMenuItem(value: 'import', child: Text('Impor backup JSON')),
            ],
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : SafeArea(
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  _heroCard(),
                  const SizedBox(height: ValuaTheme.sectionGap),
                  FilledButton.icon(
                    onPressed: _createProduct,
                    icon: const Icon(Icons.add, size: 20),
                    label: const Text('Produk baru'),
                  ),
                  const SizedBox(height: ValuaTheme.sectionGap),
                  Row(
                    children: [
                      const Expanded(
                        child: Text('Daftar produk', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: ValuaTheme.main)),
                      ),
                      const SizedBox(width: 8),
                      Text('${_products.length} item', style: Theme.of(context).textTheme.bodySmall),
                    ],
                  ),
                  const SizedBox(height: ValuaTheme.gap),
                  if (_products.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(28),
                      decoration: ValuaTheme.cardDecoration(),
                      child: const Text(
                        'Belum ada produk. Tekan "Produk baru" untuk mulai menghitung HPP.',
                        style: TextStyle(color: ValuaTheme.secondary, fontSize: 15, height: 1.5),
                      ),
                    )
                  else
                    ..._products.map((p) => Padding(
                          padding: const EdgeInsets.only(bottom: 14),
                          child: _productCard(p),
                        )),
                  const SizedBox(height: 12),
                  const Center(
                    child: Text(
                      'Valua 1.0.0 · Gratis untuk UMKM · Data tersimpan lokal',
                      style: TextStyle(color: ValuaTheme.subtle, fontSize: 12),
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _brandMark() => Container(
        width: 28,
        height: 28,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
          gradient: const LinearGradient(
            colors: [Color(0xFF19B8FF), Color(0xFF7B4BFF)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: const Icon(Icons.account_balance_wallet_outlined, size: 16, color: ValuaTheme.inverseInk),
      );

  Widget _heroCard() => Container(
        padding: const EdgeInsets.all(24),
        decoration: ValuaTheme.cardDecoration(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: ValuaTheme.safeTint,
                borderRadius: BorderRadius.circular(999),
              ),
              child: const Text(
                'TERSIMPAN LOKAL · TANPA AKUN',
                style: TextStyle(color: ValuaTheme.success, fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 0.06),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Hitung HPP & Harga Jual\nAman untuk UMKM',
              style: TextStyle(
                color: ValuaTheme.main,
                fontSize: 26,
                fontWeight: FontWeight.w800,
                height: 1.08,
                letterSpacing: -0.03,
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Catat bahan, kemasan, dan overhead per batch. Lihat harga aman untuk Jual Langsung hingga marketplace, semuanya offline.',
              style: TextStyle(color: ValuaTheme.secondary, fontSize: 14, height: 1.5),
            ),
          ],
        ),
      );

  Widget _productCard(Product product) {
    String batchTotal = '—';
    try {
      batchTotal = ValuaTheme.rupiah(_calculator.calculate(product.toHppInput()).totals.batch);
    } on HppValidationError {
      // biarkan placeholder
    }
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: ValuaTheme.cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  product.name,
                  style: const TextStyle(color: ValuaTheme.main, fontSize: 18, fontWeight: FontWeight.w700),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: ValuaTheme.raised,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(product.category, style: const TextStyle(color: ValuaTheme.link, fontSize: 11, fontWeight: FontWeight.w600)),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            _hppLabel(product),
            style: const TextStyle(color: ValuaTheme.success, fontSize: 22, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          Text('HPP per ${product.outputUnit} · total batch $batchTotal', style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => _openEditor(product),
                  child: const Text('Buka'),
                ),
              ),
              const SizedBox(width: 10),
              IconButton(
                tooltip: 'Duplikat',
                onPressed: () => _duplicate(product),
                icon: const Icon(Icons.copy_outlined, size: 19, color: ValuaTheme.secondary),
              ),
              IconButton(
                tooltip: 'Hapus',
                onPressed: () => _confirmDelete(product),
                icon: const Icon(Icons.delete_outline, size: 19, color: ValuaTheme.danger),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
