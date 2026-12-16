import '../core/utils/formatters.dart';
import 'product_model.dart';
import 'user_model.dart';

// CATALOG PRODUCT SOURCE
enum CatalogProductSource { apiImport, manual }

// STORE CATALOG PRODUCT MODEL
class CatalogProductModel {
  const CatalogProductModel({
    required this.id,
    required this.sourceType,
    required this.categoryName,
    required this.name,
    required this.slug,
    required this.price,
    required this.stock,
    required this.createdAt,
    required this.updatedAt,
    this.apiProductId,
    this.categoryId,
    this.sku,
    this.description,
    this.weight,
    this.imageUrl,
    this.imageBase64,
    this.isActive = true,
  });

  final String id;
  final CatalogProductSource sourceType;
  final int? apiProductId;
  final int? categoryId;
  final String categoryName;
  final String name;
  final String slug;
  final String? sku;
  final String? description;
  final double price;
  final int stock;
  final double? weight;
  final String? imageUrl;
  final String? imageBase64;
  final bool isActive;
  final String createdAt;
  final String updatedAt;

  bool get isImportedFromApi => sourceType == CatalogProductSource.apiImport;

  String? get resolvedImageUrl => UserModel.resolveStorageUrl(imageUrl);

  // FACTORY FROM SUPPLIER PRODUCT
  factory CatalogProductModel.fromApiProduct(
    ProductModel product, {
    String? id,
  }) {
    final now = DateTime.now().toIso8601String();
    return CatalogProductModel(
      id: id ?? 'api_${product.id}',
      sourceType: CatalogProductSource.apiImport,
      apiProductId: product.id,
      categoryId: product.category?.id,
      categoryName: (product.category?.name.trim().isNotEmpty ?? false)
          ? product.category!.name.trim()
          : 'Elektronik',
      name: product.name,
      slug: product.slug.trim().isNotEmpty
          ? product.slug
          : AppFormatters.toSlug(product.name),
      sku: product.sku,
      description: product.description,
      price: product.price,
      stock: product.stock,
      weight: product.weight,
      imageUrl: product.resolvedImageUrl,
      isActive: product.isActive,
      createdAt: now,
      updatedAt: now,
    );
  }

  CatalogProductModel copyWith({
    String? id,
    CatalogProductSource? sourceType,
    int? apiProductId,
    int? categoryId,
    String? categoryName,
    String? name,
    String? slug,
    String? sku,
    bool clearSku = false,
    String? description,
    bool clearDescription = false,
    double? price,
    int? stock,
    double? weight,
    bool clearWeight = false,
    String? imageUrl,
    bool clearImageUrl = false,
    String? imageBase64,
    bool clearImageBase64 = false,
    bool? isActive,
    String? createdAt,
    String? updatedAt,
  }) {
    return CatalogProductModel(
      id: id ?? this.id,
      sourceType: sourceType ?? this.sourceType,
      apiProductId: apiProductId ?? this.apiProductId,
      categoryId: categoryId ?? this.categoryId,
      categoryName: categoryName ?? this.categoryName,
      name: name ?? this.name,
      slug: slug ?? this.slug,
      sku: clearSku ? null : (sku ?? this.sku),
      description: clearDescription ? null : (description ?? this.description),
      price: price ?? this.price,
      stock: stock ?? this.stock,
      weight: clearWeight ? null : (weight ?? this.weight),
      imageUrl: clearImageUrl ? null : (imageUrl ?? this.imageUrl),
      imageBase64: clearImageBase64 ? null : (imageBase64 ?? this.imageBase64),
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  // JSON SERIALIZATION
  Map<String, dynamic> toJson({bool includeImageBase64 = true}) {
    return <String, dynamic>{
      'id': id,
      'source_type': sourceType.name,
      'api_product_id': apiProductId,
      'category_id': categoryId,
      'category_name': categoryName,
      'name': name,
      'slug': slug,
      'sku': sku,
      'description': description,
      'price': price,
      'stock': stock,
      'weight': weight,
      'image_url': imageUrl,
      if (includeImageBase64) 'image_base64': imageBase64,
      'is_active': isActive,
      'created_at': createdAt,
      'updated_at': updatedAt,
    };
  }

  factory CatalogProductModel.fromJson(Map<String, dynamic> json) {
    final rawSource = json['source_type']?.toString();
    final sourceType = rawSource == CatalogProductSource.apiImport.name
        ? CatalogProductSource.apiImport
        : CatalogProductSource.manual;

    final now = DateTime.now().toIso8601String();
    final name = json['name']?.toString() ?? '';

    return CatalogProductModel(
      id: json['id']?.toString() ?? '',
      sourceType: sourceType,
      apiProductId: _parseNullableInt(json['api_product_id']),
      categoryId: _parseNullableInt(json['category_id']),
      categoryName: _readNullableString(json['category_name']) ?? 'Elektronik',
      name: name,
      slug: _readNullableString(json['slug']) ?? AppFormatters.toSlug(name),
      sku: _readNullableString(json['sku']),
      description: _readNullableString(json['description']),
      price: _parseDouble(json['price']) ?? 0,
      stock: _parseInt(json['stock'], fallback: 0),
      weight: _parseDouble(json['weight']),
      imageUrl: _readNullableString(json['image_url']),
      imageBase64: _readNullableString(json['image_base64']),
      isActive: _parseBool(json['is_active'], fallback: true),
      createdAt: _readNullableString(json['created_at']) ?? now,
      updatedAt: _readNullableString(json['updated_at']) ?? now,
    );
  }

  static int _parseInt(dynamic value, {required int fallback}) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? fallback;
  }

  static int? _parseNullableInt(dynamic value) {
    if (value == null) return null;
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value.toString());
  }

  static double? _parseDouble(dynamic value) {
    if (value == null) return null;
    if (value is double) return value;
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString());
  }

  static String? _readNullableString(dynamic value) {
    if (value == null) return null;
    final text = value.toString().trim();
    return text.isEmpty ? null : text;
  }

  static bool _parseBool(dynamic value, {required bool fallback}) {
    if (value is bool) return value;
    if (value is int) return value == 1;
    if (value is String) {
      final lower = value.toLowerCase();
      if (lower == 'true' || lower == '1') return true;
      if (lower == 'false' || lower == '0') return false;
    }
    return fallback;
  }
}
