import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/product.dart';

class StorageException implements Exception {
  final String message;
  const StorageException(this.message);
  @override
  String toString() => message;
}

class ProductStorage {
  static const String _key = 'valua_products_v1';
  static const String _schemaVersion = '1.0.0';

  Future<List<Product>> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null) {
      final samples = [Product.sampleKopiSusu(), Product.sampleTotebag()];
      await save(samples);
      return samples;
    }
    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded.map((e) => Product.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<void> save(List<Product> products) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, jsonEncode(products.map((p) => p.toJson()).toList()));
  }

  Future<File> writeBackupFile(List<Product> products) async {
    final backup = ValuaBackup(
      schemaVersion: _schemaVersion,
      exportedAt: DateTime.now().millisecondsSinceEpoch,
      products: products,
    );
    final dir = await getApplicationDocumentsDirectory();
    final stamp = DateTime.now().toIso8601String().replaceAll(RegExp(r'[:.]'), '-');
    final file = File('${dir.path}/valua-backup-$stamp.json');
    await file.writeAsString(const JsonEncoder.withIndent('  ').convert(backup.toJson()));
    return file;
  }

  Future<void> shareBackup(List<Product> products) async {
    final file = await writeBackupFile(products);
    await SharePlus.instance.share(ShareParams(files: [XFile(file.path)]));
  }

  Future<List<Product>> pickAndParseBackup() async {
    final files = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['json'],
    );
    if (files.isEmpty) {
      throw const StorageException('Tidak ada file yang dipilih.');
    }
    final raw = utf8.decode(await files.single.readAsBytes());
    return parseBackup(raw);
  }

  static List<Product> parseBackup(String raw) {
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      if (decoded['schemaVersion'] is! String || decoded['products'] is! List) {
        throw const StorageException('Format backup tidak dikenal.');
      }
      final backup = ValuaBackup.fromJson(decoded);
      return backup.products;
    } on StorageException {
      rethrow;
    } catch (_) {
      throw const StorageException('File backup rusak atau bukan JSON Valua.');
    }
  }
}
