import 'dart:convert';
import 'dart:io';

import 'package:valua_hpp_core/hpp.dart';
import 'package:test/test.dart';

const double tolerance = 1e-6;

Map<String, dynamic> loadContract() {
  final file = File('../../contracts/hpp_cases.json');
  return jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
}

void main() {
  final contract = loadContract();
  final ppnRate = (contract['ppnRate'] as num).toDouble();
  final warningMarginRate = (contract['warningMarginRate'] as num).toDouble();
  final calculator = HppCalculator(
    ppnRate: ppnRate,
    warningMarginRate: warningMarginRate,
  );

  group('Kontrak bersama hpp_cases.json (Dart)', () {
    for (final raw in contract['cases'] as List<dynamic>) {
      final caseData = raw as Map<String, dynamic>;
      test(caseData['id'] as String, () {
        final input = HppInput.fromJson(caseData['input'] as Map<String, dynamic>);
        final expected = caseData['expected'] as Map<String, dynamic>;
        final expectedTotals = expected['totals'] as Map<String, dynamic>;
        final result = calculator.calculate(input);

        expect(result.totals.bahan, expectedTotals['bahan']);
        expect(result.totals.kemasan, expectedTotals['kemasan']);
        expect(result.totals.overhead, expectedTotals['overhead']);
        expect(result.totals.batch, expectedTotals['batch']);
        expect(result.hppPerUnit, closeTo((expected['hppPerUnit'] as num).toDouble(), tolerance));

        final expectedChannels = expected['channels'] as List<dynamic>;
        expect(result.channels.length, expectedChannels.length);
        for (var i = 0; i < expectedChannels.length; i++) {
          final got = result.channels[i];
          final want = expectedChannels[i] as Map<String, dynamic>;
          expect(got.id, want['id']);
          expect(got.rawPrice, closeTo((want['rawPrice'] as num).toDouble(), tolerance));
          expect(got.price, want['price']);
          expect(got.netReceived, closeTo((want['netReceived'] as num).toDouble(), tolerance));
          expect(got.warning, want['warning']);
        }
      });
    }

    for (final raw in contract['validationCases'] as List<dynamic>) {
      final caseData = raw as Map<String, dynamic>;
      test('validasi: ${caseData['id']}', () {
        final input = HppInput.fromJson(caseData['input'] as Map<String, dynamic>);
        expect(
          () => calculator.calculate(input),
          throwsA(isA<HppValidationError>()
              .having((e) => e.message, 'message', caseData['expectedError'])),
        );
      });
    }

    test('menolak NaN, Infinity, pembagian nol PPN+komisi, dan baris berlebih tanpa crash', () {
      final base = HppInput.fromJson(
        (contract['cases'] as List<dynamic>).first['input'] as Map<String, dynamic>,
      );

      expect(
        () => calculator.calculate(HppInput(
          costLines: base.costLines,
          outputQuantity: double.nan,
          roundingStep: 500,
          targetNet: 12000,
          ppnOnCommission: false,
          channels: base.channels,
        )),
        throwsA(isA<HppValidationError>()),
      );

      expect(
        () => calculator.calculate(HppInput(
          costLines: base.costLines,
          outputQuantity: 10,
          roundingStep: 500,
          targetNet: double.infinity,
          ppnOnCommission: false,
          channels: base.channels,
        )),
        throwsA(isA<HppValidationError>()
            .having((e) => e.message, 'message', 'Angka melebihi batas maksimum perhitungan.')),
      );

      expect(
        () => calculator.calculate(HppInput(
          costLines: base.costLines,
          outputQuantity: 10,
          roundingStep: 500,
          targetNet: 12000,
          ppnOnCommission: true,
          channels: const [ChannelInput(id: 'custom', commissionRate: 1 / 1.11, fixedFee: 0)],
        )),
        throwsA(isA<HppValidationError>()
            .having((e) => e.message, 'message', 'Total komisi dan PPN tidak boleh 100% atau lebih.')),
      );

      expect(
        () => calculator.calculate(HppInput(
          costLines: List<CostLine>.filled(501, base.costLines.first),
          outputQuantity: 10,
          roundingStep: 500,
          targetNet: 12000,
          ppnOnCommission: false,
          channels: base.channels,
        )),
        throwsA(isA<HppValidationError>()
            .having((e) => e.message, 'message', 'Jumlah baris biaya atau kanal melebihi batas maksimum.')),
      );
    });

    for (final raw in contract['marketPriceCases'] as List<dynamic>) {
      final caseData = raw as Map<String, dynamic>;
      test('cek harga pasar: ${caseData['id']}', () {
        final input = HppInput.fromJson(caseData['input'] as Map<String, dynamic>);
        final sellingPrice = (caseData['sellingPrice'] as num).toDouble();
        final expected = caseData['expected'] as Map<String, dynamic>;
        final result = calculator.evaluateMarketPrice(input, sellingPrice);

        expect(result.hppPerUnit, closeTo((expected['hppPerUnit'] as num).toDouble(), tolerance));
        final expectedChannels = expected['channels'] as List<dynamic>;
        expect(result.channels.length, expectedChannels.length);
        for (var i = 0; i < expectedChannels.length; i++) {
          final got = result.channels[i];
          final want = expectedChannels[i] as Map<String, dynamic>;
          expect(got.id, want['id']);
          expect(got.netReceived, closeTo((want['netReceived'] as num).toDouble(), tolerance));
          expect(got.profit, closeTo((want['profit'] as num).toDouble(), tolerance));
          expect(got.marginPercent, closeTo((want['marginPercent'] as num).toDouble(), tolerance));
          expect(got.warning, want['warning']);
        }
      });
    }

    test('cek harga pasar menolak harga <= 0 dan Infinity', () {
      final base = HppInput.fromJson(
        (contract['cases'] as List<dynamic>).first['input'] as Map<String, dynamic>,
      );
      expect(
        () => calculator.evaluateMarketPrice(base, 0),
        throwsA(isA<HppValidationError>()
            .having((e) => e.message, 'message', 'Harga jual pasar harus lebih dari 0.')),
      );
      expect(
        () => calculator.evaluateMarketPrice(base, double.infinity),
        throwsA(isA<HppValidationError>()
            .having((e) => e.message, 'message', 'Angka melebihi batas maksimum perhitungan.')),
      );
    });
  });
}
