class HppValidationError implements Exception {
  final String message;
  const HppValidationError(this.message);

  @override
  String toString() => message;
}

enum CostGroup { bahan, kemasan, overhead }

CostGroup costGroupFrom(String value) {
  switch (value) {
    case 'bahan':
      return CostGroup.bahan;
    case 'kemasan':
      return CostGroup.kemasan;
    case 'overhead':
      return CostGroup.overhead;
    default:
      throw HppValidationError('Grup biaya tidak dikenal: $value');
  }
}

class CostLine {
  final CostGroup group;
  final String name;
  final double quantity;
  final String unit;
  final double unitPrice;
  final String priceUnit;

  const CostLine({
    required this.group,
    required this.name,
    required this.quantity,
    required this.unit,
    required this.unitPrice,
    required this.priceUnit,
  });

  factory CostLine.fromJson(Map<String, dynamic> json) => CostLine(
        group: costGroupFrom(json['group'] as String),
        name: json['name'] as String,
        quantity: (json['quantity'] as num).toDouble(),
        unit: json['unit'] as String,
        unitPrice: (json['unitPrice'] as num).toDouble(),
        priceUnit: json['priceUnit'] as String,
      );
}

class ChannelInput {
  final String id;
  final double commissionRate;
  final double fixedFee;

  const ChannelInput({
    required this.id,
    required this.commissionRate,
    required this.fixedFee,
  });

  factory ChannelInput.fromJson(Map<String, dynamic> json) => ChannelInput(
        id: json['id'] as String,
        commissionRate: (json['commissionRate'] as num).toDouble(),
        fixedFee: (json['fixedFee'] as num).toDouble(),
      );
}

class HppInput {
  final List<CostLine> costLines;
  final double outputQuantity;
  final int roundingStep;
  final double targetNet;
  final bool ppnOnCommission;
  final List<ChannelInput> channels;

  const HppInput({
    required this.costLines,
    required this.outputQuantity,
    required this.roundingStep,
    required this.targetNet,
    required this.ppnOnCommission,
    required this.channels,
  });

  factory HppInput.fromJson(Map<String, dynamic> json) => HppInput(
        costLines: (json['costLines'] as List<dynamic>)
            .map((e) => CostLine.fromJson(e as Map<String, dynamic>))
            .toList(growable: false),
        outputQuantity: (json['outputQuantity'] as num).toDouble(),
        roundingStep: (json['roundingStep'] as num).toInt(),
        targetNet: (json['targetNet'] as num).toDouble(),
        ppnOnCommission: json['ppnOnCommission'] as bool,
        channels: (json['channels'] as List<dynamic>)
            .map((e) => ChannelInput.fromJson(e as Map<String, dynamic>))
            .toList(growable: false),
      );
}

class HppTotals {
  final int bahan;
  final int kemasan;
  final int overhead;
  final int batch;

  const HppTotals({
    required this.bahan,
    required this.kemasan,
    required this.overhead,
    required this.batch,
  });
}

class ChannelResult {
  final String id;
  final double rawPrice;
  final int price;
  final double netReceived;
  final bool warning;

  const ChannelResult({
    required this.id,
    required this.rawPrice,
    required this.price,
    required this.netReceived,
    required this.warning,
  });
}

class HppResult {
  final HppTotals totals;
  final double hppPerUnit;
  final List<ChannelResult> channels;

  const HppResult({
    required this.totals,
    required this.hppPerUnit,
    required this.channels,
  });
}

class HppCalculator {
  final double ppnRate;
  final double warningMarginRate;

  const HppCalculator({
    this.ppnRate = 0.11,
    this.warningMarginRate = 0.15,
  });

  static const Map<String, double> _factors = {
    'g': 1, 'ons': 100, 'kg': 1000,
    'ml': 1, 'L': 1000,
    'cm': 1, 'm': 100,
    'pcs': 1, 'unit': 1, 'porsi': 1, 'lembar': 1, 'kaleng': 1, 'batch': 1,
    'lusin': 12, 'kodi': 20, 'gross': 144,
  };

  static const Map<String, String> _dimensions = {
    'g': 'mass', 'ons': 'mass', 'kg': 'mass',
    'ml': 'volume', 'L': 'volume',
    'cm': 'length', 'm': 'length',
    'pcs': 'count', 'unit': 'count', 'porsi': 'count', 'lembar': 'count',
    'kaleng': 'count', 'batch': 'count', 'lusin': 'count', 'kodi': 'count', 'gross': 'count',
  };

  double convert(double quantity, String from, String to) {
    final fromDim = _dimensions[from];
    final toDim = _dimensions[to];
    if (fromDim == null || toDim == null || fromDim != toDim) {
      throw const HppValidationError('Satuan tidak sejenis atau tidak dikenal.');
    }
    return quantity * _factors[from]! / _factors[to]!;
  }

  HppResult calculate(HppInput input) {
    if (input.outputQuantity <= 0) {
      throw const HppValidationError('Jumlah output per batch harus lebih dari 0.');
    }
    if (input.roundingStep <= 0 || input.roundingStep % 500 != 0) {
      throw const HppValidationError('Pembulatan harus kelipatan Rp500.');
    }
    if (input.targetNet < 0 ||
        input.costLines.any((c) => c.quantity < 0 || c.unitPrice < 0) ||
        input.channels.any((c) => c.fixedFee < 0)) {
      throw const HppValidationError(
          'Kuantitas, harga satuan, target, dan biaya tetap tidak boleh negatif.');
    }
    for (final channel in input.channels) {
      if (channel.commissionRate < 0 || channel.commissionRate >= 1) {
        throw const HppValidationError('Komisi harus antara 0 dan kurang dari 100%.');
      }
    }

    int bahan = 0;
    int kemasan = 0;
    int overhead = 0;
    for (final line in input.costLines) {
      final converted = convert(line.quantity, line.unit, line.priceUnit);
      final cost = (converted * line.unitPrice).round();
      switch (line.group) {
        case CostGroup.bahan:
          bahan += cost;
        case CostGroup.kemasan:
          kemasan += cost;
        case CostGroup.overhead:
          overhead += cost;
      }
    }

    final batch = bahan + kemasan + overhead;
    final hppPerUnit = batch / input.outputQuantity;
    final warningFloor = hppPerUnit * (1 + warningMarginRate);
    final ppnMultiplier = input.ppnOnCommission ? (1 + ppnRate) : 1.0;

    final results = input.channels.map((channel) {
      final rawPrice = (input.targetNet + channel.fixedFee * ppnMultiplier) /
          (1 - channel.commissionRate * ppnMultiplier);
      final price = (rawPrice / input.roundingStep).ceil() * input.roundingStep;
      final commission = price * channel.commissionRate;
      final ppn = input.ppnOnCommission
          ? (commission + channel.fixedFee) * ppnRate
          : 0.0;
      final netReceived = price - commission - channel.fixedFee - ppn;
      return ChannelResult(
        id: channel.id,
        rawPrice: rawPrice,
        price: price,
        netReceived: netReceived,
        warning: netReceived < warningFloor,
      );
    }).toList(growable: false);

    return HppResult(
      totals: HppTotals(bahan: bahan, kemasan: kemasan, overhead: overhead, batch: batch),
      hppPerUnit: hppPerUnit,
      channels: results,
    );
  }
}
