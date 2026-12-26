import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:valua_hpp_core/hpp.dart';

import '../models/product.dart';
import '../services/paste_parser.dart';
import '../theme.dart';

class ProductEditorScreen extends StatefulWidget {
  final Product product;
  final HppCalculator calculator;

  const ProductEditorScreen({
    super.key,
    required this.product,
    required this.calculator,
  });

  @override
  State<ProductEditorScreen> createState() => _ProductEditorScreenState();
}

class _ProductEditorScreenState extends State<ProductEditorScreen> {
  late Product _product;
  HppResult? _result;
  String? _error;

  @override
  void initState() {
    super.initState();
    _product = widget.product;
    _recompute();
  }

  void _recompute() {
    try {
      _result = widget.calculator.calculate(_product.toHppInput());
      _error = null;
    } on HppValidationError catch (e) {
      _result = null;
      _error = e.message;
    }
  }

  void _update(Product next) {
    setState(() {
      _product = next;
      _recompute();
    });
  }

  void _updateLine(int index, CostLine line) {
    final lines = List<CostLine>.from(_product.costLines);
    lines[index] = line;
    _update(_product.copyWith(costLines: lines));
  }

  void _addLine(CostGroup group) {
    final lines = [
      ..._product.costLines,
      CostLine(
        group: group,
        name: 'Item baru',
        quantity: 1,
        unit: group == CostGroup.overhead ? 'batch' : 'pcs',
        unitPrice: 0,
        priceUnit: group == CostGroup.overhead ? 'batch' : 'pcs',
      ),
    ];
    _update(_product.copyWith(costLines: lines));
  }

  void _removeLine(int index) {
    final lines = List<CostLine>.from(_product.costLines);
    lines.removeAt(index);
    _update(_product.copyWith(costLines: lines));
  }

  void _copySummary() {
    if (_result == null) return;
    final buffer = StringBuffer()
      ..writeln('Valua · ${_product.name}')
      ..writeln('HPP per ${_product.outputUnit}: ${ValuaTheme.rupiahDesimal(_result!.hppPerUnit)}')
      ..writeln('Total batch: ${ValuaTheme.rupiah(_result!.totals.batch)}')
      ..writeln('Target bersih: ${ValuaTheme.rupiah(_product.targetNet)}')
      ..writeln('Harga jual per kanal:');
    for (final ch in _result!.channels) {
      final label = _product.channels.firstWhere((c) => c.id == ch.id).label;
      buffer.writeln(
          '• $label: ${ValuaTheme.rupiah(ch.price.toDouble())} (bersih ${ValuaTheme.rupiah(ch.netReceived)}${ch.warning ? ' · PERINGATAN MARGIN' : ''})');
    }
    Clipboard.setData(ClipboardData(text: buffer.toString()));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Ringkasan disalin. Siap ditempel ke WhatsApp.')),
    );
  }

  Future<void> _showPasteSheet() async {
    final controller = TextEditingController();
    PasteParseResult? parsed;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: ValuaTheme.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 20,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Tempel catatan belanja', style: Theme.of(ctx).textTheme.titleLarge),
                const SizedBox(height: 8),
                const Text(
                  'Pemroses lokal (offline) membuat draf tabel biaya. Baris yang tidak pasti ditandai kuning perlu_cek dan wajib kamu periksa.',
                  style: TextStyle(color: ValuaTheme.secondary, fontSize: 14, height: 1.5),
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
                    child: Text(parsed!.error!, style: const TextStyle(color: ValuaTheme.danger, fontSize: 14)),
                  ),
                FilledButton.icon(
                  onPressed: () => setSheet(() => parsed = PasteParser.parse(controller.text)),
                  icon: const Icon(Icons.auto_fix_high_outlined, size: 18),
                  label: const Text('Buat draf'),
                ),
                if (parsed != null && parsed!.lines.isNotEmpty) ...[
                  const SizedBox(height: 18),
                  Text('${parsed!.lines.length} baris draf', style: const TextStyle(color: ValuaTheme.main, fontSize: 16, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 10),
                  ...parsed!.lines.map((line) => Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: ValuaTheme.raised,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: line.needsCheck ? ValuaTheme.warning.withValues(alpha: 0.5) : ValuaTheme.inset),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(child: Text(line.name, style: const TextStyle(color: ValuaTheme.main, fontSize: 14, fontWeight: FontWeight.w600))),
                                if (line.needsCheck)
                                  const Text('perlu_cek', style: TextStyle(color: ValuaTheme.warning, fontSize: 11, fontWeight: FontWeight.w700)),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${line.quantity} ${line.unit} × ${ValuaTheme.rupiah(line.unitPrice)}/${line.priceUnit}',
                              style: const TextStyle(color: ValuaTheme.secondary, fontSize: 13),
                            ),
                            if (line.reason != null)
                              Text(line.reason!, style: const TextStyle(color: ValuaTheme.warning, fontSize: 12)),
                          ],
                        ),
                      )),
                  FilledButton(
                    onPressed: () {
                      final drafts = parsed!.lines;
                      _update(_product.copyWith(costLines: [..._product.costLines, ...drafts.map((d) => d.toCostLine())]));
                      Navigator.pop(ctx);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('${drafts.length} baris ditambahkan. Periksa baris bertanda perlu_cek.')),
                      );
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

  Future<void> _editChannel(ChannelConfig channel) async {
    final commissionCtrl = TextEditingController(text: (channel.commissionRate * 100).toStringAsFixed(0));
    final feeCtrl = TextEditingController(text: channel.fixedFee.toStringAsFixed(0));
    final saved = await showDialog<ChannelConfig>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: ValuaTheme.card,
        title: Text(channel.label),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: commissionCtrl,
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
              final rate = (double.tryParse(commissionCtrl.text.replaceAll(',', '.')) ?? 0) / 100;
              final fee = double.tryParse(feeCtrl.text.replaceAll(RegExp(r'[.,]'), '')) ?? 0;
              Navigator.pop(ctx, channel.copyWith(commissionRate: rate, fixedFee: fee));
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
    if (saved == null) return;
    final channels = List<ChannelConfig>.from(_product.channels);
    final index = channels.indexWhere((c) => c.id == saved.id);
    if (index >= 0) channels[index] = saved;
    _update(_product.copyWith(channels: channels));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Edit Produk'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, _product),
            child: const Text('Selesai', style: TextStyle(color: ValuaTheme.link, fontSize: 15, fontWeight: FontWeight.w600)),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            _summaryCard(),
            const SizedBox(height: ValuaTheme.sectionGap),
            _identityCard(),
            const SizedBox(height: ValuaTheme.sectionGap),
            _pasteCard(),
            const SizedBox(height: ValuaTheme.sectionGap),
            _costSection(CostGroup.bahan, 'Bahan baku'),
            const SizedBox(height: 16),
            _costSection(CostGroup.kemasan, 'Kemasan & packing'),
            const SizedBox(height: 16),
            _costSection(CostGroup.overhead, 'Overhead batch'),
            const SizedBox(height: ValuaTheme.sectionGap),
            _settingsCard(),
            const SizedBox(height: ValuaTheme.sectionGap),
            _channelsCard(),
            const SizedBox(height: ValuaTheme.sectionGap),
            OutlinedButton.icon(
              onPressed: _result == null ? null : _copySummary,
              icon: const Icon(Icons.share_outlined, size: 18),
              label: const Text('Salin ringkasan ke WhatsApp'),
            ),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  Widget _sectionTitle(String title) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Text(title, style: const TextStyle(color: ValuaTheme.main, fontSize: 18, fontWeight: FontWeight.w700)),
      );

  Widget _summaryCard() {
    final warningChannels = _result?.channels.where((c) => c.warning).length ?? 0;
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: ValuaTheme.cardDecoration(
        borderColor: _error != null || warningChannels > 0 ? ValuaTheme.danger.withValues(alpha: 0.5) : null,
        width: _error != null || warningChannels > 0 ? 1.5 : 1,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('HPP PER ${_product.outputUnit.toUpperCase()}', style: const TextStyle(color: ValuaTheme.link, fontSize: 12, fontWeight: FontWeight.w700, letterSpacing: 0.08)),
          const SizedBox(height: 8),
          Text(
            _result == null ? '—' : ValuaTheme.rupiahDesimal(_result!.hppPerUnit),
            style: const TextStyle(color: ValuaTheme.main, fontSize: 34, fontWeight: FontWeight.w800, letterSpacing: -0.03),
          ),
          const SizedBox(height: 4),
          Text(
            'per ${_product.outputUnit} · total batch ${_result == null ? '—' : ValuaTheme.rupiah(_result!.totals.batch.toDouble())}',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(_error!, style: const TextStyle(color: ValuaTheme.danger, fontSize: 14)),
          ] else if (warningChannels > 0) ...[
            const SizedBox(height: 12),
            Text(
              '$warningChannels kanal punya uang bersih di bawah HPP + 15%. Naikkan target atau cek komisi.',
              style: const TextStyle(color: ValuaTheme.danger, fontSize: 13, height: 1.45),
            ),
          ] else ...[
            const SizedBox(height: 12),
            const Text('Margin aman di semua kanal ✓', style: TextStyle(color: ValuaTheme.success, fontSize: 13, fontWeight: FontWeight.w600)),
          ],
        ],
      ),
    );
  }

  Widget _identityCard() => Container(
        padding: const EdgeInsets.all(20),
        decoration: ValuaTheme.cardDecoration(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _sectionTitle('Identitas produk'),
            TextFormField(
              key: const Key('product-name'),
              initialValue: _product.name,
              decoration: const InputDecoration(labelText: 'Nama produk'),
              onChanged: (value) => _update(_product.copyWith(name: value)),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              isExpanded: true,
              initialValue: productCategories.contains(_product.category) ? _product.category : 'Lainnya',
              decoration: const InputDecoration(labelText: 'Kategori'),
              items: productCategories.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
              onChanged: (value) {
                if (value != null) _update(_product.copyWith(category: value));
              },
            ),
          ],
        ),
      );

  Widget _pasteCard() => Container(
        padding: const EdgeInsets.all(20),
        decoration: ValuaTheme.cardDecoration(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _sectionTitle('Tempel catatan belanja'),
            const Text(
              'Pemroses lokal membuat draf biaya saat offline. Baris ambigu ditandai perlu_cek.',
              style: TextStyle(color: ValuaTheme.secondary, fontSize: 14, height: 1.5),
            ),
            const SizedBox(height: 14),
            OutlinedButton.icon(
              onPressed: _showPasteSheet,
              icon: const Icon(Icons.content_paste_go_outlined, size: 18),
              label: const Text('Tempel & buat draf'),
            ),
          ],
        ),
      );

  Widget _costSection(CostGroup group, String title) {
    final indexes = <int>[];
    for (var i = 0; i < _product.costLines.length; i++) {
      if (_product.costLines[i].group == group) indexes.add(i);
    }
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: ValuaTheme.cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: _sectionTitle(title)),
              TextButton.icon(
                onPressed: () => _addLine(group),
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Tambah'),
              ),
            ],
          ),
          if (indexes.isEmpty)
            const Text('Belum ada baris.', style: TextStyle(color: ValuaTheme.subtle, fontSize: 14))
          else
            ...indexes.map((index) => _costLineCard(index, _product.costLines[index])),
        ],
      ),
    );
  }

  Widget _costLineCard(int index, CostLine line) {
    final cost = line.quantity * line.unitPrice;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: ValuaTheme.raised,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  key: ValueKey('line-$index-name'),
                  initialValue: line.name,
                  decoration: const InputDecoration(labelText: 'Nama item', isDense: true),
                  onChanged: (v) => _updateLine(index, CostLine(
                    group: line.group, name: v, quantity: line.quantity, unit: line.unit,
                    unitPrice: line.unitPrice, priceUnit: line.priceUnit)),
                ),
              ),
              IconButton(
                tooltip: 'Hapus baris',
                onPressed: () => _removeLine(index),
                icon: const Icon(Icons.close, size: 18, color: ValuaTheme.danger),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                flex: 3,
                child: _numberField(
                  key: ValueKey('line-$index-qty'),
                  label: 'Jumlah',
                  value: line.quantity,
                  onChanged: (v) => _updateLine(index, CostLine(
                    group: line.group, name: line.name, quantity: v, unit: line.unit,
                    unitPrice: line.unitPrice, priceUnit: line.priceUnit)),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 3,
                child: _unitDropdown(
                  value: line.unit,
                  onChanged: (v) => _updateLine(index, CostLine(
                    group: line.group, name: line.name, quantity: line.quantity, unit: v,
                    unitPrice: line.unitPrice, priceUnit: line.priceUnit)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                flex: 3,
                child: _numberField(
                  key: ValueKey('line-$index-price'),
                  label: 'Harga satuan (Rp)',
                  value: line.unitPrice,
                  onChanged: (v) => _updateLine(index, CostLine(
                    group: line.group, name: line.name, quantity: line.quantity, unit: line.unit,
                    unitPrice: v, priceUnit: line.priceUnit)),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 3,
                child: _unitDropdown(
                  value: line.priceUnit,
                  label: 'per satuan',
                  onChanged: (v) => _updateLine(index, CostLine(
                    group: line.group, name: line.name, quantity: line.quantity, unit: line.unit,
                    unitPrice: line.unitPrice, priceUnit: v)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerRight,
            child: Text('± ${ValuaTheme.rupiah(cost)}', style: const TextStyle(color: ValuaTheme.subtle, fontSize: 12)),
          ),
        ],
      ),
    );
  }

  Widget _numberField({
    Key? key,
    required String label,
    required double value,
    required ValueChanged<double> onChanged,
  }) {
    return TextFormField(
      key: key,
      initialValue: value == value.roundToDouble() ? value.toStringAsFixed(0) : value.toString(),
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      decoration: InputDecoration(labelText: label, isDense: true),
      onChanged: (v) => onChanged(double.tryParse(v.replaceAll(',', '.')) ?? 0),
    );
  }

  Widget _unitDropdown({
    required String value,
    String label = 'Satuan',
    required ValueChanged<String> onChanged,
  }) {
    final items = supportedUnits.contains(value) ? supportedUnits : [value, ...supportedUnits];
    return DropdownButtonFormField<String>(
      isExpanded: true,
      initialValue: value,
      decoration: InputDecoration(labelText: label, isDense: true),
      items: items.map((u) => DropdownMenuItem(value: u, child: Text(u))).toList(),
      onChanged: (v) {
        if (v != null) onChanged(v);
      },
    );
  }

  Widget _settingsCard() => Container(
        padding: const EdgeInsets.all(20),
        decoration: ValuaTheme.cardDecoration(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _sectionTitle('Output & target'),
            Row(
              children: [
                Expanded(
                  flex: 2,
                  child: _numberField(
                    key: const Key('output-qty'),
                    label: 'Jumlah output / batch',
                    value: _product.outputQuantity,
                    onChanged: (v) => _update(_product.copyWith(outputQuantity: v)),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _unitDropdown(
                    value: _product.outputUnit,
                    label: 'Satuan output',
                    onChanged: (v) => _update(_product.copyWith(outputUnit: v)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            _numberField(
              key: const Key('target-net'),
              label: 'Target bersih / unit (Rp)',
              value: _product.targetNet,
              onChanged: (v) => _update(_product.copyWith(targetNet: v)),
            ),
            const SizedBox(height: 16),
            const Text('Pembulatan harga ke atas', style: TextStyle(color: ValuaTheme.secondary, fontSize: 14)),
            const SizedBox(height: 8),
            Row(
              children: [500, 1000].map((step) => Expanded(
                child: Padding(
                  padding: EdgeInsets.only(right: step == 500 ? 8 : 0),
                  child: ChoiceChip(
                    label: Text('Rp $step'),
                    selected: _product.roundingStep == step,
                    onSelected: (_) => _update(_product.copyWith(roundingStep: step)),
                    selectedColor: ValuaTheme.main,
                    labelStyle: TextStyle(
                      color: _product.roundingStep == step ? ValuaTheme.inverseInk : ValuaTheme.secondary,
                      fontWeight: FontWeight.w600,
                    ),
                    backgroundColor: ValuaTheme.raised,
                  ),
                ),
              )).toList(),
            ),
            const SizedBox(height: 8),
            Material(
              color: Colors.transparent,
              child: SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('PPN 11% atas komisi', style: TextStyle(color: ValuaTheme.main, fontSize: 15)),
                subtitle: const Text('Aktifkan bila kanal memungut PPN atas potongan.', style: TextStyle(color: ValuaTheme.subtle, fontSize: 12)),
                value: _product.ppnOnCommission,
                onChanged: (v) => _update(_product.copyWith(ppnOnCommission: v)),
              ),
            ),
          ],
        ),
      );

  Widget _channelsCard() {
    final resultsById = {for (final r in _result?.channels ?? const <ChannelResult>[]) r.id: r};
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: ValuaTheme.cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionTitle('Perbandingan harga per kanal'),
          const Text(
            'Ketuk kanal untuk mengubah komisi & biaya tetap sesuai tarif tokomu.',
            style: TextStyle(color: ValuaTheme.secondary, fontSize: 13, height: 1.5),
          ),
          const SizedBox(height: 12),
          ..._product.channels.map((channel) {
            final res = resultsById[channel.id];
            final warning = res?.warning ?? false;
            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              decoration: BoxDecoration(
                color: res != null && res.price > 0 && !warning ? ValuaTheme.safeTint : ValuaTheme.raised,
                borderRadius: BorderRadius.circular(16),
                border: warning ? Border.all(color: ValuaTheme.danger.withValues(alpha: 0.6)) : null,
              ),
              child: Material(
                color: Colors.transparent,
                child: ListTile(
                onTap: () => _editChannel(channel),
                title: Text(channel.label, style: TextStyle(
                  color: res != null && res.price > 0 && !warning ? ValuaTheme.success : ValuaTheme.main,
                  fontSize: 15, fontWeight: FontWeight.w600)),
                subtitle: Text(
                  '${(channel.commissionRate * 100).toStringAsFixed(0)}% + ${ValuaTheme.rupiah(channel.fixedFee)}'
                  '${res == null ? '' : ' · bersih ${ValuaTheme.rupiah(res.netReceived)}'}',
                  style: TextStyle(color: warning ? ValuaTheme.danger : ValuaTheme.secondary, fontSize: 12),
                ),
                trailing: Text(
                  res == null ? '—' : ValuaTheme.rupiah(res.price.toDouble()),
                  style: TextStyle(
                    color: warning ? ValuaTheme.danger : ValuaTheme.main,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}
