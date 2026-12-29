import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:valua_hpp_core/hpp.dart';

import '../models/product.dart';
import '../services/storage.dart';
import '../theme.dart';
import '../widgets/app_ui.dart';

class CalcTab extends StatelessWidget {
  final Product product;
  final HppResult? result;
  final String? error;
  final List<MaterialItem> materials;
  final ValueChanged<Product> onUpdate;
  final ValueChanged<int> onSaveLineToMaster;
  final ValueChanged<int> onPickLineFromMaster;
  final ValueChanged<int> onUnlinkLine;
  final VoidCallback onPaste;
  final VoidCallback onCalculate;

  const CalcTab({
    super.key,
    required this.product,
    required this.result,
    required this.error,
    required this.materials,
    required this.onUpdate,
    required this.onSaveLineToMaster,
    required this.onPickLineFromMaster,
    required this.onUnlinkLine,
    required this.onPaste,
    required this.onCalculate,
  });

  @override
  Widget build(BuildContext context) {
    final c = ValuaColors.of(context);
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      children: [
        const BrandHeading('Hitung HPP'),
        const SizedBox(height: ValuaTheme.spaceMd),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: ValuaTheme.spaceXs),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Container(
                  margin: const EdgeInsets.only(right: ValuaTheme.spaceMd),
                  child: TextFormField(
                    key: const Key('product-name'),
                    initialValue: product.name,
                    inputFormatters: [LengthLimitingTextInputFormatter(ProductStorage.maxTextLength)],
                    style: TextStyle(color: c.ink, fontSize: 18, fontWeight: FontWeight.w700),
                    decoration: InputDecoration(
                      labelText: 'Nama produk',
                      fillColor: c.card,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    ),
                    onChanged: (v) => onUpdate(product.copyWith(name: v)),
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: c.greenSoft,
                  borderRadius: BorderRadius.circular(ValuaTheme.radiusControl),
                  border: Border.all(color: c.insetBorder),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    key: const Key('product-category'),
                    value: productCategories.contains(product.category) ? product.category : 'Lainnya',
                    isDense: true,
                    iconSize: 18,
                    dropdownColor: c.cardSolid,
                    style: TextStyle(fontFamily: 'Manrope', color: c.greenDeep, fontSize: 13, fontWeight: FontWeight.w700),
                    items: productCategories
                        .map((cat) => DropdownMenuItem(value: cat, child: Text(cat)))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) onUpdate(product.copyWith(category: v));
                    },
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: ValuaTheme.gap),
        _resultCard(c),
        const SizedBox(height: ValuaTheme.gap),
        _costCard(c),
        const SizedBox(height: ValuaTheme.gap),
        _outputCard(c),
        const SizedBox(height: ValuaTheme.gap),
        _targetCard(c),
        const SizedBox(height: ValuaTheme.sectionGap),
        GreenPillButton('Hitung & lihat kanal', key: const Key('calculate-button'), onPressed: onCalculate),
      ],
    );
  }

  Widget _resultCard(ValuaColors c) {
    final warnings = result?.channels.where((ch) => ch.warning).length ?? 0;
    final danger = error != null || warnings > 0;
    return AppCard(
      highlight: true,
      borderColor: danger ? c.danger.withValues(alpha: 0.55) : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FieldLabel('HPP per ${product.outputUnit}'),
          Text(
            result == null ? '—' : ValuaTheme.rupiahDesimal(result!.hppPerUnit),
            style: TextStyle(
              color: c.ink,
              fontSize: 38,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.04,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: ValuaTheme.spaceXs),
          Text(
            result == null
                ? 'Total batch —'
                : 'Total batch ${ValuaTheme.rupiah(result!.totals.batch)} · Bahan ${ValuaTheme.rupiah(result!.totals.bahan)} · Kemasan ${ValuaTheme.rupiah(result!.totals.kemasan)}',
            style: TextStyle(color: c.muted, fontSize: 12),
          ),
          const SizedBox(height: ValuaTheme.spaceMd),
          if (error != null)
            Text(error!, style: TextStyle(color: c.danger, fontSize: 13, height: 1.4, fontWeight: FontWeight.w600))
          else if (warnings > 0)
            Text(
              '$warnings kanal punya uang bersih di bawah HPP + 15%. Naikkan target atau cek komisi.',
              style: TextStyle(color: c.danger, fontSize: 13, height: 1.4, fontWeight: FontWeight.w600),
            )
          else
            Text('Margin aman di semua kanal ✓',
                style: TextStyle(color: c.greenDeep, fontSize: 13, fontWeight: FontWeight.w800)),
        ],
      ),
    );
  }

  Widget _outputCard(ValuaColors c) => AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const StepHeader(step: 2, title: 'Hasil produksi (output)'),
            const SizedBox(height: ValuaTheme.spaceSm),
            Text(
              'Dari total biaya di atas, berapa porsi, pcs, atau paket yang dihasilkan?',
              style: TextStyle(color: c.muted, fontSize: 13, height: 1.45),
            ),
            const SizedBox(height: ValuaTheme.spaceLg),
            const FieldLabel('Jumlah hasil per batch'),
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
                const SizedBox(width: ValuaTheme.spaceMd),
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
          ],
        ),
      );

  Widget _targetCard(ValuaColors c) => AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const StepHeader(step: 3, title: 'Target untung & aturan harga'),
            const SizedBox(height: ValuaTheme.spaceLg),
            NumberField(
              fieldKey: const Key('target-net'),
              label: 'Target uang bersih per unit (Rp)',
              value: product.targetNet,
              onChanged: (v) => onUpdate(product.copyWith(targetNet: v)),
            ),
            const SizedBox(height: ValuaTheme.spaceLg),
            const FieldLabel('Pembulatan harga ke atas'),
            Row(
              children: [500, 1000]
                  .map((step) => Expanded(
                        child: Padding(
                          padding: EdgeInsets.only(right: step == 500 ? ValuaTheme.spaceSm : 0),
                          child: ChoiceChip(
                            label: Text('Rp $step'),
                            selected: product.roundingStep == step,
                            onSelected: (_) => onUpdate(product.copyWith(roundingStep: step)),
                            selectedColor: c.greenSoft,
                            side: BorderSide(color: product.roundingStep == step ? c.green : c.insetBorder),
                            backgroundColor: c.inset,
                            labelStyle: TextStyle(
                              fontFamily: 'Manrope',
                              color: product.roundingStep == step ? c.greenDeep : c.muted,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ))
                  .toList(),
            ),
            const SizedBox(height: ValuaTheme.spaceSm),
            Material(
              color: Colors.transparent,
              child: SwitchListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                title: Text('PPN 11% atas komisi',
                    style: TextStyle(color: c.ink, fontSize: 14, fontWeight: FontWeight.w700)),
                subtitle: Text('Aktifkan bila ojol/marketplace memungut PPN atas potongan.',
                    style: TextStyle(color: c.muted, fontSize: 12)),
                value: product.ppnOnCommission,
                onChanged: (v) => onUpdate(product.copyWith(ppnOnCommission: v)),
              ),
            ),
          ],
        ),
      );

  Widget _costCard(ValuaColors c) {
    const groups = [
      (CostGroup.bahan, 'Bahan baku', '+ Bahan'),
      (CostGroup.kemasan, 'Kemasan & packing', '+ Kemasan'),
      (CostGroup.overhead, 'Overhead batch', '+ Overhead'),
    ];
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          StepHeader(
            step: 1,
            title: 'Catat biaya (${product.costLines.length})',
            trailing: TextButton.icon(
              onPressed: onPaste,
              icon: const Icon(Icons.content_paste_go_outlined, size: 16),
              label: const Text('Tempel'),
              style: TextButton.styleFrom(visualDensity: VisualDensity.compact),
            ),
          ),
          const SizedBox(height: ValuaTheme.spaceXs),
          Text(
            'Masukkan semua biaya dalam 1 kali produksi: bahan baku, kemasan, dan overhead.',
            style: TextStyle(color: c.muted, fontSize: 13, height: 1.45),
          ),
          const SizedBox(height: ValuaTheme.spaceLg),
          for (final entry in groups) ...[
            Row(
              children: [
                Expanded(
                  child: Text(entry.$2, style: TextStyle(color: c.greenDeep, fontSize: 13, fontWeight: FontWeight.w800)),
                ),
                TextButton(
                  onPressed: () => _addLine(entry.$1),
                  style: TextButton.styleFrom(visualDensity: VisualDensity.compact),
                  child: Text(entry.$3, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                ),
              ],
            ),
            const SizedBox(height: ValuaTheme.spaceSm),
            for (var i = 0; i < product.costLines.length; i++) ...[
              if (product.costLines[i].group == entry.$1) ...[
                _costRow(c, i, product.costLines[i]),
                const SizedBox(height: ValuaTheme.spaceMd),
              ],
            ],
            const SizedBox(height: ValuaTheme.spaceSm),
          ],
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
        materialId: line.materialId,
      );

  void _addLine(CostGroup group) {
    if (product.costLines.length >= ProductStorage.maxCostLines) return;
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

  Widget _costRow(ValuaColors c, int index, CostLine line) => Container(
        padding: const EdgeInsets.all(ValuaTheme.spaceLg),
        decoration: BoxDecoration(
          color: c.inset,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: c.insetBorder),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    key: ValueKey('line-$index-name'),
                    initialValue: line.name,
                    inputFormatters: [LengthLimitingTextInputFormatter(ProductStorage.maxTextLength)],
                    style: TextStyle(color: c.ink, fontSize: 15, fontWeight: FontWeight.w600),
                    decoration: const InputDecoration(labelText: 'Nama item', isDense: true),
                    onChanged: (v) => _replace(index, _with(line, name: v)),
                  ),
                ),
                IconButton(
                  tooltip: 'Hapus baris',
                  visualDensity: VisualDensity.compact,
                  onPressed: () => onUpdate(product.copyWith(
                        costLines: List<CostLine>.from(product.costLines)..removeAt(index),
                      )),
                  icon: Icon(Icons.close, size: 18, color: c.danger),
                ),
              ],
            ),
            const SizedBox(height: ValuaTheme.spaceMd),
            Row(
              children: [
                Expanded(
                  flex: 3,
                  child: QuantityStepper(
                    fieldKey: ValueKey('line-$index-qty'),
                    value: line.quantity,
                    step: line.unit == 'g' || line.unit == 'ml' || line.unit == 'cm' ? 50 : 1,
                    onChanged: (v) => _replace(index, _with(line, quantity: v)),
                  ),
                ),
                const SizedBox(width: ValuaTheme.spaceSm),
                Expanded(
                  flex: 2,
                  child: UnitDropdown(
                    value: line.unit,
                    items: supportedUnits,
                    onChanged: (v) => _replace(index, _with(line, unit: v)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: ValuaTheme.spaceMd),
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
                    style: TextStyle(
                      color: c.ink,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                    decoration: const InputDecoration(labelText: 'Harga satuan (Rp)', isDense: true),
                    onChanged: (v) =>
                        _replace(index, _with(line, unitPrice: double.tryParse(v.replaceAll(',', '.')) ?? 0)),
                  ),
                ),
                const SizedBox(width: ValuaTheme.spaceSm),
                Expanded(
                  flex: 2,
                  child: UnitDropdown(
                    value: line.priceUnit,
                    items: supportedUnits,
                    onChanged: (v) => _replace(index, _with(line, priceUnit: v)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: ValuaTheme.spaceSm),
            Align(
              alignment: Alignment.centerRight,
              child: Text(
                '± ${ValuaTheme.rupiah(line.quantity * line.unitPrice)}',
                style: TextStyle(color: c.muted, fontSize: 12),
              ),
            ),
            const SizedBox(height: ValuaTheme.spaceSm),
            Wrap(
              spacing: ValuaTheme.spaceSm,
              runSpacing: ValuaTheme.spaceXs,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: line.materialId != null
                  ? [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: c.greenSoft,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text('Tertaut Master',
                            style: TextStyle(color: c.greenDeep, fontSize: 11, fontWeight: FontWeight.w800)),
                      ),
                      TextButton(
                        key: ValueKey('line-$index-unlink'),
                        onPressed: () => onUnlinkLine(index),
                        style: TextButton.styleFrom(visualDensity: VisualDensity.compact),
                        child: const Text('Lepas tautan'),
                      ),
                    ]
                  : [
                      FilledButton(
                        key: ValueKey('line-$index-save-master'),
                        onPressed: () => onSaveLineToMaster(index),
                        style: FilledButton.styleFrom(
                          backgroundColor: c.green,
                          foregroundColor: c.onGreen,
                          minimumSize: const Size(0, 34),
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          textStyle: const TextStyle(fontFamily: 'Manrope', fontSize: 12, fontWeight: FontWeight.w700),
                        ),
                        child: const Text('Simpan ke Master'),
                      ),
                      if (materials.isNotEmpty)
                        OutlinedButton(
                          key: ValueKey('line-$index-pick-master'),
                          onPressed: () => onPickLineFromMaster(index),
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(0, 34),
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            textStyle: const TextStyle(fontFamily: 'Manrope', fontSize: 12, fontWeight: FontWeight.w700),
                          ),
                          child: const Text('Ambil dari Master'),
                        ),
                    ],
            ),
          ],
        ),
      );

  void _replace(int index, CostLine line) {
    final lines = List<CostLine>.from(product.costLines);
    lines[index] = line;
    onUpdate(product.copyWith(costLines: lines));
  }
}
