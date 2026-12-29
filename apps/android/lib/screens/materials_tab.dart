import 'package:flutter/material.dart';

import '../models/product.dart';
import '../theme.dart';
import '../widgets/app_ui.dart';

class MaterialsTab extends StatelessWidget {
  final List<MaterialItem> materials;
  final List<Product> products;
  final VoidCallback onAdd;
  final ValueChanged<MaterialItem> onEdit;
  final ValueChanged<MaterialItem> onDelete;

  const MaterialsTab({
    super.key,
    required this.materials,
    required this.products,
    required this.onAdd,
    required this.onEdit,
    required this.onDelete,
  });

  int _usageCount(String materialId) =>
      products.where((p) => p.costLines.any((l) => l.materialId == materialId)).length;

  @override
  Widget build(BuildContext context) => ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: [
          const BrandHeading('Master Bahan'),
          const SizedBox(height: ValuaTheme.spaceSm),
          Text(
            '${materials.length} bahan tersimpan. Ubah harga sekali, semua produk tertaut otomatis terhitung ulang.',
            style: const TextStyle(color: ValuaTheme.muted, fontSize: 14),
          ),
          const SizedBox(height: ValuaTheme.sectionGap),
          GreenPillButton('Tambah bahan', key: const Key('add-material-button'), icon: Icons.add, onPressed: onAdd),
          const SizedBox(height: ValuaTheme.gap),
          if (materials.isEmpty)
            const AppCard(
              child: Text(
                'Belum ada bahan di Master. Tambahkan bahan di sini atau tekan "Simpan ke Master" pada baris biaya produk.',
                style: TextStyle(color: ValuaTheme.muted, fontSize: 13, height: 1.45),
              ),
            )
          else
            for (final item in materials) ...[
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            item.name,
                            style: const TextStyle(color: ValuaTheme.ink, fontSize: 16, fontWeight: FontWeight.w800),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                          decoration: BoxDecoration(
                            color: ValuaTheme.greenSoft,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            item.group.name,
                            style: const TextStyle(color: ValuaTheme.greenDeep, fontSize: 11, fontWeight: FontWeight.w700),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${ValuaTheme.rupiah(item.unitPrice)} / ${item.priceUnit}',
                      style: const TextStyle(color: ValuaTheme.green, fontSize: 20, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Dipakai ${_usageCount(item.id)} produk',
                      style: const TextStyle(color: ValuaTheme.muted, fontSize: 12),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => onEdit(item),
                            child: const Text('Ubah harga'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        IconButton(
                          tooltip: 'Hapus bahan',
                          onPressed: () => onDelete(item),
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
}
