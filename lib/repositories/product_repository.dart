import 'package:dio/dio.dart';

import '../core/constants/api_constants.dart';
import '../core/network/api_client.dart';
import '../core/network/api_exception.dart';
import '../models/pagination_model.dart';
import '../models/product_model.dart';

// PRODUCT RESPONSE MODEL
class ProductListResult {
  const ProductListResult({required this.products, this.pagination});

  final List<ProductModel> products;
  final PaginationModel? pagination;
}

// PRODUCT MANAGEMENT REPOSITORY
class ProductRepository {
  ProductRepository({required this._apiClient});

  final ApiClient _apiClient;

  // FETCH PRODUCTS
  Future<ProductListResult> getProducts({
    String? search,
    int? categoryId,
    double? minPrice,
    double? maxPrice,
    int page = 1,
  }) async {
    try {
      final query = <String, dynamic>{
        'page': page,
        if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
        'category_id': ?categoryId,
        'min_price': ?minPrice,
        'max_price': ?maxPrice,
      };

      final response = await _apiClient.dio.get<dynamic>(
        ApiConstants.productsEndpoint,
        queryParameters: query,
      );
      return _parseProductList(
        response,
        fallbackError: 'Gagal mengambil daftar produk.',
      );
    } on DioException catch (error) {
      throw ApiException.fromDioException(error);
    }
  }

  // SEARCH PRODUCTS
  Future<ProductListResult> searchProducts({
    required String keyword,
    int? categoryId,
    double? minPrice,
    double? maxPrice,
    int page = 1,
  }) async {
    try {
      final response = await _apiClient.dio.get<dynamic>(
        ApiConstants.productSearchEndpoint,
        queryParameters: <String, dynamic>{
          'keyword': keyword.trim(),
          'category_id': ?categoryId,
          'min_price': ?minPrice,
          'max_price': ?maxPrice,
          'page': page,
        },
      );
      return _parseProductList(
        response,
        fallbackError: 'Gagal mencari produk.',
      );
    } on DioException catch (error) {
      throw ApiException.fromDioException(error);
    }
  }

  // FETCH PRODUCTS BY CATEGORY
  Future<ProductListResult> getProductsByCategory({
    required int categoryId,
    int page = 1,
  }) async {
    try {
      final response = await _apiClient.dio.get<dynamic>(
        ApiConstants.productsByCategoryEndpoint(categoryId),
        queryParameters: <String, dynamic>{'page': page},
      );
      return _parseProductList(
        response,
        fallbackError: 'Gagal mengambil produk berdasarkan kategori.',
      );
    } on DioException catch (error) {
      throw ApiException.fromDioException(error);
    }
  }

  // FETCH PRODUCT DETAIL
  Future<ProductModel> getProductDetail(int id) async {
    try {
      final response = await _apiClient.dio.get<dynamic>(
        ApiConstants.productDetailEndpoint(id),
      );
      final body = _validateBody(
        response,
        fallbackError: 'Gagal mengambil detail produk.',
      );

      final data = body['data'];
      if (data is! Map<String, dynamic>) {
        throw const ApiException(
          message: 'Format detail produk dari server tidak sesuai.',
          type: ApiErrorType.server,
        );
      }

      return ProductModel.fromJson(data);
    } on DioException catch (error) {
      throw ApiException.fromDioException(error);
    }
  }

  // CREATE PRODUCT
  Future<String> createProduct({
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
    try {
      final dynamic requestData;
      if (imageBytes != null && imageFilename != null) {
        requestData = FormData.fromMap(<String, dynamic>{
          'category_id': categoryId,
          'name': name,
          'slug': slug,
          if (sku != null && sku.trim().isNotEmpty) 'sku': sku.trim(),
          if (description != null && description.trim().isNotEmpty)
            'description': description.trim(),
          'price': price,
          'stock': stock,
          'weight': ?weight,
          'is_active': isActive ? 1 : 0,
          'image': MultipartFile.fromBytes(imageBytes, filename: imageFilename),
        });
      } else {
        requestData = <String, dynamic>{
          'category_id': categoryId,
          'name': name,
          'slug': slug,
          if (sku != null && sku.trim().isNotEmpty) 'sku': sku.trim(),
          if (description != null && description.trim().isNotEmpty)
            'description': description.trim(),
          'price': price,
          'stock': stock,
          'weight': ?weight,
          'is_active': isActive,
        };
      }

      final response = await _apiClient.dio.post<dynamic>(
        ApiConstants.productsEndpoint,
        data: requestData,
      );
      final body = _validateBody(
        response,
        fallbackError: 'Gagal menambahkan produk.',
      );

      if (imageBytes != null && imageFilename != null) {
        final data = body['data'];
        final savedProduct = data is Map<String, dynamic>
            ? ProductModel.fromJson(data)
            : null;
        if (savedProduct != null && savedProduct.resolvedImageUrl == null) {
          throw const ApiException(
            message: 'Produk tersimpan, tetapi URL gambar tidak ditemukan pada respons server.',
            type: ApiErrorType.server,
          );
        }
      }

      return body['message']?.toString() ?? 'Produk berhasil ditambahkan.';
    } on DioException catch (error) {
      throw ApiException.fromDioException(error);
    }
  }

  // UPDATE PRODUCT
  Future<String> updateProduct(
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
    try {
      final Response<dynamic> response;
      if (imageBytes != null && imageFilename != null) {
        final formData = FormData.fromMap(<String, dynamic>{
          '_method': 'PUT',
          'category_id': ?categoryId,
          'name': name,
          if (slug != null && slug.trim().isNotEmpty) 'slug': slug.trim(),
          if (sku != null && sku.trim().isNotEmpty) 'sku': sku.trim(),
          if (description != null && description.trim().isNotEmpty)
            'description': description.trim(),
          'price': price,
          'stock': stock,
          'weight': ?weight,
          'is_active': isActive ? 1 : 0,
          'image': MultipartFile.fromBytes(imageBytes, filename: imageFilename),
        });

        response = await _apiClient.dio.post<dynamic>(
          ApiConstants.productDetailEndpoint(id),
          data: formData,
        );
      } else {
        final jsonBody = <String, dynamic>{
          'category_id': ?categoryId,
          'name': name,
          if (slug != null && slug.trim().isNotEmpty) 'slug': slug.trim(),
          if (sku != null && sku.trim().isNotEmpty) 'sku': sku.trim(),
          if (description != null && description.trim().isNotEmpty)
            'description': description.trim(),
          'price': price,
          'stock': stock,
          'weight': ?weight,
          'is_active': isActive,
        };

        response = await _apiClient.dio.put<dynamic>(
          ApiConstants.productDetailEndpoint(id),
          data: jsonBody,
        );
      }

      final body = _validateBody(
        response,
        fallbackError: 'Gagal memperbarui produk.',
      );

      if (imageBytes != null && imageFilename != null) {
        final data = body['data'];
        final updatedProduct = data is Map<String, dynamic>
            ? ProductModel.fromJson(data)
            : null;
        if (updatedProduct != null && updatedProduct.resolvedImageUrl == null) {
          throw const ApiException(
            message: 'Produk diperbarui, tetapi URL gambar baru tidak ditemukan pada respons server.',
            type: ApiErrorType.server,
          );
        }
      }

      return body['message']?.toString() ?? 'Produk berhasil diperbarui.';
    } on DioException catch (error) {
      throw ApiException.fromDioException(error);
    }
  }

  // DELETE PRODUCT
  Future<String> deleteProduct(int id) async {
    try {
      final response = await _apiClient.dio.delete<dynamic>(
        ApiConstants.productDetailEndpoint(id),
      );
      final body = _validateBody(
        response,
        fallbackError: 'Gagal menghapus produk.',
      );
      return body['message']?.toString() ?? 'Produk berhasil dihapus.';
    } on DioException catch (error) {
      throw ApiException.fromDioException(error);
    }
  }

  // RESPONSE PARSING & VALIDATION
  ProductListResult _parseProductList(
    Response<dynamic> response, {
    required String fallbackError,
  }) {
    final body = _validateBody(response, fallbackError: fallbackError);

    final rawList = body['data'];
    final products = rawList is List
        ? rawList
              .whereType<Map<String, dynamic>>()
              .map(ProductModel.fromJson)
              .toList()
        : <ProductModel>[];

    final rawPagination = body['pagination'];
    final pagination = rawPagination is Map<String, dynamic>
        ? PaginationModel.fromJson(rawPagination)
        : null;

    return ProductListResult(products: products, pagination: pagination);
  }

  Map<String, dynamic> _validateBody(
    Response<dynamic> response, {
    required String fallbackError,
  }) {
    final body = response.data;
    if (body is! Map<String, dynamic>) {
      throw const ApiException(
        message: 'Format response produk dari server tidak valid.',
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
