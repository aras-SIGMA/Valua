import 'package:valua_hpp_core/hpp.dart';

import '../models/product.dart';

class PasteDraftLine {
  final String name;
  final double quantity;
  final String unit;
  final double unitPrice;
  final String priceUnit;
  final CostGroup group;
  final bool needsCheck;
  final String? reason;

  const PasteDraftLine({
    required this.name,
    required this.quantity,
    required this.unit,
    required this.unitPrice,
    required this.priceUnit,
    required this.group,
    required this.needsCheck,
    this.reason,
  });

  CostLine toCostLine() => CostLine(
        group: group,
        name: name,
        quantity: quantity,
        unit: unit,
        unitPrice: unitPrice,
        priceUnit: priceUnit,
      );
}

class PasteParseResult {
  final List<PasteDraftLine> lines;
  final String? error;

  const PasteParseResult({required this.lines, this.error});

  bool get hasError => error != null;
}

/// Pemroses cadangan lokal untuk AI Smart Paste.
/// Menghasilkan draf yang wajib dikonfirmasi pengguna; baris ambigu ditandai `perlu_cek`.
class PasteParser {
  static const Set<String> knownUnits = <String>{...supportedUnits};
  static const Set<String> ambiguousWords = {'ikat', 'pak', 'secukupnya', 'sejumput', 'sedikit', '?'};
  static const Set<String> packagingWords = {
    'cup', 'gelas', 'plastik', 'kantong', 'sedotan', 'box', 'karton', 'bubble', 'label', 'kertas', 'kemasan',
  };
  static const Set<String> overheadWords = {
    'gas', 'listrik', 'sewa', 'ongkir', 'bensin', 'air', 'es', 'transport', 'overhead',
  };

  static const int maxLines = 100;
  static const int maxLineLength = 300;

  static PasteParseResult parse(String raw) {
    final text = raw.trim();
    if (text.length < 10 || text.length > 2000) {
      return const PasteParseResult(lines: [], error: 'Tempel 10–2.000 karakter catatan belanja.');
    }

    final splitLines = text.split(RegExp(r'[\r\n]+'));
    if (splitLines.length > maxLines) {
      return const PasteParseResult(lines: [], error: 'Catatan terlalu panjang (maksimal 100 baris).');
    }

    final lines = <PasteDraftLine>[];
    for (final rawLine in splitLines) {
      final line = rawLine.trim();
      if (line.isEmpty || line.length > maxLineLength || _isHeader(line)) continue;
      final parsed = _parseLine(line);
      if (parsed != null) lines.add(parsed);
    }

    if (lines.isEmpty) {
      return const PasteParseResult(
        lines: [],
        error: 'Tidak ada baris biaya yang terbaca. Contoh: "Kopi bubuk 250 g @96000/kg"',
      );
    }
    return PasteParseResult(lines: lines);
  }

  static bool _isHeader(String line) {
    final lower = line.toLowerCase();
    return lower == 'belanja' ||
        lower == 'catatan belanja' ||
        lower.startsWith('total ') ||
        lower.startsWith('struk') ||
        lower.startsWith('tanggal');
  }

  static PasteDraftLine? _parseLine(String line) {
    // Contoh: "Kopi bubuk 250 g @96000/kg" atau "Cup 10 pcs 1200"
    final priceMatch = RegExp(
      r'(?:@|rp\s*)?([\d.]+)(?:\s*/\s*([a-zA-Z]+))?\s*$',
      caseSensitive: false,
    ).firstMatch(line);
    if (priceMatch == null) return null;

    var prefix = line.substring(0, priceMatch.start).trim();
    final unitPrice = _parsePrice(priceMatch.group(1)!);
    var priceUnit = priceMatch.group(2);
    final reasons = <String>[];

    final qtyMatch = RegExp(r'(\d+(?:[.,]\d+)?)\s*([a-zA-Z]+)?\s*$').firstMatch(prefix);
    double quantity = 1;
    String? unit;
    if (qtyMatch != null) {
      quantity = double.tryParse(qtyMatch.group(1)!.replaceAll(',', '.')) ?? 1;
      unit = qtyMatch.group(2);
      prefix = prefix.substring(0, qtyMatch.start).trim();
    } else {
      reasons.add('jumlah tidak tertulis');
    }

    if (unit == null || !knownUnits.contains(unit)) {
      reasons.add('satuan "${unit ?? '-'}" perlu diperiksa');
      unit = unit ?? 'pcs';
    }
    if (priceUnit == null || !knownUnits.contains(priceUnit)) {
      if (priceUnit != null) reasons.add('satuan harga "$priceUnit" perlu diperiksa');
      priceUnit = knownUnits.contains(unit) ? unit : 'pcs';
    }

    final lower = line.toLowerCase();
    if (ambiguousWords.any((w) => lower.contains(w))) {
      reasons.add('kata tidak pasti (ikat/pak/secukupnya)');
    }
    if (unitPrice <= 0) reasons.add('harga belum tertulis');

    final name = prefix.isEmpty ? 'Item belum bernama' : prefix;
    return PasteDraftLine(
      name: name,
      quantity: quantity,
      unit: unit,
      unitPrice: unitPrice,
      priceUnit: priceUnit,
      group: _guessGroup(lower),
      needsCheck: reasons.isNotEmpty,
      reason: reasons.isEmpty ? null : reasons.join('; '),
    );
  }

  static CostGroup _guessGroup(String lowerLine) {
    if (packagingWords.any((w) => lowerLine.contains(w))) return CostGroup.kemasan;
    if (overheadWords.any((w) => lowerLine.contains(w))) return CostGroup.overhead;
    return CostGroup.bahan;
  }

  static double _parsePrice(String raw) {
    final digits = raw.replaceAll(RegExp(r'[.,]'), '');
    return double.tryParse(digits) ?? 0;
  }
}
