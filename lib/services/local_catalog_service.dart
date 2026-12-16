import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/catalog_category_model.dart';
import '../models/catalog_product_model.dart';

// LOCAL CATALOG & CATEGORY STORAGE SERVICE
class LocalCatalogService {
  LocalCatalogService({this._preferences});

  static const String catalogStorageKey = 'puja_elektronik_catalog_v1';
  static const String categoriesStorageKey = 'puja_elektronik_categories_v1';
  static const String imageKeyPrefix = 'puja_elektronik_img_';

  SharedPreferences? _preferences;

  Future<SharedPreferences> _getPrefs() async {
    return _preferences ??= await SharedPreferences.getInstance();
  }

  // LOAD PRODUCTS WITH SPLIT IMAGE KEYS
  Future<List<CatalogProductModel>> loadProducts() async {
    final prefs = await _getPrefs();
    final rawJson = prefs.getString(catalogStorageKey);
    if (rawJson == null || rawJson.trim().isEmpty) {
      return <CatalogProductModel>[];
    }

    try {
      final decoded = jsonDecode(rawJson);
      if (decoded is! List) return <CatalogProductModel>[];

      final products = <CatalogProductModel>[];
      for (final entry in decoded) {
        if (entry is! Map) continue;
        final model = CatalogProductModel.fromJson(
          Map<String, dynamic>.from(entry),
        );
        if (model.id.isEmpty || model.name.isEmpty) continue;

        final storedImage = prefs.getString('$imageKeyPrefix${model.id}');
        final resolvedBase64 = storedImage ?? model.imageBase64;
        products.add(
          resolvedBase64 != null && resolvedBase64.isNotEmpty
              ? model.copyWith(imageBase64: resolvedBase64)
              : model,
        );
      }
      return products;
    } catch (_) {
      return <CatalogProductModel>[];
    }
  }

  // SAVE PRODUCTS & CLEAN UP ORPHAN IMAGE KEYS
  Future<void> saveProducts(List<CatalogProductModel> products) async {
    final prefs = await _getPrefs();

    final indexPayload = products
        .map((product) => product.toJson(includeImageBase64: false))
        .toList();
    await prefs.setString(catalogStorageKey, jsonEncode(indexPayload));

    final activeImageKeys = <String>{};
    for (final product in products) {
      final key = '$imageKeyPrefix${product.id}';
      final base64 = product.imageBase64?.trim();
      if (base64 != null && base64.isNotEmpty) {
        activeImageKeys.add(key);
        await prefs.setString(key, base64);
      } else if (prefs.containsKey(key)) {
        await prefs.remove(key);
      }
    }

    for (final existingKey in prefs.getKeys().toList()) {
      if (existingKey.startsWith(imageKeyPrefix) &&
          !activeImageKeys.contains(existingKey)) {
        await prefs.remove(existingKey);
      }
    }
  }

  // LOAD STORE CATEGORIES
  Future<List<CatalogCategoryModel>> loadCategories() async {
    final prefs = await _getPrefs();
    final rawJson = prefs.getString(categoriesStorageKey);
    if (rawJson == null || rawJson.trim().isEmpty) {
      return List<CatalogCategoryModel>.from(CatalogCategoryModel.defaults);
    }

    try {
      final decoded = jsonDecode(rawJson);
      if (decoded is! List) {
        return List<CatalogCategoryModel>.from(CatalogCategoryModel.defaults);
      }
      final loaded = decoded
          .whereType<Map>()
          .map(
            (item) => CatalogCategoryModel.fromJson(
              Map<String, dynamic>.from(item),
            ),
          )
          .where((cat) => cat.id.isNotEmpty && cat.name.isNotEmpty)
          .toList();

      return loaded.isEmpty
          ? List<CatalogCategoryModel>.from(CatalogCategoryModel.defaults)
          : loaded;
    } catch (_) {
      return List<CatalogCategoryModel>.from(CatalogCategoryModel.defaults);
    }
  }

  // SAVE STORE CATEGORIES
  Future<void> saveCategories(List<CatalogCategoryModel> categories) async {
    final prefs = await _getPrefs();
    final encoded = jsonEncode(categories.map((c) => c.toJson()).toList());
    await prefs.setString(categoriesStorageKey, encoded);
  }

  // PORTABLE BACKUP EXPORT & IMPORT
  String buildExportJson({
    required List<CatalogProductModel> products,
    required List<CatalogCategoryModel> categories,
  }) {
    final payload = <String, dynamic>{
      'version': 1,
      'exported_at': DateTime.now().toIso8601String(),
      'categories': categories.map((c) => c.toJson()).toList(),
      'products': products
          .map((p) => p.toJson(includeImageBase64: true))
          .toList(),
    };
    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  CatalogBackupPayload? parseImportJson(String rawBackup) {
    try {
      final decoded = jsonDecode(rawBackup.trim());
      if (decoded is! Map) return null;

      final map = Map<String, dynamic>.from(decoded);
      final rawProducts = map['products'];
      final rawCategories = map['categories'];
      if (rawProducts is! List) return null;

      final parsedProducts = rawProducts
          .whereType<Map>()
          .map(
            (item) =>
                CatalogProductModel.fromJson(Map<String, dynamic>.from(item)),
          )
          .where((p) => p.id.isNotEmpty && p.name.isNotEmpty)
          .toList();

      final parsedCategories = rawCategories is List
          ? rawCategories
                .whereType<Map>()
                .map(
                  (item) => CatalogCategoryModel.fromJson(
                    Map<String, dynamic>.from(item),
                  ),
                )
                .where((c) => c.id.isNotEmpty && c.name.isNotEmpty)
                .toList()
          : <CatalogCategoryModel>[];

      return CatalogBackupPayload(
        products: parsedProducts,
        categories: parsedCategories,
      );
    } catch (_) {
      return null;
    }
  }
}

class CatalogBackupPayload {
  const CatalogBackupPayload({
    required this.products,
    required this.categories,
  });

  final List<CatalogProductModel> products;
  final List<CatalogCategoryModel> categories;
}
