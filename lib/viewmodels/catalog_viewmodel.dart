import 'package:flutter/foundation.dart';

import '../core/utils/formatters.dart';
import '../models/catalog_category_model.dart';
import '../models/catalog_product_model.dart';
import '../models/category_model.dart';
import '../models/product_model.dart';
import '../services/local_catalog_service.dart';

// SORT & ADMIN FILTER OPTIONS
enum CatalogSortOption {
  newest('Terbaru'),
  priceLowToHigh('Harga Terendah'),
  priceHighToLow('Harga Tertinggi'),
  nameAsc('Nama A-Z'),
  stockHighToLow('Stok Terbanyak');

  const CatalogSortOption(this.label);
  final String label;
}

enum AdminProductFilter {
  all('Semua'),
  active('Aktif'),
  inactive('Nonaktif'),
  outOfStock('Stok Habis');

  const AdminProductFilter(this.label);
  final String label;
}

// INDEPENDENT CATALOG VIEWMODEL
class CatalogViewModel extends ChangeNotifier {
  CatalogViewModel({required this._localCatalogService});

  final LocalCatalogService _localCatalogService;

  List<CatalogProductModel> _catalogProducts = <CatalogProductModel>[];
  List<CatalogCategoryModel> _storeCategories = List<CatalogCategoryModel>.from(
    CatalogCategoryModel.defaults,
  );

  bool _hasLoaded = false;
  bool _isLoading = false;
  bool _isSubmitting = false;
  String? _errorMessage;
  String? _successMessage;

  String _searchKeyword = '';
  String? _selectedCategoryName;
  double? _minPrice;
  double? _maxPrice;
  CatalogSortOption _sortOption = CatalogSortOption.newest;

  List<CatalogProductModel> get catalogProducts =>
      List<CatalogProductModel>.unmodifiable(_catalogProducts);

  List<CatalogCategoryModel> get storeCategories =>
      List<CatalogCategoryModel>.unmodifiable(_storeCategories);

  List<CatalogCategoryModel> get activeStoreCategories => _storeCategories
      .where((category) => category.isActive)
      .toList(growable: false);

  List<CatalogProductModel> get activeCatalogProducts => _catalogProducts
      .where((product) => product.isActive)
      .toList(growable: false);

  List<CatalogProductModel> get filteredActiveProducts {
    final query = _searchKeyword.trim().toLowerCase();
    final filtered = activeCatalogProducts.where((product) {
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
    }).toList();

    switch (_sortOption) {
      case CatalogSortOption.newest:
        filtered.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
      case CatalogSortOption.priceLowToHigh:
        filtered.sort((a, b) => a.price.compareTo(b.price));
      case CatalogSortOption.priceHighToLow:
        filtered.sort((a, b) => b.price.compareTo(a.price));
      case CatalogSortOption.nameAsc:
        filtered.sort(
          (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
        );
      case CatalogSortOption.stockHighToLow:
        filtered.sort((a, b) => b.stock.compareTo(a.stock));
    }

    return List<CatalogProductModel>.unmodifiable(filtered);
  }

  List<CatalogProductModel> filteredAdminProducts({
    String query = '',
    AdminProductFilter filter = AdminProductFilter.all,
  }) {
    final normalizedQuery = query.trim().toLowerCase();
    return _catalogProducts
        .where((product) {
          switch (filter) {
            case AdminProductFilter.all:
              break;
            case AdminProductFilter.active:
              if (!product.isActive) return false;
            case AdminProductFilter.inactive:
              if (product.isActive) return false;
            case AdminProductFilter.outOfStock:
              if (product.stock > 0) return false;
          }

          if (normalizedQuery.isNotEmpty) {
            final text =
                '${product.name} ${product.categoryName} ${product.sku ?? ''}'
                    .toLowerCase();
            if (!text.contains(normalizedQuery)) return false;
          }
          return true;
        })
        .toList(growable: false);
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

  List<String> get selectableCategoryNames {
    final seen = <String>{};
    final result = <String>[];

    for (final cat in activeStoreCategories) {
      final name = cat.name.trim();
      if (name.isNotEmpty && seen.add(name.toLowerCase())) {
        result.add(name);
      }
    }
    if (result.isEmpty) {
      for (final def in CatalogCategoryModel.defaults) {
        if (seen.add(def.name.toLowerCase())) {
          result.add(def.name);
        }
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
  CatalogSortOption get sortOption => _sortOption;

  int get inactiveCount => _catalogProducts.where((p) => !p.isActive).length;
  int get outOfStockCount =>
      _catalogProducts.where((p) => p.stock <= 0).length;

  bool containsApiProduct(int apiProductId) {
    return _catalogProducts.any((item) => item.apiProductId == apiProductId);
  }

  CatalogProductModel? findById(String id) {
    for (final item in _catalogProducts) {
      if (item.id == id) return item;
    }
    return null;
  }

  int productCountInCategory(String categoryName) {
    final target = categoryName.trim().toLowerCase();
    return _catalogProducts
        .where((p) => p.categoryName.trim().toLowerCase() == target)
        .length;
  }

  void clearMessages() {
    if (_errorMessage == null && _successMessage == null) return;
    _errorMessage = null;
    _successMessage = null;
    notifyListeners();
  }

  // LOAD PERSISTED CATALOG & CATEGORIES
  Future<void> loadCatalog({bool forceReload = false}) async {
    if (_hasLoaded && !forceReload) return;
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final results = await Future.wait<dynamic>([
        _localCatalogService.loadProducts(),
        _localCatalogService.loadCategories(),
      ]);
      _catalogProducts = results[0] as List<CatalogProductModel>;
      _storeCategories = results[1] as List<CatalogCategoryModel>;
      _hasLoaded = true;
    } catch (_) {
      _errorMessage = 'Gagal memuat daftar produk.';
    }

    _isLoading = false;
    notifyListeners();
  }

  // SEED INITIAL ELECTRONICS PRODUCTS FROM SUPPLIER
  Future<int> seedInitialProducts(
    List<ProductModel> supplierProducts, {
    int limit = 6,
  }) async {
    _errorMessage = null;
    _successMessage = null;

    final candidates = supplierProducts
        .where(
          (item) =>
              item.isRelevantToElectronics && !containsApiProduct(item.id),
        )
        .take(limit)
        .toList();

    if (candidates.isEmpty) {
      _errorMessage = 'Belum ada produk baru yang siap dimuat.';
      notifyListeners();
      return 0;
    }

    _isSubmitting = true;
    notifyListeners();

    try {
      final imported = candidates
          .map((item) => CatalogProductModel.fromApiProduct(item))
          .toList();
      final updatedProducts = <CatalogProductModel>[
        ...imported,
        ..._catalogProducts,
      ];

      final nextCategories = List<CatalogCategoryModel>.from(_storeCategories);
      final existingCategoryNames = nextCategories
          .map((c) => c.name.trim().toLowerCase())
          .toSet();
      for (final item in imported) {
        final name = item.categoryName.trim();
        if (name.isNotEmpty &&
            existingCategoryNames.add(name.toLowerCase())) {
          nextCategories.add(
            CatalogCategoryModel(
              id: 'cat_${AppFormatters.toSlug(name)}',
              name: name,
              slug: AppFormatters.toSlug(name),
            ),
          );
        }
      }

      await _localCatalogService.saveProducts(updatedProducts);
      await _localCatalogService.saveCategories(nextCategories);
      _catalogProducts = updatedProducts;
      _storeCategories = nextCategories;
      _hasLoaded = true;
      _successMessage = '${imported.length} produk awal berhasil dimuat.';
      _isSubmitting = false;
      notifyListeners();
      return imported.length;
    } catch (_) {
      _errorMessage = 'Gagal memuat koleksi produk awal.';
      _isSubmitting = false;
      notifyListeners();
      return 0;
    }
  }

  // USER CATALOG FILTERS & SORTING
  void applyFilters({
    String? search,
    String? categoryName,
    bool clearCategory = false,
    double? minPrice,
    double? maxPrice,
    bool clearPriceFilter = false,
    CatalogSortOption? sortOption,
  }) {
    if (search != null) {
      _searchKeyword = search.trim();
    }
    if (clearCategory) {
      _selectedCategoryName = null;
    } else if (categoryName != null) {
      _selectedCategoryName = categoryName.trim().isEmpty
          ? null
          : categoryName.trim();
    }
    if (clearPriceFilter) {
      _minPrice = null;
      _maxPrice = null;
    } else {
      if (minPrice != null) _minPrice = minPrice;
      if (maxPrice != null) _maxPrice = maxPrice;
    }
    if (sortOption != null) {
      _sortOption = sortOption;
    }
    notifyListeners();
  }

  void resetFilters() {
    _searchKeyword = '';
    _selectedCategoryName = null;
    _minPrice = null;
    _maxPrice = null;
    _sortOption = CatalogSortOption.newest;
    notifyListeners();
  }

  // IMPORT SUPPLIER PRODUCT
  Future<bool> importApiProduct(ProductModel supplierProduct) async {
    _errorMessage = null;
    _successMessage = null;

    if (!supplierProduct.isRelevantToElectronics) {
      _errorMessage = 'Produk ini tidak termasuk kategori elektronik.';
      notifyListeners();
      return false;
    }

    if (containsApiProduct(supplierProduct.id)) {
      _errorMessage = 'Produk sudah ada di daftar produk toko.';
      notifyListeners();
      return false;
    }

    _isSubmitting = true;
    notifyListeners();

    try {
      final imported = CatalogProductModel.fromApiProduct(supplierProduct);
      final updated = <CatalogProductModel>[imported, ..._catalogProducts];
      await _ensureCategoryExists(imported.categoryName);
      await _localCatalogService.saveProducts(updated);
      _catalogProducts = updated;
      _hasLoaded = true;
      _successMessage =
          'Produk "${supplierProduct.name}" berhasil ditambahkan.';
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

  // SYNC IMPORTED PRODUCT PRICE & STOCK
  Future<bool> syncImportedProduct(ProductModel supplierProduct) async {
    _errorMessage = null;
    _successMessage = null;

    final index = _catalogProducts.indexWhere(
      (item) => item.apiProductId == supplierProduct.id,
    );
    if (index == -1) {
      _errorMessage = 'Produk tidak ditemukan di daftar produk toko.';
      notifyListeners();
      return false;
    }

    _isSubmitting = true;
    notifyListeners();

    try {
      final existing = _catalogProducts[index];
      final synced = existing.copyWith(
        name: supplierProduct.name,
        description: supplierProduct.description,
        price: supplierProduct.price,
        stock: supplierProduct.stock,
        weight: supplierProduct.weight,
        imageUrl: supplierProduct.resolvedImageUrl,
        updatedAt: DateTime.now().toIso8601String(),
      );
      final nextList = List<CatalogProductModel>.from(_catalogProducts);
      nextList[index] = synced;
      await _localCatalogService.saveProducts(nextList);
      _catalogProducts = nextList;
      _successMessage = 'Data "${synced.name}" berhasil diperbarui.';
      _isSubmitting = false;
      notifyListeners();
      return true;
    } catch (_) {
      _errorMessage = 'Gagal menyinkronkan data produk.';
      _isSubmitting = false;
      notifyListeners();
      return false;
    }
  }

  // ADD MANUAL PRODUCT
  Future<bool> addManualProduct({
    int? categoryId,
    required String categoryName,
    required String name,
    String? slug,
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
      final now = DateTime.now();
      final trimmedName = name.trim();
      final resolvedCategory = categoryName.trim().isNotEmpty
          ? categoryName.trim()
          : 'Elektronik';
      final resolvedSlug = (slug != null && slug.trim().isNotEmpty)
          ? slug.trim()
          : AppFormatters.toSlug(trimmedName);

      final newProduct = CatalogProductModel(
        id: 'manual_${now.microsecondsSinceEpoch}',
        sourceType: CatalogProductSource.manual,
        categoryId: categoryId,
        categoryName: resolvedCategory,
        name: trimmedName,
        slug: resolvedSlug,
        sku: _cleanNullable(sku),
        description: _cleanNullable(description),
        price: price,
        stock: stock,
        weight: weight,
        imageUrl: _cleanNullable(imageUrl),
        imageBase64: _cleanNullable(imageBase64),
        isActive: isActive,
        createdAt: now.toIso8601String(),
        updatedAt: now.toIso8601String(),
      );

      final updated = <CatalogProductModel>[newProduct, ..._catalogProducts];
      await _ensureCategoryExists(resolvedCategory);
      await _localCatalogService.saveProducts(updated);
      _catalogProducts = updated;
      _hasLoaded = true;
      _successMessage = 'Produk "${newProduct.name}" berhasil ditambahkan.';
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

  // UPDATE CATALOG PRODUCT
  Future<bool> updateCatalogProduct(CatalogProductModel updatedProduct) async {
    _isSubmitting = true;
    _errorMessage = null;
    _successMessage = null;
    notifyListeners();

    try {
      final index = _catalogProducts.indexWhere(
        (item) => item.id == updatedProduct.id,
      );
      if (index == -1) {
        _errorMessage = 'Produk tidak ditemukan.';
        _isSubmitting = false;
        notifyListeners();
        return false;
      }

      final nextList = List<CatalogProductModel>.from(_catalogProducts);
      nextList[index] = updatedProduct.copyWith(
        updatedAt: DateTime.now().toIso8601String(),
      );

      await _ensureCategoryExists(updatedProduct.categoryName);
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

  // DELETE CATALOG PRODUCT
  Future<bool> deleteCatalogProduct(String id) async {
    _isSubmitting = true;
    _errorMessage = null;
    _successMessage = null;
    notifyListeners();

    try {
      final nextList = _catalogProducts.where((item) => item.id != id).toList();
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

  // STORE CATEGORY CRUD
  Future<bool> addStoreCategory({
    required String name,
    String? slug,
    String? description,
    bool isActive = true,
  }) async {
    _errorMessage = null;
    _successMessage = null;

    final trimmedName = name.trim();
    if (trimmedName.isEmpty) {
      _errorMessage = 'Nama kategori wajib diisi.';
      notifyListeners();
      return false;
    }

    final resolvedSlug = (slug != null && slug.trim().isNotEmpty)
        ? slug.trim()
        : AppFormatters.toSlug(trimmedName);

    final candidate = CategoryModel(
      id: 0,
      name: trimmedName,
      slug: resolvedSlug,
      description: description,
    );
    if (!candidate.isRelevantToElectronics) {
      _errorMessage =
          'Kategori harus relevan dengan produk elektronik, aksesoris, atau peralatan rumah.';
      notifyListeners();
      return false;
    }

    final duplicate = _storeCategories.any(
      (c) => c.name.trim().toLowerCase() == trimmedName.toLowerCase(),
    );
    if (duplicate) {
      _errorMessage = 'Kategori "$trimmedName" sudah tersedia.';
      notifyListeners();
      return false;
    }

    _isSubmitting = true;
    notifyListeners();

    try {
      final created = CatalogCategoryModel(
        id: 'cat_${DateTime.now().microsecondsSinceEpoch}',
        name: trimmedName,
        slug: resolvedSlug,
        description: _cleanNullable(description),
        isActive: isActive,
      );
      final nextList = <CatalogCategoryModel>[..._storeCategories, created];
      await _localCatalogService.saveCategories(nextList);
      _storeCategories = nextList;
      _successMessage = 'Kategori "$trimmedName" berhasil ditambahkan.';
      _isSubmitting = false;
      notifyListeners();
      return true;
    } catch (_) {
      _errorMessage = 'Gagal menambahkan kategori.';
      _isSubmitting = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> updateStoreCategory(
    String id, {
    required String name,
    String? slug,
    String? description,
    required bool isActive,
  }) async {
    _errorMessage = null;
    _successMessage = null;

    final index = _storeCategories.indexWhere((c) => c.id == id);
    if (index == -1) {
      _errorMessage = 'Kategori tidak ditemukan.';
      notifyListeners();
      return false;
    }

    final trimmedName = name.trim();
    if (trimmedName.isEmpty) {
      _errorMessage = 'Nama kategori wajib diisi.';
      notifyListeners();
      return false;
    }

    final resolvedSlug = (slug != null && slug.trim().isNotEmpty)
        ? slug.trim()
        : AppFormatters.toSlug(trimmedName);

    final candidate = CategoryModel(
      id: 0,
      name: trimmedName,
      slug: resolvedSlug,
      description: description,
    );
    if (!candidate.isRelevantToElectronics) {
      _errorMessage =
          'Kategori harus relevan dengan produk elektronik, aksesoris, atau peralatan rumah.';
      notifyListeners();
      return false;
    }

    final duplicate = _storeCategories.any(
      (c) =>
          c.id != id &&
          c.name.trim().toLowerCase() == trimmedName.toLowerCase(),
    );
    if (duplicate) {
      _errorMessage = 'Kategori "$trimmedName" sudah digunakan.';
      notifyListeners();
      return false;
    }

    _isSubmitting = true;
    notifyListeners();

    try {
      final oldCategory = _storeCategories[index];
      final updatedCategory = oldCategory.copyWith(
        name: trimmedName,
        slug: resolvedSlug,
        description: _cleanNullable(description),
        clearDescription: _cleanNullable(description) == null,
        isActive: isActive,
      );

      final nextCategories = List<CatalogCategoryModel>.from(_storeCategories);
      nextCategories[index] = updatedCategory;

      // Sinkronkan nama kategori pada produk bila berubah nama
      var productsChanged = false;
      final nextProducts = _catalogProducts.map((product) {
        if (product.categoryName.trim().toLowerCase() ==
                oldCategory.name.trim().toLowerCase() &&
            product.categoryName != trimmedName) {
          productsChanged = true;
          return product.copyWith(categoryName: trimmedName);
        }
        return product;
      }).toList();

      await _localCatalogService.saveCategories(nextCategories);
      if (productsChanged) {
        await _localCatalogService.saveProducts(nextProducts);
        _catalogProducts = nextProducts;
      }

      _storeCategories = nextCategories;
      _successMessage = 'Kategori berhasil diperbarui.';
      _isSubmitting = false;
      notifyListeners();
      return true;
    } catch (_) {
      _errorMessage = 'Gagal memperbarui kategori.';
      _isSubmitting = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> deleteStoreCategory(String id) async {
    _errorMessage = null;
    _successMessage = null;

    final target = _storeCategories.where((c) => c.id == id).firstOrNull;
    if (target == null) {
      _errorMessage = 'Kategori tidak ditemukan.';
      notifyListeners();
      return false;
    }

    final usedCount = productCountInCategory(target.name);
    if (usedCount > 0) {
      _errorMessage =
          'Kategori "${target.name}" masih digunakan oleh $usedCount produk.';
      notifyListeners();
      return false;
    }

    _isSubmitting = true;
    notifyListeners();

    try {
      final nextList = _storeCategories.where((c) => c.id != id).toList();
      await _localCatalogService.saveCategories(nextList);
      _storeCategories = nextList;
      _successMessage = 'Kategori "${target.name}" berhasil dihapus.';
      _isSubmitting = false;
      notifyListeners();
      return true;
    } catch (_) {
      _errorMessage = 'Gagal menghapus kategori.';
      _isSubmitting = false;
      notifyListeners();
      return false;
    }
  }

  // PORTABLE BACKUP EXPORT & IMPORT
  String exportCatalogBackup() {
    return _localCatalogService.buildExportJson(
      products: _catalogProducts,
      categories: _storeCategories,
    );
  }

  Future<bool> importCatalogBackup(String rawBackup) async {
    _errorMessage = null;
    _successMessage = null;

    final parsed = _localCatalogService.parseImportJson(rawBackup);
    if (parsed == null) {
      _errorMessage = 'Format data cadangan tidak valid.';
      notifyListeners();
      return false;
    }

    _isSubmitting = true;
    notifyListeners();

    try {
      final nextProducts = List<CatalogProductModel>.from(_catalogProducts);
      final existingIds = nextProducts.map((p) => p.id).toSet();
      final existingApiIds = nextProducts
          .map((p) => p.apiProductId)
          .whereType<int>()
          .toSet();

      var addedProducts = 0;
      for (final incoming in parsed.products) {
        if (existingIds.contains(incoming.id)) continue;
        if (incoming.apiProductId != null &&
            existingApiIds.contains(incoming.apiProductId)) {
          continue;
        }
        nextProducts.add(incoming);
        existingIds.add(incoming.id);
        if (incoming.apiProductId != null) {
          existingApiIds.add(incoming.apiProductId!);
        }
        addedProducts++;
      }

      final nextCategories = List<CatalogCategoryModel>.from(_storeCategories);
      final existingCategoryNames = nextCategories
          .map((c) => c.name.trim().toLowerCase())
          .toSet();
      for (final incomingCat in parsed.categories) {
        if (existingCategoryNames.add(incomingCat.name.trim().toLowerCase())) {
          nextCategories.add(incomingCat);
        }
      }
      for (final p in nextProducts) {
        final name = p.categoryName.trim();
        if (name.isNotEmpty &&
            existingCategoryNames.add(name.toLowerCase())) {
          nextCategories.add(
            CatalogCategoryModel(
              id: 'cat_${AppFormatters.toSlug(name)}',
              name: name,
              slug: AppFormatters.toSlug(name),
            ),
          );
        }
      }

      await _localCatalogService.saveProducts(nextProducts);
      await _localCatalogService.saveCategories(nextCategories);
      _catalogProducts = nextProducts;
      _storeCategories = nextCategories;
      _hasLoaded = true;
      _successMessage =
          '$addedProducts produk baru berhasil dipulihkan ke daftar toko.';
      _isSubmitting = false;
      notifyListeners();
      return true;
    } catch (_) {
      _errorMessage = 'Gagal memulihkan data cadangan.';
      _isSubmitting = false;
      notifyListeners();
      return false;
    }
  }

  Future<void> _ensureCategoryExists(String categoryName) async {
    final trimmed = categoryName.trim();
    if (trimmed.isEmpty) return;

    final exists = _storeCategories.any(
      (c) => c.name.trim().toLowerCase() == trimmed.toLowerCase(),
    );
    if (exists) return;

    final nextCategories = <CatalogCategoryModel>[
      ..._storeCategories,
      CatalogCategoryModel(
        id: 'cat_${AppFormatters.toSlug(trimmed)}',
        name: trimmed,
        slug: AppFormatters.toSlug(trimmed),
      ),
    ];
    await _localCatalogService.saveCategories(nextCategories);
    _storeCategories = nextCategories;
  }

  static String? _cleanNullable(String? value) {
    if (value == null) return null;
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }
}
