import 'dart:convert';
import 'dart:ui' show Size;

import 'package:flutter/widgets.dart' show ListView, Offset, Scrollable, ScrollableState;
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

    testWidgets('menampilkan contoh produk dan HPP Rp 8.500', (tester) async {
      setMobileViewport(tester);
      await tester.pumpWidget(const ValuaApp());
      await tester.pumpAndSettle();

      expect(find.text('Kopi Susu 1 Liter'), findsOneWidget);
      expect(find.textContaining('Rp 8.500'), findsWidgets);
      expect(find.text('Produk baru'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.drag(find.byType(ListView), const Offset(0, -600));
      await tester.pumpAndSettle();
      expect(find.text('Totebag Kanvas Custom'), findsOneWidget);
    });

    testWidgets('membuka editor dan melihat perbandingan kanal', (tester) async {
      setMobileViewport(tester);
      await tester.pumpWidget(const ValuaApp());
      await tester.pumpAndSettle();

      await tester.drag(find.byType(ListView), const Offset(0, -600));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Buka').first);
      await tester.pumpAndSettle();

      expect(find.text('Edit Produk'), findsOneWidget);
      final scrollable = tester.state<ScrollableState>(find.byType(Scrollable).first);
      scrollable.position.jumpTo(scrollable.position.maxScrollExtent);
      await tester.pumpAndSettle();
      expect(find.text('Perbandingan harga per kanal'), findsOneWidget);
      expect(find.textContaining('Rp 16.500'), findsOneWidget);
    });
  });
}
