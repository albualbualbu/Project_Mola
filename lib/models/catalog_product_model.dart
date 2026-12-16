import 'product_model.dart';
import 'user_model.dart';

// CATALOG PRODUCT SOURCE TYPE
enum CatalogProductSource {
  apiImport,
  manual;

  String get label {
    switch (this) {
      case CatalogProductSource.apiImport:
        return 'Dari API';
      case CatalogProductSource.manual:
        return 'Manual';
    }
  }

  static CatalogProductSource fromString(String? value) {
    if (value == 'apiImport' || value == 'api_import') {
      return CatalogProductSource.apiImport;
    }
    return CatalogProductSource.manual;
  }
}

// INDEPENDENT CATALOG PRODUCT MODEL
class CatalogProductModel {
  const CatalogProductModel({
    required this.id,
    required this.sourceType,
    this.apiProductId,
    this.categoryId,
    required this.categoryName,
    required this.name,
    required this.slug,
    this.sku,
    this.description,
    required this.price,
    required this.stock,
    this.weight,
    this.imageUrl,
    this.imageBase64,
    this.isActive = true,
    required this.createdAt,
    required this.updatedAt,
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

  bool get isImportedFromApi =>
      sourceType == CatalogProductSource.apiImport && apiProductId != null;

  String? get resolvedImageUrl => UserModel.resolveStorageUrl(imageUrl);

  // CREATE SNAPSHOT FROM LECTURER API PRODUCT
  factory CatalogProductModel.fromApiProduct(ProductModel apiProduct) {
    final now = DateTime.now().toIso8601String();
    return CatalogProductModel(
      id: 'api_${apiProduct.id}',
      sourceType: CatalogProductSource.apiImport,
      apiProductId: apiProduct.id,
      categoryId: apiProduct.category?.id,
      categoryName: apiProduct.category?.name ?? 'Elektronik',
      name: apiProduct.name,
      slug: apiProduct.slug,
      sku: apiProduct.sku,
      description: apiProduct.description,
      price: apiProduct.price,
      stock: apiProduct.stock,
      weight: apiProduct.weight,
      imageUrl: apiProduct.resolvedImageUrl,
      isActive: apiProduct.isActive,
      createdAt: now,
      updatedAt: now,
    );
  }

  CatalogProductModel copyWith({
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
    String? updatedAt,
  }) {
    return CatalogProductModel(
      id: id,
      sourceType: sourceType,
      apiProductId: apiProductId,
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
      createdAt: createdAt,
      updatedAt: updatedAt ?? DateTime.now().toIso8601String(),
    );
  }

  // JSON SERIALIZATION
  Map<String, dynamic> toJson() {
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
      'image_base64': imageBase64,
      'is_active': isActive,
      'created_at': createdAt,
      'updated_at': updatedAt,
    };
  }

  factory CatalogProductModel.fromJson(Map<String, dynamic> json) {
    return CatalogProductModel(
      id: json['id']?.toString() ?? '',
      sourceType: CatalogProductSource.fromString(
        json['source_type']?.toString(),
      ),
      apiProductId: json['api_product_id'] is int
          ? json['api_product_id'] as int
          : int.tryParse(json['api_product_id']?.toString() ?? ''),
      categoryId: json['category_id'] is int
          ? json['category_id'] as int
          : int.tryParse(json['category_id']?.toString() ?? ''),
      categoryName: json['category_name']?.toString() ?? 'Elektronik',
      name: json['name']?.toString() ?? '',
      slug: json['slug']?.toString() ?? '',
      sku: _readNullableString(json['sku']),
      description: _readNullableString(json['description']),
      price: _parseDouble(json['price']) ?? 0,
      stock: _parseInt(json['stock'], fallback: 0),
      weight: _parseDouble(json['weight']),
      imageUrl: _readNullableString(json['image_url']),
      imageBase64: _readNullableString(json['image_base64']),
      isActive: json['is_active'] is bool ? json['is_active'] as bool : true,
      createdAt:
          _readNullableString(json['created_at']) ??
          DateTime.now().toIso8601String(),
      updatedAt:
          _readNullableString(json['updated_at']) ??
          DateTime.now().toIso8601String(),
    );
  }

  static String? _readNullableString(dynamic value) {
    if (value == null) return null;
    final text = value.toString().trim();
    return text.isEmpty ? null : text;
  }

  static int _parseInt(dynamic value, {required int fallback}) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? fallback;
  }

  static double? _parseDouble(dynamic value) {
    if (value == null) return null;
    if (value is double) return value;
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString());
  }
}
