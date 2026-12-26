import 'package:valua_hpp_core/hpp.dart';

const List<String> productCategories = [
  'Kuliner',
  'Fashion/Konveksi',
  'Toko Online',
  'Jasa',
  'Lainnya',
];

const List<String> supportedUnits = [
  'g', 'ons', 'kg',
  'ml', 'L',
  'cm', 'm',
  'pcs', 'unit', 'porsi', 'lembar', 'kaleng', 'batch',
  'lusin', 'kodi', 'gross',
];

class ChannelConfig {
  final String id;
  final String label;
  final double commissionRate;
  final double fixedFee;

  const ChannelConfig({
    required this.id,
    required this.label,
    required this.commissionRate,
    required this.fixedFee,
  });

  ChannelConfig copyWith({double? commissionRate, double? fixedFee}) => ChannelConfig(
        id: id,
        label: label,
        commissionRate: commissionRate ?? this.commissionRate,
        fixedFee: fixedFee ?? this.fixedFee,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'label': label,
        'commissionRate': commissionRate,
        'fixedFee': fixedFee,
      };

  factory ChannelConfig.fromJson(Map<String, dynamic> json) => ChannelConfig(
        id: json['id'] as String,
        label: json['label'] as String,
        commissionRate: (json['commissionRate'] as num).toDouble(),
        fixedFee: (json['fixedFee'] as num).toDouble(),
      );

  static List<ChannelConfig> defaults() => const [
        ChannelConfig(id: 'jual_langsung', label: 'Jual Langsung (Tunai/QRIS)', commissionRate: 0, fixedFee: 0),
        ChannelConfig(id: 'gofood', label: 'GoFood', commissionRate: 0.20, fixedFee: 1000),
        ChannelConfig(id: 'grabfood', label: 'GrabFood', commissionRate: 0.25, fixedFee: 0),
        ChannelConfig(id: 'shopeefood', label: 'ShopeeFood', commissionRate: 0.20, fixedFee: 0),
        ChannelConfig(id: 'shopee', label: 'Shopee', commissionRate: 0.08, fixedFee: 0),
        ChannelConfig(id: 'tokopedia', label: 'Tokopedia', commissionRate: 0.08, fixedFee: 0),
        ChannelConfig(id: 'tiktok_shop', label: 'TikTok Shop', commissionRate: 0.08, fixedFee: 0),
        ChannelConfig(id: 'custom', label: 'Custom', commissionRate: 0.08, fixedFee: 0),
      ];
}

class Product {
  final String id;
  final String name;
  final String category;
  final List<CostLine> costLines;
  final double outputQuantity;
  final String outputUnit;
  final int roundingStep;
  final double targetNet;
  final bool ppnOnCommission;
  final List<ChannelConfig> channels;
  final int updatedAt;

  const Product({
    required this.id,
    required this.name,
    required this.category,
    required this.costLines,
    required this.outputQuantity,
    required this.outputUnit,
    required this.roundingStep,
    required this.targetNet,
    required this.ppnOnCommission,
    required this.channels,
    required this.updatedAt,
  });

  Product copyWith({
    String? name,
    String? category,
    List<CostLine>? costLines,
    double? outputQuantity,
    String? outputUnit,
    int? roundingStep,
    double? targetNet,
    bool? ppnOnCommission,
    List<ChannelConfig>? channels,
  }) =>
      Product(
        id: id,
        name: name ?? this.name,
        category: category ?? this.category,
        costLines: costLines ?? this.costLines,
        outputQuantity: outputQuantity ?? this.outputQuantity,
        outputUnit: outputUnit ?? this.outputUnit,
        roundingStep: roundingStep ?? this.roundingStep,
        targetNet: targetNet ?? this.targetNet,
        ppnOnCommission: ppnOnCommission ?? this.ppnOnCommission,
        channels: channels ?? this.channels,
        updatedAt: DateTime.now().millisecondsSinceEpoch,
      );

  HppInput toHppInput() => HppInput(
        costLines: costLines,
        outputQuantity: outputQuantity,
        roundingStep: roundingStep,
        targetNet: targetNet,
        ppnOnCommission: ppnOnCommission,
        channels: channels
            .map((c) => ChannelInput(
                  id: c.id,
                  commissionRate: c.commissionRate,
                  fixedFee: c.fixedFee,
                ))
            .toList(growable: false),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'category': category,
        'costLines': costLines
            .map((c) => {
              'group': c.group.name,
              'name': c.name,
              'quantity': c.quantity,
              'unit': c.unit,
              'unitPrice': c.unitPrice,
              'priceUnit': c.priceUnit,
            })
            .toList(),
        'outputQuantity': outputQuantity,
        'outputUnit': outputUnit,
        'roundingStep': roundingStep,
        'targetNet': targetNet,
        'ppnOnCommission': ppnOnCommission,
        'channels': channels.map((c) => c.toJson()).toList(),
        'updatedAt': updatedAt,
      };

  factory Product.fromJson(Map<String, dynamic> json) => Product(
        id: json['id'] as String,
        name: json['name'] as String,
        category: json['category'] as String,
        costLines: (json['costLines'] as List<dynamic>)
            .map((e) => CostLine.fromJson(e as Map<String, dynamic>))
            .toList(),
        outputQuantity: (json['outputQuantity'] as num).toDouble(),
        outputUnit: json['outputUnit'] as String,
        roundingStep: (json['roundingStep'] as num).toInt(),
        targetNet: (json['targetNet'] as num).toDouble(),
        ppnOnCommission: json['ppnOnCommission'] as bool,
        channels: (json['channels'] as List<dynamic>)
            .map((e) => ChannelConfig.fromJson(e as Map<String, dynamic>))
            .toList(),
        updatedAt: (json['updatedAt'] as num?)?.toInt() ?? DateTime.now().millisecondsSinceEpoch,
      );

  static Product empty({String? id}) => Product(
        id: id ?? DateTime.now().microsecondsSinceEpoch.toString(),
        name: 'Produk Baru',
        category: 'Kuliner',
        costLines: const [
          CostLine(group: CostGroup.bahan, name: 'Bahan utama', quantity: 1, unit: 'kg', unitPrice: 0, priceUnit: 'kg'),
          CostLine(group: CostGroup.kemasan, name: 'Kemasan', quantity: 1, unit: 'pcs', unitPrice: 0, priceUnit: 'pcs'),
          CostLine(group: CostGroup.overhead, name: 'Gas & listrik', quantity: 1, unit: 'batch', unitPrice: 0, priceUnit: 'batch'),
        ],
        outputQuantity: 1,
        outputUnit: 'porsi',
        roundingStep: 500,
        targetNet: 0,
        ppnOnCommission: false,
        channels: ChannelConfig.defaults(),
        updatedAt: DateTime.now().millisecondsSinceEpoch,
      );

  static Product sampleKopiSusu() => Product(
        id: 'contoh-kopi-susu',
        name: 'Kopi Susu 1 Liter',
        category: 'Kuliner',
        costLines: const [
          CostLine(group: CostGroup.bahan, name: 'Kopi bubuk', quantity: 250, unit: 'g', unitPrice: 96000, priceUnit: 'kg'),
          CostLine(group: CostGroup.bahan, name: 'Gula pasir', quantity: 500, unit: 'g', unitPrice: 14000, priceUnit: 'kg'),
          CostLine(group: CostGroup.bahan, name: 'Susu kental manis', quantity: 1, unit: 'kaleng', unitPrice: 18000, priceUnit: 'kaleng'),
          CostLine(group: CostGroup.bahan, name: 'Air & es', quantity: 5, unit: 'L', unitPrice: 2000, priceUnit: 'L'),
          CostLine(group: CostGroup.kemasan, name: 'Cup 250 ml', quantity: 10, unit: 'pcs', unitPrice: 1200, priceUnit: 'pcs'),
          CostLine(group: CostGroup.kemasan, name: 'Sedotan', quantity: 10, unit: 'pcs', unitPrice: 300, priceUnit: 'pcs'),
          CostLine(group: CostGroup.kemasan, name: 'Kantong packing', quantity: 5, unit: 'pcs', unitPrice: 500, priceUnit: 'pcs'),
          CostLine(group: CostGroup.overhead, name: 'Gas & listrik', quantity: 1, unit: 'batch', unitPrice: 8500, priceUnit: 'batch'),
        ],
        outputQuantity: 10,
        outputUnit: 'porsi',
        roundingStep: 500,
        targetNet: 12000,
        ppnOnCommission: false,
        channels: ChannelConfig.defaults(),
        updatedAt: DateTime.now().millisecondsSinceEpoch,
      );

  static Product sampleTotebag() => Product(
        id: 'contoh-totebag',
        name: 'Totebag Kanvas Custom',
        category: 'Fashion/Konveksi',
        costLines: const [
          CostLine(group: CostGroup.bahan, name: 'Kain kanvas', quantity: 6, unit: 'm', unitPrice: 45000, priceUnit: 'm'),
          CostLine(group: CostGroup.bahan, name: 'Tali', quantity: 2, unit: 'lusin', unitPrice: 18000, priceUnit: 'lusin'),
          CostLine(group: CostGroup.bahan, name: 'Label & kancing', quantity: 1, unit: 'gross', unitPrice: 60000, priceUnit: 'gross'),
          CostLine(group: CostGroup.kemasan, name: 'Plastik OPP', quantity: 20, unit: 'pcs', unitPrice: 500, priceUnit: 'pcs'),
          CostLine(group: CostGroup.kemasan, name: 'Kartu label', quantity: 20, unit: 'lembar', unitPrice: 750, priceUnit: 'lembar'),
          CostLine(group: CostGroup.overhead, name: 'Listrik & jahit', quantity: 1, unit: 'batch', unitPrice: 25000, priceUnit: 'batch'),
        ],
        outputQuantity: 20,
        outputUnit: 'pcs',
        roundingStep: 1000,
        targetNet: 25000,
        ppnOnCommission: false,
        channels: ChannelConfig.defaults(),
        updatedAt: DateTime.now().millisecondsSinceEpoch,
      );
}

class ValuaBackup {
  final String schemaVersion;
  final int exportedAt;
  final List<Product> products;

  const ValuaBackup({
    required this.schemaVersion,
    required this.exportedAt,
    required this.products,
  });

  Map<String, dynamic> toJson() => {
        'schemaVersion': schemaVersion,
        'exportedAt': exportedAt,
        'products': products.map((p) => p.toJson()).toList(),
      };

  factory ValuaBackup.fromJson(Map<String, dynamic> json) => ValuaBackup(
        schemaVersion: json['schemaVersion'] as String,
        exportedAt: (json['exportedAt'] as num?)?.toInt() ?? DateTime.now().millisecondsSinceEpoch,
        products: (json['products'] as List<dynamic>)
            .map((e) => Product.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}
