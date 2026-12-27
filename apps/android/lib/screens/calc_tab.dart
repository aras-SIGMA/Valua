import 'package:flutter/material.dart';
import 'package:valua_hpp_core/hpp.dart';

import '../models/product.dart';
import '../theme.dart';
import '../widgets/app_ui.dart';

class CalcTab extends StatelessWidget {
  final Product product;
  final HppResult? result;
  final String? error;
  final ValueChanged<Product> onUpdate;
  final VoidCallback onPaste;
  final VoidCallback onCalculate;

  const CalcTab({
    super.key,
    required this.product,
    required this.result,
    required this.error,
    required this.onUpdate,
    required this.onPaste,
    required this.onCalculate,
  });

  @override
  Widget build(BuildContext context) => ListView(
        padding: const EdgeInsets.fromLTRB(18, 14, 18, 28),
        children: [
          Text('Hitung HPP', style: Theme.of(context).textTheme.headlineLarge),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  key: const Key('product-name'),
                  initialValue: product.name,
                  style: const TextStyle(color: ValuaTheme.muted, fontSize: 14),
                  decoration: const InputDecoration(
                    labelText: 'Nama produk',
                    labelStyle: TextStyle(color: ValuaTheme.greenDeep, fontSize: 11, fontWeight: FontWeight.w700),
                    isDense: true,
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.zero,
                  ),
                  onChanged: (v) => onUpdate(product.copyWith(name: v)),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                decoration: BoxDecoration(
                  color: ValuaTheme.greenSoft,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    key: const Key('product-category'),
                    value: productCategories.contains(product.category) ? product.category : 'Lainnya',
                    isDense: true,
                    iconSize: 16,
                    dropdownColor: ValuaTheme.card,
                    style: const TextStyle(color: ValuaTheme.greenDeep, fontSize: 11, fontWeight: FontWeight.w700),
                    items: productCategories
                        .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) onUpdate(product.copyWith(category: v));
                    },
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: ValuaTheme.sectionGap),
          _resultCard(),
          const SizedBox(height: ValuaTheme.gap),
          _batchCard(),
          const SizedBox(height: ValuaTheme.gap),
          _costCard(),
          const SizedBox(height: ValuaTheme.gap),
          _pasteCard(),
          const SizedBox(height: ValuaTheme.sectionGap),
          GreenPillButton('Hitung & lihat kanal', key: const Key('calculate-button'), onPressed: onCalculate),
        ],
      );

  Widget _resultCard() {
    final warnings = result?.channels.where((c) => c.warning).length ?? 0;
    final danger = error != null || warnings > 0;
    return AppCard(
      borderColor: danger ? ValuaTheme.danger.withValues(alpha: 0.45) : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FieldLabel('HPP per ${product.outputUnit}'),
          Text(
            result == null ? '—' : ValuaTheme.rupiahDesimal(result!.hppPerUnit),
            style: const TextStyle(color: ValuaTheme.ink, fontSize: 38, fontWeight: FontWeight.w800, letterSpacing: -0.04),
          ),
          const SizedBox(height: 4),
          Text(
            'Total batch ${result == null ? '—' : ValuaTheme.rupiah(result!.totals.batch)}',
            style: const TextStyle(color: ValuaTheme.muted, fontSize: 13),
          ),
          const SizedBox(height: 12),
          if (error != null)
            Text(error!, style: const TextStyle(color: ValuaTheme.danger, fontSize: 13, height: 1.4))
          else if (warnings > 0)
            Text(
              '$warnings kanal punya uang bersih di bawah HPP + 15%. Naikkan target atau cek komisi.',
              style: const TextStyle(color: ValuaTheme.danger, fontSize: 13, height: 1.4),
            )
          else
            const Text('Margin aman di semua kanal ✓', style: TextStyle(color: ValuaTheme.greenDeep, fontSize: 13, fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }

  Widget _batchCard() => AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SectionTitle('Batch & target'),
            const SizedBox(height: 14),
            const FieldLabel('Jumlah output per batch'),
            Row(
              children: [
                Expanded(
                  flex: 3,
                  child: QuantityStepper(
                    key: const Key('output-stepper'),
                    fieldKey: const Key('output-qty'),
                    value: product.outputQuantity,
                    step: product.outputUnit == 'porsi' || product.outputUnit == 'pcs' ? 1 : 0.5,
                    onChanged: (v) => onUpdate(product.copyWith(outputQuantity: v)),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 2,
                  child: UnitDropdown(
                    value: product.outputUnit,
                    items: supportedUnits,
                    onChanged: (v) => onUpdate(product.copyWith(outputUnit: v)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            NumberField(
              fieldKey: const Key('target-net'),
              label: 'Target uang bersih per unit (Rp)',
              value: product.targetNet,
              onChanged: (v) => onUpdate(product.copyWith(targetNet: v)),
            ),
            const SizedBox(height: 14),
            const FieldLabel('Pembulatan harga ke atas'),
            Row(
              children: [500, 1000].map((step) => Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(right: step == 500 ? 8 : 0),
                      child: ChoiceChip(
                        label: Text('Rp $step'),
                        selected: product.roundingStep == step,
                        onSelected: (_) => onUpdate(product.copyWith(roundingStep: step)),
                        selectedColor: ValuaTheme.greenSoft,
                        side: const BorderSide(color: ValuaTheme.insetBorder),
                        backgroundColor: ValuaTheme.inset,
                        labelStyle: TextStyle(
                          color: product.roundingStep == step ? ValuaTheme.greenDeep : ValuaTheme.muted,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  )).toList(),
            ),
            Material(
              color: Colors.transparent,
              child: SwitchListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                title: const Text('PPN 11% atas komisi', style: TextStyle(color: ValuaTheme.ink, fontSize: 14, fontWeight: FontWeight.w600)),
                subtitle: const Text('Bila kanal memungut PPN atas potongan.', style: TextStyle(color: ValuaTheme.muted, fontSize: 12)),
                value: product.ppnOnCommission,
                onChanged: (v) => onUpdate(product.copyWith(ppnOnCommission: v)),
              ),
            ),
          ],
        ),
      );

  Widget _costCard() {
    const groups = [
      (CostGroup.bahan, 'Bahan baku'),
      (CostGroup.kemasan, 'Kemasan & packing'),
      (CostGroup.overhead, 'Overhead batch'),
    ];
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionTitle('Daftar biaya (${product.costLines.length})'),
          const SizedBox(height: 14),
          for (final entry in groups) ...[
            Text(entry.$2, style: const TextStyle(color: ValuaTheme.greenDeep, fontSize: 13, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            for (var i = 0; i < product.costLines.length; i++) ...[
              if (product.costLines[i].group == entry.$1) ...[
                _costRow(i, product.costLines[i]),
                const SizedBox(height: 10),
              ],
            ],
            const SizedBox(height: 6),
          ],
          OutlinedButton.icon(
            onPressed: () => _addLine(CostGroup.bahan),
            icon: const Icon(Icons.add, size: 18),
            label: const Text('Tambah biaya'),
          ),
        ],
      ),
    );
  }

  CostLine _with(CostLine line, {String? name, double? quantity, String? unit, double? unitPrice, String? priceUnit}) =>
      CostLine(
        group: line.group,
        name: name ?? line.name,
        quantity: quantity ?? line.quantity,
        unit: unit ?? line.unit,
        unitPrice: unitPrice ?? line.unitPrice,
        priceUnit: priceUnit ?? line.priceUnit,
      );

  void _addLine(CostGroup group) {
    final unit = group == CostGroup.overhead ? 'batch' : 'pcs';
    onUpdate(product.copyWith(costLines: [
      ...product.costLines,
      CostLine(
        group: group,
        name: 'Item baru',
        quantity: 1,
        unit: unit,
        unitPrice: 0,
        priceUnit: unit,
      ),
    ]));
  }

  Widget _costRow(int index, CostLine line) => Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: ValuaTheme.inset,
          borderRadius: BorderRadius.circular(ValuaTheme.radiusControl),
          border: Border.all(color: ValuaTheme.insetBorder),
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
                    onChanged: (v) => _replace(index, _with(line,name: v)),
                  ),
                ),
                IconButton(
                  tooltip: 'Hapus baris',
                  visualDensity: VisualDensity.compact,
                  onPressed: () => onUpdate(product.copyWith(
                        costLines: List<CostLine>.from(product.costLines)..removeAt(index),
                      )),
                  icon: const Icon(Icons.close, size: 18, color: ValuaTheme.danger),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  flex: 3,
                  child: QuantityStepper(
                    fieldKey: ValueKey('line-$index-qty'),
                    value: line.quantity,
                    step: line.unit == 'g' || line.unit == 'ml' || line.unit == 'cm' ? 50 : 1,
                    onChanged: (v) => _replace(index, _with(line,quantity: v)),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  flex: 2,
                  child: UnitDropdown(
                    value: line.unit,
                    items: supportedUnits,
                    onChanged: (v) => _replace(index, _with(line,unit: v)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  flex: 3,
                  child: TextFormField(
                    key: ValueKey('line-$index-price'),
                    initialValue: line.unitPrice == line.unitPrice.roundToDouble()
                        ? line.unitPrice.toStringAsFixed(0)
                        : line.unitPrice.toString(),
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(labelText: 'Harga satuan (Rp)', isDense: true),
                    onChanged: (v) =>
                        _replace(index, _with(line,unitPrice: double.tryParse(v.replaceAll(',', '.')) ?? 0)),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  flex: 2,
                  child: UnitDropdown(
                    value: line.priceUnit,
                    items: supportedUnits,
                    onChanged: (v) => _replace(index, _with(line,priceUnit: v)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Align(
              alignment: Alignment.centerRight,
              child: Text('± ${ValuaTheme.rupiah(line.quantity * line.unitPrice)}',
                  style: const TextStyle(color: ValuaTheme.muted, fontSize: 12)),
            ),
          ],
        ),
      );

  void _replace(int index, CostLine line) {
    final lines = List<CostLine>.from(product.costLines);
    lines[index] = line;
    onUpdate(product.copyWith(costLines: lines));
  }

  Widget _pasteCard() => AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SectionTitle('Tempel catatan belanja'),
            const SizedBox(height: 6),
            const Text(
              'Pemroses lokal (offline) membuat draf biaya. Baris yang tidak pasti ditandai perlu_cek.',
              style: TextStyle(color: ValuaTheme.muted, fontSize: 13, height: 1.45),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: onPaste,
              icon: const Icon(Icons.content_paste_go_outlined, size: 18),
              label: const Text('Tempel & buat draf'),
            ),
          ],
        ),
      );
}
