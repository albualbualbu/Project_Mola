import 'package:flutter/foundation.dart';

import '../core/network/api_exception.dart';
import '../models/category_model.dart';
import '../models/pagination_model.dart';
import '../repositories/category_repository.dart';

// CATEGORY VIEWMODEL
class CategoryViewModel extends ChangeNotifier {
  CategoryViewModel({required this._categoryRepository});

  final CategoryRepository _categoryRepository;

  List<CategoryModel> _categories = <CategoryModel>[];
  PaginationModel? _pagination;
  bool _isLoading = false;
  bool _isLoadingMore = false;
  bool _isSubmitting = false;
  String? _errorMessage;
  String? _successMessage;

  List<CategoryModel> get categories => _categories;
  List<CategoryModel> get electronicCategories => _categories
      .where((category) => category.isRelevantToElectronics)
      .toList();
  PaginationModel? get pagination => _pagination;
  bool get isLoading => _isLoading;
  bool get isLoadingMore => _isLoadingMore;
  bool get isSubmitting => _isSubmitting;
  String? get errorMessage => _errorMessage;
  String? get successMessage => _successMessage;
  bool get hasNextPage => _pagination?.hasNextPage ?? false;

  void clearMessages() {
    if (_errorMessage == null && _successMessage == null) return;
    _errorMessage = null;
    _successMessage = null;
    notifyListeners();
  }

  // FETCH CATEGORIES
  Future<void> fetchCategories({bool fetchAllPages = false}) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final firstPage = await _categoryRepository.getCategories(page: 1);
      final collected = <CategoryModel>[...firstPage.categories];
      var latestPagination = firstPage.pagination;

      if (fetchAllPages && latestPagination != null) {
        var page = 1;
        const maxPagesSafety = 10;
        while (latestPagination!.hasNextPage && page < maxPagesSafety) {
          page++;
          final nextResult = await _categoryRepository.getCategories(
            page: page,
          );
          collected.addAll(nextResult.categories);
          latestPagination = nextResult.pagination;
          if (latestPagination == null) break;
        }
      }

      _categories = collected;
      _pagination = latestPagination;
    } on ApiException catch (error) {
      _errorMessage = error.message;
    } catch (_) {
      _errorMessage = 'Gagal mengambil daftar kategori.';
    }

    _isLoading = false;
    notifyListeners();
  }

  // PAGINATION
  Future<void> loadMoreCategories() async {
    if (_isLoadingMore || !hasNextPage) return;

    _isLoadingMore = true;
    notifyListeners();

    try {
      final nextPage = (_pagination?.currentPage ?? 1) + 1;
      final result = await _categoryRepository.getCategories(page: nextPage);
      _categories = <CategoryModel>[..._categories, ...result.categories];
      _pagination = result.pagination;
    } on ApiException catch (error) {
      _errorMessage = error.message;
    } catch (_) {
      _errorMessage = 'Gagal memuat kategori tambahan.';
    }

    _isLoadingMore = false;
    notifyListeners();
  }

  // CATEGORY DETAIL
  Future<CategoryModel?> fetchCategoryDetail(int id) async {
    try {
      return await _categoryRepository.getCategoryDetail(id);
    } on ApiException catch (error) {
      _errorMessage = error.message;
      notifyListeners();
      return null;
    } catch (_) {
      _errorMessage = 'Gagal mengambil detail kategori.';
      notifyListeners();
      return null;
    }
  }

  // CATEGORY MANAGEMENT (CREATE, UPDATE, DELETE)
  Future<bool> createCategory({
    required String name,
    required String slug,
    String? description,
    bool isActive = true,
  }) async {
    _isSubmitting = true;
    _errorMessage = null;
    _successMessage = null;
    notifyListeners();

    try {
      final message = await _categoryRepository.createCategory(
        name: name.trim(),
        slug: slug.trim(),
        description: description,
        isActive: isActive,
      );
      await fetchCategories();
      _successMessage = message;
      _isSubmitting = false;
      notifyListeners();
      return true;
    } on ApiException catch (error) {
      _errorMessage = error.message;
    } catch (_) {
      _errorMessage = 'Terjadi kesalahan saat menambahkan kategori.';
    }

    _isSubmitting = false;
    notifyListeners();
    return false;
  }

  Future<bool> updateCategory(
    int id, {
    required String name,
    required String slug,
    String? description,
    bool isActive = true,
  }) async {
    _isSubmitting = true;
    _errorMessage = null;
    _successMessage = null;
    notifyListeners();

    try {
      final message = await _categoryRepository.updateCategory(
        id,
        name: name.trim(),
        slug: slug.trim(),
        description: description,
        isActive: isActive,
      );
      await fetchCategories();
      _successMessage = message;
      _isSubmitting = false;
      notifyListeners();
      return true;
    } on ApiException catch (error) {
      _errorMessage = error.message;
    } catch (_) {
      _errorMessage = 'Terjadi kesalahan saat memperbarui kategori.';
    }

    _isSubmitting = false;
    notifyListeners();
    return false;
  }

  Future<bool> deleteCategory(int id) async {
    _isSubmitting = true;
    _errorMessage = null;
    _successMessage = null;
    notifyListeners();

    try {
      final message = await _categoryRepository.deleteCategory(id);
      await fetchCategories();
      _successMessage = message;
      _isSubmitting = false;
      notifyListeners();
      return true;
    } on ApiException catch (error) {
      _errorMessage = error.message;
    } catch (_) {
      _errorMessage = 'Terjadi kesalahan saat menghapus kategori.';
    }

    _isSubmitting = false;
    notifyListeners();
    return false;
  }
}
