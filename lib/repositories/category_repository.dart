import 'package:dio/dio.dart';

import '../core/constants/api_constants.dart';
import '../core/network/api_client.dart';
import '../core/network/api_exception.dart';
import '../models/category_model.dart';
import '../models/pagination_model.dart';

// CATEGORY RESPONSE MODEL
class CategoryListResult {
  const CategoryListResult({required this.categories, this.pagination});

  final List<CategoryModel> categories;
  final PaginationModel? pagination;
}

// CATEGORY MANAGEMENT REPOSITORY
class CategoryRepository {
  CategoryRepository({required this._apiClient});

  final ApiClient _apiClient;

  // FETCH CATEGORIES
  Future<CategoryListResult> getCategories({int page = 1}) async {
    try {
      final response = await _apiClient.dio.get<dynamic>(
        ApiConstants.categoriesEndpoint,
        queryParameters: <String, dynamic>{'page': page},
      );
      final body = _validateBody(
        response,
        fallbackError: 'Gagal mengambil daftar kategori.',
      );

      final rawList = body['data'];
      final categories = rawList is List
          ? rawList
                .whereType<Map<String, dynamic>>()
                .map(CategoryModel.fromJson)
                .toList()
          : <CategoryModel>[];

      final rawPagination = body['pagination'];
      final pagination = rawPagination is Map<String, dynamic>
          ? PaginationModel.fromJson(rawPagination)
          : null;

      return CategoryListResult(categories: categories, pagination: pagination);
    } on DioException catch (error) {
      throw ApiException.fromDioException(error);
    }
  }

  // FETCH CATEGORY DETAIL
  Future<CategoryModel> getCategoryDetail(int id) async {
    try {
      final response = await _apiClient.dio.get<dynamic>(
        ApiConstants.categoryDetailEndpoint(id),
      );
      final body = _validateBody(
        response,
        fallbackError: 'Gagal mengambil detail kategori.',
      );

      final data = body['data'];
      if (data is! Map<String, dynamic>) {
        throw const ApiException(
          message: 'Format detail kategori dari server tidak sesuai.',
          type: ApiErrorType.server,
        );
      }
      return CategoryModel.fromJson(data);
    } on DioException catch (error) {
      throw ApiException.fromDioException(error);
    }
  }

  // CREATE CATEGORY
  Future<String> createCategory({
    required String name,
    required String slug,
    String? description,
    bool isActive = true,
  }) async {
    try {
      final response = await _apiClient.dio.post<dynamic>(
        ApiConstants.categoriesEndpoint,
        data: <String, dynamic>{
          'name': name,
          'slug': slug,
          if (description != null && description.trim().isNotEmpty)
            'description': description.trim(),
          'is_active': isActive,
        },
      );
      final body = _validateBody(
        response,
        fallbackError: 'Gagal menambahkan kategori.',
      );
      return body['message']?.toString() ?? 'Kategori berhasil ditambahkan.';
    } on DioException catch (error) {
      throw ApiException.fromDioException(error);
    }
  }

  // UPDATE CATEGORY
  Future<String> updateCategory(
    int id, {
    required String name,
    required String slug,
    String? description,
    bool isActive = true,
  }) async {
    try {
      final response = await _apiClient.dio.put<dynamic>(
        ApiConstants.categoryDetailEndpoint(id),
        data: <String, dynamic>{
          'name': name,
          'slug': slug,
          if (description != null && description.trim().isNotEmpty)
            'description': description.trim(),
          'is_active': isActive,
        },
      );
      final body = _validateBody(
        response,
        fallbackError: 'Gagal memperbarui kategori.',
      );
      return body['message']?.toString() ?? 'Kategori berhasil diperbarui.';
    } on DioException catch (error) {
      throw ApiException.fromDioException(error);
    }
  }

  // DELETE CATEGORY
  Future<String> deleteCategory(int id) async {
    try {
      final response = await _apiClient.dio.delete<dynamic>(
        ApiConstants.categoryDetailEndpoint(id),
      );
      final body = _validateBody(
        response,
        fallbackError: 'Gagal menghapus kategori.',
      );
      return body['message']?.toString() ?? 'Kategori berhasil dihapus.';
    } on DioException catch (error) {
      throw ApiException.fromDioException(error);
    }
  }

  // RESPONSE VALIDATION
  Map<String, dynamic> _validateBody(
    Response<dynamic> response, {
    required String fallbackError,
  }) {
    final body = response.data;
    if (body is! Map<String, dynamic>) {
      throw const ApiException(
        message: 'Format response kategori dari server tidak valid.',
        type: ApiErrorType.server,
      );
    }
    if (body.containsKey('success') && body['success'] == false) {
      throw ApiException(
        message: body['message']?.toString() ?? fallbackError,
        type: ApiErrorType.validation,
        statusCode: response.statusCode,
      );
    }
    return body;
  }
}
