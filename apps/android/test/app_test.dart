import 'dart:convert';
import 'dart:typed_data';

import 'package:cross_file/cross_file.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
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

    test('menolak backup melebihi batas 2 MB atau produk berlebihan', () {
      final oversized = '{"schemaVersion":"1.0.0","products":["${'a' * (ProductStorage.maxBackupBytes + 10)}"]}';
      expect(
        () => ProductStorage.parseBackup(oversized),
        throwsA(isA<StorageException>().having((e) => e.message, 'message', contains('2 MB'))),
      );

      final single = Product.sampleKopiSusu().toJson();
      final tooMany = jsonEncode({
        'schemaVersion': '1.0.0',
        'products': List.filled(ProductStorage.maxProducts + 1, single),
      });
      expect(
        () => ProductStorage.parseBackup(tooMany),
        throwsA(isA<StorageException>().having((e) => e.message, 'message', contains('500'))),
      );
    });

    test('backup v2 menyimpan master bahan, cascade update, dan auto-unlink', () {
      const mat = MaterialItem(
        id: 'mat-kopi',
        name: 'Kopi bubuk',
        group: CostGroup.bahan,
        unitPrice: 96000,
        priceUnit: 'kg',
        updatedAt: 1000,
      );
      final base = Product.sampleKopiSusu();
      final linked = base.copyWith(costLines: [
        CostLine(
          group: CostGroup.bahan,
          name: 'Kopi bubuk',
          quantity: 250,
          unit: 'g',
          unitPrice: 96000,
          priceUnit: 'kg',
          materialId: mat.id,
        ),
        ...base.costLines.skip(1),
      ]);
      final rawV2 = jsonEncode(ValuaBackup(
        schemaVersion: '2.0.0',
        exportedAt: 123456,
        products: [linked],
        materials: [mat],
      ).toJson());

      final restored = ProductStorage.parseBackupData(rawV2);
      expect(restored.materials.length, 1);
      expect(restored.products.first.costLines.first.materialId, mat.id);

      final updated = ProductStorage.applyMaterialUpdate(
        restored.products,
        mat.copyWith(unitPrice: 200000),
      );
      expect(updated.first.costLines.first.unitPrice, 200000);

      final unlinked = ProductStorage.unlinkMaterial(updated, mat.id);
      expect(unlinked.first.costLines.first.materialId, isNull);
      expect(unlinked.first.costLines.first.unitPrice, 200000);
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

    Future<void> reveal(WidgetTester tester, Finder target) async {
      try {
        await tester.scrollUntilVisible(target, 300, scrollable: find.byType(Scrollable).first);
      } catch (_) {}
      await tester.pumpAndSettle();
    }

    String fieldText(WidgetTester tester, Finder field) =>
        tester.state<FormFieldState<String>>(field).value ?? '';

    Future<void> openTab(WidgetTester tester, String label) async {
      await tester.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text(label)));
      await tester.pumpAndSettle();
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

    testWidgets('mengubah nama dan kategori produk tersimpan di daftar produk', (tester) async {
      setMobileViewport(tester);
      await tester.pumpWidget(const ValuaApp());
      await tester.pumpAndSettle();

      await tester.enterText(find.byKey(const Key('product-name')), 'Kopi Susu Baru');
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('product-category')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Jasa').last);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Produk'));
      await tester.pumpAndSettle();
      expect(find.text('Kopi Susu Baru'), findsOneWidget);
      expect(find.textContaining('Jasa ·'), findsWidgets);
    });

    testWidgets('mengganti produk memperbarui field biaya tanpa menyisakan data lama', (tester) async {
      setMobileViewport(tester);
      await tester.pumpWidget(const ValuaApp());
      await tester.pumpAndSettle();
      await reveal(tester, find.byKey(const ValueKey('line-0-name')));
      expect(fieldText(tester, find.byKey(const ValueKey('line-0-name'))), 'Kopi bubuk');

      await openTab(tester, 'Produk');
      await tester.tap(find.text('Buka').last);
      await tester.pumpAndSettle();
      await reveal(tester, find.byKey(const ValueKey('line-0-name')));

      expect(fieldText(tester, find.byKey(const ValueKey('line-0-name'))), 'Kain kanvas');
      await reveal(tester, find.byKey(const Key('target-net')));
      expect(fieldText(tester, find.byKey(const Key('target-net'))), '25000');
    });

    testWidgets('jumlah biaya bisa diketik tepat untuk satuan gram', (tester) async {
      setMobileViewport(tester);
      await tester.pumpWidget(const ValuaApp());
      await tester.pumpAndSettle();

      await reveal(tester, find.byKey(const ValueKey('line-0-qty')));
      await tester.enterText(find.byKey(const ValueKey('line-0-qty')), '250');
      await tester.pumpAndSettle();
      final prefs = await SharedPreferences.getInstance();
      final saved = ProductStorage.parseBackup('{"schemaVersion":"1.0.0","products":${prefs.getString('valua_products_v1')}}');
      expect(saved.first.costLines.first.quantity, 250);
    });

    testWidgets('menghapus semua produk tidak memunculkan contoh lagi saat dibuka ulang', (tester) async {
      setMobileViewport(tester);
      await tester.pumpWidget(const ValuaApp());
      await tester.pumpAndSettle();

      for (var i = 0; i < 2; i++) {
        await openTab(tester, 'Produk');
        await tester.tap(find.byTooltip('Hapus').first);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Hapus').last);
        await tester.pumpAndSettle();
      }
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('valua_products_v1'), '[]');

      await tester.pumpWidget(const ValuaApp());
      await tester.pumpAndSettle();
      final reopened = await SharedPreferences.getInstance();
      expect(reopened.getString('valua_products_v1'), '[]');
    });

    testWidgets('impor ke daftar kosong langsung menampilkan produk yang diimpor', (tester) async {
      setMobileViewport(tester);
      SharedPreferences.setMockInitialValues({'valua_products_v1': '[]'});
      FilePickerPlatform.instance = _FakePicker(
        jsonEncode({
          'schemaVersion': '1.0.0',
          'exportedAt': 123456,
          'products': [Product.sampleKopiSusu().toJson()],
        }),
      );

      await tester.pumpWidget(const ValuaApp());
      await tester.pumpAndSettle();
      await openTab(tester, 'Data');
      await tester.tap(find.text('Muat Salinan Data'));
      await tester.pumpAndSettle();
      expect(find.text('1 produk berhasil diimpor.'), findsOneWidget);
      await openTab(tester, 'Hitung');
      expect(find.text('Rp 8.500'), findsOneWidget);
    });

    testWidgets('mode Cek Harga Pasar menampilkan uang bersih dan peringatan margin', (tester) async {
      setMobileViewport(tester);
      await tester.pumpWidget(const ValuaApp());
      await tester.pumpAndSettle();

      await openTab(tester, 'Kanal');
      await tester.tap(find.byKey(const Key('mode-market')));
      await tester.pumpAndSettle();

      await tester.enterText(find.byKey(const Key('market-price')), '12000');
      await tester.pumpAndSettle();

      expect(find.text('Rp 8.600'), findsOneWidget);
      expect(find.textContaining('peringatan margin'), findsWidgets);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Master Bahan memperbarui HPP produk tertaut dan memunculkan badge Margin tipis', (tester) async {
      setMobileViewport(tester);
      await tester.pumpWidget(const ValuaApp());
      await tester.pumpAndSettle();

      await reveal(tester, find.byKey(const ValueKey('line-0-save-master')));
      await tester.tap(find.byKey(const ValueKey('line-0-save-master')));
      await tester.pumpAndSettle();
      expect(find.text('Tertaut Master'), findsOneWidget);

      await openTab(tester, 'Bahan');
      expect(find.text('Kopi bubuk'), findsOneWidget);
      await tester.tap(find.text('Ubah harga'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('material-price-field')), '240000');
      await tester.tap(find.text('Simpan'));
      await tester.pumpAndSettle();

      await openTab(tester, 'Produk');
      expect(find.text('Margin tipis'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('mode gelap (dark mode) merender seluruh tab tanpa error dan overflow', (tester) async {
      setMobileViewport(tester);
      await tester.pumpWidget(const ValuaApp(themeMode: ThemeMode.dark));
      await tester.pumpAndSettle();
      expect(find.text('Hitung HPP'), findsOneWidget);
      await openTab(tester, 'Kanal');
      expect(find.text('Harga per kanal'), findsOneWidget);
      await openTab(tester, 'Bahan');
      expect(find.text('Master Bahan'), findsOneWidget);
      await openTab(tester, 'Data');
      expect(find.text('Cadangan & Pindah Data'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('toggle tema mengganti terang ke gelap dan tersimpan', (tester) async {
      setMobileViewport(tester);
      await tester.pumpWidget(const ValuaApp());
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('theme-toggle-Hitung HPP')));
      await tester.pumpAndSettle();
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('valua_theme_mode_v1'), 'dark');

      await tester.tap(find.byKey(const ValueKey('theme-toggle-Hitung HPP')));
      await tester.pumpAndSettle();
      expect(prefs.getString('valua_theme_mode_v1'), 'light');
      expect(tester.takeException(), isNull);
    });
  });
}

class _FakePicker extends FilePickerPlatform {
  _FakePicker(this.raw);
  final String raw;

  @override
  Future<List<PlatformFile>> pickFiles({
    String? dialogTitle,
    String? initialDirectory,
    FileType type = FileType.any,
    List<String>? allowedExtensions,
    Function(FilePickerStatus)? onFileLoading,
    int compressionQuality = 0,
    AndroidOptions androidOptions = const AndroidOptions(),
    DarwinOptions darwinOptions = const DarwinOptions(),
    WindowsOptions windowsOptions = const WindowsOptions(),
    LinuxOptions linuxOptions = const LinuxOptions(),
    WebOptions webOptions = const WebOptions(),
  }) async {
    return [_FakePlatformFile(raw)];
  }
}

final class _FakePlatformFile extends PlatformFile {
  _FakePlatformFile(this.raw);
  final String raw;

  @override
  String get name => 'valua-backup.json';
  @override
  Uri get uri => Uri.parse('file:///valua-backup.json');
  @override
  XFile get xFile => XFile.fromData(Uint8List.fromList(utf8.encode(raw)), name: name);
  @override
  int? lengthSync() => utf8.encode(raw).length;
  @override
  Future<int?> length() async => lengthSync();
  @override
  Future<Uint8List> readAsBytes() async => Uint8List.fromList(utf8.encode(raw));
  @override
  Stream<Uint8List> readAsByteStream() => Stream.value(Uint8List.fromList(utf8.encode(raw)));
}
