import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/catalog_product_model.dart';

// LOCAL CATALOG STORAGE SERVICE
class LocalCatalogService {
  LocalCatalogService({this._preferences});

  static const String catalogStorageKey = 'puja_elektronik_catalog_v1';

  SharedPreferences? _preferences;

  Future<SharedPreferences> _getPrefs() async {
    return _preferences ??= await SharedPreferences.getInstance();
  }

  // LOAD INDEPENDENT CATALOG
  Future<List<CatalogProductModel>> loadProducts() async {
    final prefs = await _getPrefs();
    final rawJson = prefs.getString(catalogStorageKey);
    if (rawJson == null || rawJson.trim().isEmpty) {
      return <CatalogProductModel>[];
    }

    try {
      final decoded = jsonDecode(rawJson);
      if (decoded is! List) return <CatalogProductModel>[];
      return decoded
          .whereType<Map<String, dynamic>>()
          .map(CatalogProductModel.fromJson)
          .where((item) => item.id.isNotEmpty && item.name.isNotEmpty)
          .toList();
    } catch (_) {
      return <CatalogProductModel>[];
    }
  }

  // SAVE FULL CATALOG SNAPSHOT
  Future<void> saveProducts(List<CatalogProductModel> products) async {
    final prefs = await _getPrefs();
    final encoded = jsonEncode(
      products.map((product) => product.toJson()).toList(),
    );
    await prefs.setString(catalogStorageKey, encoded);
  }
}
