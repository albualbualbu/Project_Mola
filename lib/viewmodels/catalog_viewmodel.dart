import 'package:flutter/foundation.dart';

import '../models/catalog_product_model.dart';
import '../models/product_model.dart';
import '../services/local_catalog_service.dart';

// INDEPENDENT CATALOG VIEWMODEL
class CatalogViewModel extends ChangeNotifier {
  CatalogViewModel({required this._localCatalogService});

  final LocalCatalogService _localCatalogService;

  List<CatalogProductModel> _catalogProducts = <CatalogProductModel>[];
  bool _hasLoaded = false;
  bool _isLoading = false;
  bool _isSubmitting = false;
  String? _errorMessage;
  String? _successMessage;

  String _searchKeyword = '';
  String? _selectedCategoryName;
  double? _minPrice;
  double? _maxPrice;

  List<CatalogProductModel> get catalogProducts =>
      List<CatalogProductModel>.unmodifiable(_catalogProducts);

  List<CatalogProductModel> get activeCatalogProducts => _catalogProducts
      .where((product) => product.isActive)
      .toList(growable: false);

  List<CatalogProductModel> get filteredActiveProducts {
    final query = _searchKeyword.trim().toLowerCase();
    return activeCatalogProducts.where((product) {
      if (_selectedCategoryName != null &&
          product.categoryName.toLowerCase() !=
              _selectedCategoryName!.toLowerCase()) {
        return false;
      }
      if (query.isNotEmpty) {
        final haystack =
            '${product.name} ${product.categoryName} ${product.description ?? ''} ${product.sku ?? ''}'
                .toLowerCase();
        if (!haystack.contains(query)) {
          return false;
        }
      }
      if (_minPrice != null && product.price < _minPrice!) {
        return false;
      }
      if (_maxPrice != null && product.price > _maxPrice!) {
        return false;
      }
      return true;
    }).toList(growable: false);
  }

  List<String> get availableCategoryNames {
    final seen = <String>{};
    final result = <String>[];
    for (final product in activeCatalogProducts) {
      final name = product.categoryName.trim();
      if (name.isNotEmpty && seen.add(name.toLowerCase())) {
        result.add(name);
      }
    }
    return result;
  }

  bool get hasLoaded => _hasLoaded;
  bool get isLoading => _isLoading;
  bool get isSubmitting => _isSubmitting;
  String? get errorMessage => _errorMessage;
  String? get successMessage => _successMessage;

  String get searchKeyword => _searchKeyword;
  String? get selectedCategoryName => _selectedCategoryName;
  double? get minPrice => _minPrice;
  double? get maxPrice => _maxPrice;

  int get apiImportedCount =>
      _catalogProducts.where((p) => p.isImportedFromApi).length;

  int get manualProductCount =>
      _catalogProducts.where((p) => !p.isImportedFromApi).length;

  bool containsApiProduct(int apiProductId) {
    return _catalogProducts.any((item) => item.apiProductId == apiProductId);
  }

  void clearMessages() {
    if (_errorMessage == null && _successMessage == null) return;
    _errorMessage = null;
    _successMessage = null;
    notifyListeners();
  }

  // LOAD PERSISTED CATALOG
  Future<void> loadCatalog({bool forceReload = false}) async {
    if (_hasLoaded && !forceReload) return;
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _catalogProducts = await _localCatalogService.loadProducts();
      _hasLoaded = true;
    } catch (_) {
      _errorMessage = 'Gagal memuat daftar produk.';
    }

    _isLoading = false;
    notifyListeners();
  }

  // USER CATALOG FILTERS
  void applyFilters({
    String? search,
    String? categoryName,
    bool clearCategory = false,
    double? minPrice,
    double? maxPrice,
    bool clearPriceFilter = false,
  }) {
    if (search != null) {
      _searchKeyword = search.trim();
    }
    if (clearCategory) {
      _selectedCategoryName = null;
    } else if (categoryName != null) {
      _selectedCategoryName = categoryName;
    }
    if (clearPriceFilter) {
      _minPrice = null;
      _maxPrice = null;
    } else {
      if (minPrice != null) _minPrice = minPrice;
      if (maxPrice != null) _maxPrice = maxPrice;
    }
    notifyListeners();
  }

  void resetFilters() {
    _searchKeyword = '';
    _selectedCategoryName = null;
    _minPrice = null;
    _maxPrice = null;
    notifyListeners();
  }

  // IMPORT API PRODUCT TO LOCAL CATALOG
  Future<bool> importApiProduct(ProductModel apiProduct) async {
    _errorMessage = null;
    _successMessage = null;

    if (!apiProduct.isRelevantToElectronics) {
      _errorMessage = 'Hanya produk elektronik yang dapat ditambahkan.';
      notifyListeners();
      return false;
    }

    if (containsApiProduct(apiProduct.id)) {
      _errorMessage = '"${apiProduct.name}" sudah ada di daftar produk.';
      notifyListeners();
      return false;
    }

    _isSubmitting = true;
    notifyListeners();

    try {
      final imported = CatalogProductModel.fromApiProduct(apiProduct);
      final updatedList = <CatalogProductModel>[imported, ..._catalogProducts];
      await _localCatalogService.saveProducts(updatedList);
      _catalogProducts = updatedList;
      _hasLoaded = true;
      _successMessage = '"${apiProduct.name}" berhasil ditambahkan.';
      _isSubmitting = false;
      notifyListeners();
      return true;
    } catch (_) {
      _errorMessage = 'Gagal menambahkan produk.';
      _isSubmitting = false;
      notifyListeners();
      return false;
    }
  }

  // CREATE MANUAL PRODUCT LOCALLY
  Future<bool> addManualProduct({
    int? categoryId,
    required String categoryName,
    required String name,
    required String slug,
    String? sku,
    String? description,
    required double price,
    required int stock,
    double? weight,
    String? imageUrl,
    String? imageBase64,
    bool isActive = true,
  }) async {
    _isSubmitting = true;
    _errorMessage = null;
    _successMessage = null;
    notifyListeners();

    try {
      final now = DateTime.now().toIso8601String();
      final product = CatalogProductModel(
        id: 'manual_${DateTime.now().microsecondsSinceEpoch}',
        sourceType: CatalogProductSource.manual,
        apiProductId: null,
        categoryId: categoryId,
        categoryName: categoryName.trim(),
        name: name.trim(),
        slug: slug.trim(),
        sku: _trimOrNull(sku),
        description: _trimOrNull(description),
        price: price,
        stock: stock,
        weight: weight,
        imageUrl: _trimOrNull(imageUrl),
        imageBase64: imageBase64,
        isActive: isActive,
        createdAt: now,
        updatedAt: now,
      );

      final updatedList = <CatalogProductModel>[product, ..._catalogProducts];
      await _localCatalogService.saveProducts(updatedList);
      _catalogProducts = updatedList;
      _hasLoaded = true;
      _successMessage = 'Produk berhasil ditambahkan.';
      _isSubmitting = false;
      notifyListeners();
      return true;
    } catch (_) {
      _errorMessage = 'Gagal menambahkan produk.';
      _isSubmitting = false;
      notifyListeners();
      return false;
    }
  }

  // UPDATE LOCAL CATALOG PRODUCT
  Future<bool> updateCatalogProduct(CatalogProductModel updated) async {
    _isSubmitting = true;
    _errorMessage = null;
    _successMessage = null;
    notifyListeners();

    try {
      final index = _catalogProducts.indexWhere((p) => p.id == updated.id);
      if (index < 0) {
        _errorMessage = 'Produk tidak ditemukan.';
        _isSubmitting = false;
        notifyListeners();
        return false;
      }

      final nextList = <CatalogProductModel>[..._catalogProducts];
      nextList[index] = updated.copyWith(
        updatedAt: DateTime.now().toIso8601String(),
      );
      await _localCatalogService.saveProducts(nextList);
      _catalogProducts = nextList;
      _successMessage = 'Produk berhasil diperbarui.';
      _isSubmitting = false;
      notifyListeners();
      return true;
    } catch (_) {
      _errorMessage = 'Gagal memperbarui produk.';
      _isSubmitting = false;
      notifyListeners();
      return false;
    }
  }

  // DELETE LOCAL CATALOG PRODUCT
  Future<bool> deleteCatalogProduct(String id) async {
    _isSubmitting = true;
    _errorMessage = null;
    _successMessage = null;
    notifyListeners();

    try {
      final nextList = _catalogProducts.where((p) => p.id != id).toList();
      await _localCatalogService.saveProducts(nextList);
      _catalogProducts = nextList;
      _successMessage = 'Produk berhasil dihapus.';
      _isSubmitting = false;
      notifyListeners();
      return true;
    } catch (_) {
      _errorMessage = 'Gagal menghapus produk.';
      _isSubmitting = false;
      notifyListeners();
      return false;
    }
  }

  CatalogProductModel? findById(String id) {
    for (final product in _catalogProducts) {
      if (product.id == id) return product;
    }
    return null;
  }

  String? _trimOrNull(String? value) {
    if (value == null) return null;
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }
}
