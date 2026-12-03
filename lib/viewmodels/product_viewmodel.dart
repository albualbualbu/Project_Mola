import 'package:flutter/foundation.dart';

import '../core/network/api_exception.dart';
import '../models/pagination_model.dart';
import '../models/product_model.dart';
import '../repositories/product_repository.dart';

// PRODUCT VIEWMODEL
class ProductViewModel extends ChangeNotifier {
  ProductViewModel({required this._productRepository});

  final ProductRepository _productRepository;

  List<ProductModel> _products = <ProductModel>[];
  ProductModel? _selectedProduct;
  PaginationModel? _pagination;

  String _searchKeyword = '';
  int? _selectedCategoryId;
  double? _minPrice;
  double? _maxPrice;

  bool _isLoading = false;
  bool _isLoadingMore = false;
  bool _isDetailLoading = false;
  bool _isSubmitting = false;
  String? _errorMessage;
  String? _detailErrorMessage;
  String? _successMessage;

  List<ProductModel> get products => _products;
  List<ProductModel> get electronicProducts => _products.where((product) {
    final category = product.category;
    if (category == null) return true;
    return category.isRelevantToElectronics;
  }).toList();
  ProductModel? get selectedProduct => _selectedProduct;
  PaginationModel? get pagination => _pagination;

  String get searchKeyword => _searchKeyword;
  int? get selectedCategoryId => _selectedCategoryId;
  double? get minPrice => _minPrice;
  double? get maxPrice => _maxPrice;

  bool get isLoading => _isLoading;
  bool get isLoadingMore => _isLoadingMore;
  bool get isDetailLoading => _isDetailLoading;
  bool get isSubmitting => _isSubmitting;
  String? get errorMessage => _errorMessage;
  String? get detailErrorMessage => _detailErrorMessage;
  String? get successMessage => _successMessage;
  bool get hasNextPage => _pagination?.hasNextPage ?? false;

  void clearMessages() {
    if (_errorMessage == null && _successMessage == null) return;
    _errorMessage = null;
    _successMessage = null;
    notifyListeners();
  }

  // FETCH PRODUCTS
  Future<void> fetchProducts({bool fetchAllPages = false}) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final firstPage = await _requestByActiveFilter(page: 1);
      final collected = <ProductModel>[...firstPage.products];
      var latestPagination = firstPage.pagination;

      if (fetchAllPages && latestPagination != null) {
        var page = 1;
        const maxPagesSafety = 10;
        while (latestPagination!.hasNextPage && page < maxPagesSafety) {
          page++;
          final nextPage = await _requestByActiveFilter(page: page);
          collected.addAll(nextPage.products);
          latestPagination = nextPage.pagination;
          if (latestPagination == null) break;
        }
      }

      _products = collected;
      _pagination = latestPagination;
    } on ApiException catch (error) {
      _errorMessage = error.message;
    } catch (_) {
      _errorMessage = 'Gagal mengambil daftar produk.';
    }

    _isLoading = false;
    notifyListeners();
  }

  // PAGINATION
  Future<void> loadMoreProducts() async {
    if (_isLoadingMore || !hasNextPage) return;

    _isLoadingMore = true;
    notifyListeners();

    try {
      final nextPage = (_pagination?.currentPage ?? 1) + 1;
      final result = await _requestByActiveFilter(page: nextPage);
      _products = <ProductModel>[..._products, ...result.products];
      _pagination = result.pagination;
    } on ApiException catch (error) {
      _errorMessage = error.message;
    } catch (_) {
      _errorMessage = 'Gagal memuat produk berikutnya.';
    }

    _isLoadingMore = false;
    notifyListeners();
  }

  // SEARCH & CATEGORY FILTER
  Future<void> applyFilters({
    String? search,
    int? categoryId,
    bool clearCategory = false,
    double? minPrice,
    double? maxPrice,
    bool clearPriceFilter = false,
  }) async {
    if (search != null) {
      _searchKeyword = search.trim();
    }
    if (clearCategory) {
      _selectedCategoryId = null;
    } else if (categoryId != null) {
      _selectedCategoryId = categoryId;
    }
    if (clearPriceFilter) {
      _minPrice = null;
      _maxPrice = null;
    } else {
      if (minPrice != null) _minPrice = minPrice;
      if (maxPrice != null) _maxPrice = maxPrice;
    }

    await fetchProducts();
  }

  Future<void> resetFilters({bool fetchAllPages = false}) async {
    _searchKeyword = '';
    _selectedCategoryId = null;
    _minPrice = null;
    _maxPrice = null;
    await fetchProducts(fetchAllPages: fetchAllPages);
  }

  // PRODUCT DETAIL
  Future<void> fetchProductDetail(
    int id, {
    ProductModel? initialProduct,
  }) async {
    _selectedProduct = initialProduct;
    _isDetailLoading = true;
    _detailErrorMessage = null;
    notifyListeners();

    try {
      _selectedProduct = await _productRepository.getProductDetail(id);
    } on ApiException catch (error) {
      _detailErrorMessage = error.message;
    } catch (_) {
      _detailErrorMessage = 'Gagal mengambil detail produk.';
    }

    _isDetailLoading = false;
    notifyListeners();
  }

  // PRODUCT MANAGEMENT (CREATE, UPDATE, DELETE)
  Future<bool> createProduct({
    required int categoryId,
    required String name,
    required String slug,
    String? sku,
    String? description,
    required double price,
    required int stock,
    double? weight,
    bool isActive = true,
    List<int>? imageBytes,
    String? imageFilename,
  }) async {
    _isSubmitting = true;
    _errorMessage = null;
    _successMessage = null;
    notifyListeners();

    try {
      final message = await _productRepository.createProduct(
        categoryId: categoryId,
        name: name.trim(),
        slug: slug.trim(),
        sku: sku,
        description: description,
        price: price,
        stock: stock,
        weight: weight,
        isActive: isActive,
        imageBytes: imageBytes,
        imageFilename: imageFilename,
      );
      await fetchProducts();
      _successMessage = message;
      _isSubmitting = false;
      notifyListeners();
      return true;
    } on ApiException catch (error) {
      _errorMessage = error.message;
    } catch (_) {
      _errorMessage = 'Terjadi kesalahan saat menambahkan produk.';
    }

    _isSubmitting = false;
    notifyListeners();
    return false;
  }

  Future<bool> updateProduct(
    int id, {
    int? categoryId,
    required String name,
    String? slug,
    String? sku,
    String? description,
    required double price,
    required int stock,
    double? weight,
    required bool isActive,
    List<int>? imageBytes,
    String? imageFilename,
  }) async {
    _isSubmitting = true;
    _errorMessage = null;
    _successMessage = null;
    notifyListeners();

    try {
      final message = await _productRepository.updateProduct(
        id,
        categoryId: categoryId,
        name: name.trim(),
        slug: slug,
        sku: sku,
        description: description,
        price: price,
        stock: stock,
        weight: weight,
        isActive: isActive,
        imageBytes: imageBytes,
        imageFilename: imageFilename,
      );
      await fetchProducts();
      _successMessage = message;
      _isSubmitting = false;
      notifyListeners();
      return true;
    } on ApiException catch (error) {
      _errorMessage = error.message;
    } catch (_) {
      _errorMessage = 'Terjadi kesalahan saat memperbarui produk.';
    }

    _isSubmitting = false;
    notifyListeners();
    return false;
  }

  Future<bool> deleteProduct(int id) async {
    _isSubmitting = true;
    _errorMessage = null;
    _successMessage = null;
    notifyListeners();

    try {
      final message = await _productRepository.deleteProduct(id);
      await fetchProducts();
      _successMessage = message;
      _isSubmitting = false;
      notifyListeners();
      return true;
    } on ApiException catch (error) {
      _errorMessage = error.message;
    } catch (_) {
      _errorMessage = 'Terjadi kesalahan saat menghapus produk.';
    }

    _isSubmitting = false;
    notifyListeners();
    return false;
  }

  Future<ProductListResult> _requestByActiveFilter({required int page}) {
    final hasPriceFilter = _minPrice != null || _maxPrice != null;
    final hasKeyword = _searchKeyword.isNotEmpty;
    final hasCategory = _selectedCategoryId != null;

    if (hasKeyword) {
      return _productRepository.searchProducts(
        keyword: _searchKeyword,
        categoryId: _selectedCategoryId,
        minPrice: _minPrice,
        maxPrice: _maxPrice,
        page: page,
      );
    }

    if (hasPriceFilter) {
      return _productRepository.getProducts(
        categoryId: _selectedCategoryId,
        minPrice: _minPrice,
        maxPrice: _maxPrice,
        page: page,
      );
    }

    if (hasCategory) {
      return _productRepository.getProductsByCategory(
        categoryId: _selectedCategoryId!,
        page: page,
      );
    }

    return _productRepository.getProducts(page: page);
  }
}
