import 'dart:convert';
import 'dart:ui' show Size;

import 'package:flutter/widgets.dart' show Key, Scrollable, ScrollableState;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:valua/main.dart';
import 'package:valua/models/product.dart';
import 'package:valua/services/paste_parser.dart';
import 'package:valua/services/storage.dart';
import 'package:valua_hpp_core/hpp.dart';

void main() {
  group('PasteParser (pemroses lokal)', () {
    test('membaca baris jelas dan menandai baris ambigu perlu_cek', () {
      final result = PasteParser.parse(
        'Kopi bubuk 250 g @96000/kg\n1 ikat bayam 15000\nCup 10 pcs @1200/pcs',
      );
      expect(result.hasError, isFalse);
      expect(result.lines.length, 3);
      expect(result.lines[0].needsCheck, isFalse);
      expect(result.lines[0].unitPrice, 96000);
      expect(result.lines[1].needsCheck, isTrue);
      expect(result.lines[1].reason, contains('perlu diperiksa'));
      expect(result.lines[2].group, CostGroup.kemasan);
    });

    test('menolak catatan terlalu pendek', () {
      expect(PasteParser.parse('kopi').hasError, isTrue);
    });
  });

  group('Backup JSON', () {
    test('ekspor dan impor mengembalikan produk identik', () {
      final product = Product.sampleKopiSusu();
      final backup = ValuaBackup(
        schemaVersion: '1.0.0',
        exportedAt: 123456,
        products: [product],
      );
      final raw = jsonEncode({
        'schemaVersion': '1.0.0',
        'exportedAt': 123456,
        'products': [product.toJson()],
      });
      final restored = ProductStorage.parseBackup(raw);
      expect(restored.length, 1);
      expect(restored.first.name, backup.products.first.name);
      expect(restored.first.costLines.length, product.costLines.length);
    });
  });

  group('UI Valua (layar 360x800)', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    void setMobileViewport(WidgetTester tester) {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
    }

    Future<void> scrollToEnd(WidgetTester tester) async {
      for (var i = 0; i < 6; i++) {
        final state = tester.state<ScrollableState>(find.byType(Scrollable).first);
        state.position.jumpTo(state.position.maxScrollExtent);
        await tester.pumpAndSettle();
      }
    }

    testWidgets('menampilkan contoh produk dan HPP Rp 8.500', (tester) async {
      setMobileViewport(tester);
      await tester.pumpWidget(const ValuaApp());
      await tester.pumpAndSettle();

      expect(find.text('Hitung HPP'), findsOneWidget);
      expect(find.text('Kopi Susu 1 Liter'), findsOneWidget);
      expect(find.textContaining('Rp 8.500'), findsWidgets);
      await scrollToEnd(tester);
      expect(find.text('Hitung & lihat kanal'), findsOneWidget);
      expect(find.text('Hitung'), findsOneWidget);
      expect(find.text('Kanal'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('Produk'));
      await tester.pumpAndSettle();
      expect(find.text('Totebag Kanvas Custom'), findsOneWidget);
    });

    testWidgets('menekan CTA menampilkan modal menghitung lalu perbandingan kanal', (tester) async {
      setMobileViewport(tester);
      await tester.pumpWidget(const ValuaApp());
      await tester.pumpAndSettle();

      await scrollToEnd(tester);
      await tester.tap(find.byKey(const Key('calculate-button')));
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.text('Menghitung…'), findsOneWidget);
      await tester.pumpAndSettle();

      expect(find.text('Harga per kanal'), findsOneWidget);
      expect(find.text('Perbandingan kanal'), findsOneWidget);
      expect(find.textContaining('Rp 16.500'), findsOneWidget);
    });
  });
}
