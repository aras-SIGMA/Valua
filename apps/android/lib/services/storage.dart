import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:valua_hpp_core/hpp.dart';

import '../models/product.dart';

class StorageException implements Exception {
  final String message;
  const StorageException(this.message);
  @override
  String toString() => message;
}

class ProductStorage {
  static const String _key = 'valua_products_v1';
  static const String _materialsKey = 'valua_materials_v1';
  static const String _schemaVersion = '2.0.0';
  static const int maxBackupBytes = 2 * 1024 * 1024;
  static const int maxProducts = 500;
  static const int maxMaterials = 500;
  static const int maxCostLines = 200;
  static const int maxChannels = 50;
  static const int maxTextLength = 120;

  Future<List<MaterialItem>> loadMaterials() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_materialsKey);
    if (raw == null) return [];
    if (raw.length > maxBackupBytes) {
      throw const StorageException('Ukuran data master bahan melebihi batas aman 2 MB.');
    }
    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded
        .take(maxMaterials)
        .map((e) => _sanitizeMaterial(MaterialItem.fromJson(e as Map<String, dynamic>)))
        .toList();
  }

  Future<void> saveMaterials(List<MaterialItem> materials) async {
    if (materials.length > maxMaterials) {
      throw const StorageException('Jumlah master bahan melebihi batas maksimum.');
    }
    final encoded = jsonEncode(materials.map((m) => m.toJson()).toList());
    if (encoded.length > maxBackupBytes) {
      throw const StorageException('Ukuran data master bahan melebihi batas 2 MB.');
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_materialsKey, encoded);
  }

  Future<List<Product>> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null) {
      final samples = [Product.sampleKopiSusu(), Product.sampleTotebag()];
      await save(samples);
      return samples;
    }
    if (raw.length > maxBackupBytes) {
      throw const StorageException('Ukuran data lokal melebihi batas aman 2 MB.');
    }
    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded
        .take(maxProducts)
        .map((e) => _sanitizeProduct(Product.fromJson(e as Map<String, dynamic>)))
        .toList();
  }

  Future<void> save(List<Product> products) async {
    if (products.length > maxProducts) {
      throw const StorageException('Jumlah produk melebihi batas maksimum.');
    }
    final encoded = jsonEncode(products.map((p) => p.toJson()).toList());
    if (encoded.length > maxBackupBytes) {
      throw const StorageException('Ukuran data produk melebihi batas 2 MB.');
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, encoded);
  }

  Future<File> writeBackupFile(List<Product> products, [List<MaterialItem> materials = const []]) async {
    if (products.length > maxProducts) {
      throw const StorageException('Jumlah produk melebihi batas maksimum.');
    }
    if (materials.length > maxMaterials) {
      throw const StorageException('Jumlah master bahan melebihi batas maksimum.');
    }
    final backup = ValuaBackup(
      schemaVersion: _schemaVersion,
      exportedAt: DateTime.now().millisecondsSinceEpoch,
      products: products,
      materials: materials,
    );
    final dir = await getApplicationDocumentsDirectory();
    final stamp = DateTime.now().toIso8601String().replaceAll(RegExp(r'[:.]'), '-');
    final file = File('${dir.path}/valua-backup-$stamp.json');
    await file.writeAsString(const JsonEncoder.withIndent('  ').convert(backup.toJson()));
    return file;
  }

  Future<void> shareBackup(List<Product> products, [List<MaterialItem> materials = const []]) async {
    final file = await writeBackupFile(products, materials);
    await SharePlus.instance.share(ShareParams(files: [XFile(file.path)]));
  }

  Future<ValuaBackup> pickAndParseBackupData() async {
    final files = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['json'],
    );
    if (files.isEmpty) {
      throw const StorageException('Tidak ada file yang dipilih.');
    }
    final selected = files.single;
    final declaredLength = await selected.length();
    if (declaredLength != null && declaredLength > maxBackupBytes) {
      throw const StorageException('Ukuran file backup melebihi batas 2 MB.');
    }
    final bytes = await selected.readAsBytes();
    if (bytes.length > maxBackupBytes) {
      throw const StorageException('Ukuran file backup melebihi batas 2 MB.');
    }
    final raw = utf8.decode(bytes);
    return parseBackupData(raw);
  }

  Future<List<Product>> pickAndParseBackup() async => (await pickAndParseBackupData()).products;

  static MaterialItem _sanitizeMaterial(MaterialItem m) {
    if (m.id.trim().isEmpty || m.id.length > maxTextLength) {
      throw const StorageException('ID master bahan pada backup tidak valid.');
    }
    if (!m.unitPrice.isFinite || m.unitPrice < 0 || m.priceUnit.isEmpty || m.priceUnit.length > 24) {
      throw const StorageException('Harga atau satuan master bahan tidak valid.');
    }
    return MaterialItem(
      id: m.id.trim(),
      name: m.name.length > maxTextLength ? m.name.substring(0, maxTextLength) : m.name,
      group: m.group,
      unitPrice: m.unitPrice,
      priceUnit: m.priceUnit,
      updatedAt: m.updatedAt,
    );
  }

  static Product _sanitizeProduct(Product p) {
    if (p.id.trim().isEmpty || p.id.length > maxTextLength) {
      throw const StorageException('ID produk pada backup tidak valid.');
    }
    if (p.costLines.length > maxCostLines) {
      throw const StorageException('Jumlah baris biaya pada produk melebihi batas.');
    }
    if (p.channels.isEmpty || p.channels.length > maxChannels) {
      throw const StorageException('Konfigurasi kanal pada produk tidak valid.');
    }
    if (!p.outputQuantity.isFinite || !p.targetNet.isFinite || !p.marketPrice.isFinite || p.marketPrice < 0) {
      throw const StorageException('Angka produk pada backup tidak valid.');
    }
    for (final line in p.costLines) {
      if (!line.quantity.isFinite ||
          !line.unitPrice.isFinite ||
          line.quantity < 0 ||
          line.unitPrice < 0 ||
          line.unit.isEmpty ||
          line.unit.length > 24 ||
          line.priceUnit.isEmpty ||
          line.priceUnit.length > 24) {
        throw const StorageException('Baris biaya pada backup tidak valid.');
      }
    }
    for (final ch in p.channels) {
      if (ch.id.isEmpty ||
          ch.id.length > 48 ||
          !ch.commissionRate.isFinite ||
          !ch.fixedFee.isFinite) {
        throw const StorageException('Tarif kanal pada backup tidak valid.');
      }
    }
    return Product(
      id: p.id.trim(),
      name: p.name.length > maxTextLength ? p.name.substring(0, maxTextLength) : p.name,
      category: productCategories.contains(p.category) ? p.category : 'Lainnya',
      costLines: p.costLines
          .map((c) => CostLine(
                group: c.group,
                name: c.name.length > maxTextLength ? c.name.substring(0, maxTextLength) : c.name,
                quantity: c.quantity,
                unit: c.unit,
                unitPrice: c.unitPrice,
                priceUnit: c.priceUnit,
                materialId: c.materialId != null && c.materialId!.length <= maxTextLength
                    ? c.materialId
                    : null,
              ))
          .toList(growable: false),
      outputQuantity: p.outputQuantity,
      outputUnit: p.outputUnit.isNotEmpty && p.outputUnit.length <= 24 ? p.outputUnit : 'porsi',
      roundingStep: p.roundingStep,
      targetNet: p.targetNet,
      marketPrice: p.marketPrice,
      ppnOnCommission: p.ppnOnCommission,
      channels: p.channels
          .map((c) => ChannelConfig(
                id: c.id,
                label: c.label.length > maxTextLength ? c.label.substring(0, maxTextLength) : c.label,
                commissionRate: c.commissionRate,
                fixedFee: c.fixedFee,
              ))
          .toList(growable: false),
      updatedAt: p.updatedAt,
    );
  }

  static ValuaBackup parseBackupData(String raw) {
    if (raw.length > maxBackupBytes) {
      throw const StorageException('Ukuran file backup melebihi batas 2 MB.');
    }
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      final version = decoded['schemaVersion'];
      if ((version != '1.0.0' && version != '2.0.0') || decoded['products'] is! List) {
        throw const StorageException('Format backup tidak dikenal.');
      }
      final rawList = decoded['products'] as List<dynamic>;
      if (rawList.length > maxProducts) {
        throw const StorageException('Jumlah produk backup melebihi batas 500 item.');
      }
      final rawMaterials = decoded['materials'];
      if (rawMaterials != null) {
        if (rawMaterials is! List) {
          throw const StorageException('Format daftar master bahan tidak valid.');
        }
        if (rawMaterials.length > maxMaterials) {
          throw const StorageException('Jumlah master bahan backup melebihi batas 500 item.');
        }
      }
      final backup = ValuaBackup.fromJson(decoded);
      return ValuaBackup(
        schemaVersion: backup.schemaVersion,
        exportedAt: backup.exportedAt,
        products: backup.products.map(_sanitizeProduct).toList(),
        materials: backup.materials.map(_sanitizeMaterial).toList(),
      );
    } on StorageException {
      rethrow;
    } catch (_) {
      throw const StorageException('File backup rusak atau bukan JSON Valua.');
    }
  }

  static List<Product> parseBackup(String raw) => parseBackupData(raw).products;

  static List<Product> applyMaterialUpdate(List<Product> products, MaterialItem material) =>
      products.map((p) {
        var changed = false;
        final nextLines = p.costLines.map((c) {
          if (c.materialId == material.id) {
            changed = true;
            return CostLine(
              group: c.group,
              name: c.name,
              quantity: c.quantity,
              unit: c.unit,
              unitPrice: material.unitPrice,
              priceUnit: material.priceUnit,
              materialId: c.materialId,
            );
          }
          return c;
        }).toList(growable: false);
        return changed ? p.copyWith(costLines: nextLines) : p;
      }).toList();

  static List<Product> unlinkMaterial(List<Product> products, String materialId) =>
      products.map((p) {
        var changed = false;
        final nextLines = p.costLines.map((c) {
          if (c.materialId == materialId) {
            changed = true;
            return CostLine(
              group: c.group,
              name: c.name,
              quantity: c.quantity,
              unit: c.unit,
              unitPrice: c.unitPrice,
              priceUnit: c.priceUnit,
              materialId: null,
            );
          }
          return c;
        }).toList(growable: false);
        return changed ? p.copyWith(costLines: nextLines) : p;
      }).toList();
}
