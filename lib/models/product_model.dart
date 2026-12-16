import 'category_model.dart';
import 'user_model.dart';

// PRODUCT MODEL
class ProductModel {
  const ProductModel({
    required this.id,
    required this.name,
    required this.slug,
    required this.price,
    required this.stock,
    this.category,
    this.sku,
    this.description,
    this.weight,
    this.image,
    this.imageUrl,
    this.isActive = true,
    this.createdAt,
    this.updatedAt,
  });

  final int id;
  final CategoryModel? category;
  final String name;
  final String slug;
  final String? sku;
  final String? description;
  final double price;
  final int stock;
  final double? weight;
  final String? image;
  final String? imageUrl;
  final bool isActive;
  final String? createdAt;
  final String? updatedAt;

  // IMAGE URL RESOLUTION
  String? get resolvedImageUrl {
    return UserModel.resolveStorageUrl(imageUrl ?? image);
  }

  // ELECTRONICS PRODUCT FILTER
  static const List<String> _nonElectronicsProductKeywords = <String>[
    'weverse',
    'photocard',
    'storage rack',
    'flower vase',
    'kemeja',
    'celana',
    'blouse',
    'sepeda',
    'resistance band',
    'cake',
    'mochi',
    'kue',
  ];

  bool get isRelevantToElectronics {
    final currentCategory = category;
    if (currentCategory == null || !currentCategory.isRelevantToElectronics) {
      return false;
    }

    final combined = '$name $slug ${description ?? ''}'.toLowerCase();
    for (final keyword in _nonElectronicsProductKeywords) {
      if (combined.contains(keyword)) {
        return false;
      }
    }

    return true;
  }

  // JSON PARSING
  factory ProductModel.fromJson(Map<String, dynamic> json) {
    final rawCategory = json['category'];
    final CategoryModel? parsedCategory = rawCategory is Map<String, dynamic>
        ? CategoryModel.fromJson(rawCategory)
        : null;

    return ProductModel(
      id: _parseInt(json['id'], fallback: 0),
      category: parsedCategory,
      name: json['name']?.toString() ?? '',
      slug: json['slug']?.toString() ?? '',
      sku: _readNullableString(json['sku']),
      description: _readNullableString(json['description']),
      price: _parseDouble(json['price']) ?? 0,
      stock: _parseInt(json['stock'], fallback: 0),
      weight: _parseDouble(json['weight']),
      image: _readNullableString(json['image']),
      imageUrl: _readNullableString(json['image_url']),
      isActive: _parseBool(json['is_active'], fallback: true),
      createdAt: _readNullableString(json['created_at']),
      updatedAt: _readNullableString(json['updated_at']),
    );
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
