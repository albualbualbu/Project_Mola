// CATEGORY MODEL
class CategoryModel {
  const CategoryModel({
    required this.id,
    required this.name,
    required this.slug,
    this.description,
    this.image,
    this.isActive = true,
    this.productsCount,
    this.createdAt,
    this.updatedAt,
  });

  final int id;
  final String name;
  final String slug;
  final String? description;
  final String? image;
  final bool isActive;
  final int? productsCount;
  final String? createdAt;
  final String? updatedAt;

  // ELECTRONICS CATEGORY FILTER
  static const List<String> _excludedKeywords = <String>[
    'fashion',
    'pakaian',
    'olahraga',
    'sport',
    'dekorasi',
    'makanan',
    'minuman',
    'cake',
    'cupcake',
    'muffin',
    'pastry',
    'donut',
    'cookie',
    'macaron',
    'pudding',
    'dessert',
    'drink',
    'hamper',
    'photocard',
    'kartu foto',
    'rte-',
    'kosmetik',
    'mainan',
    'buku',
  ];

  static const List<String> _coreCategorySlugs = <String>[
    'elektronik',
    'peralatan-rumah',
  ];

  static const List<String> _techDescriptionKeywords = <String>[
    'elektronik',
    'gadget',
    'komputer',
    'laptop',
    'smartphone',
    'mobile',
    'perangkat',
    'audio',
    'speaker',
    'kamera',
    'tv',
    'listrik',
    'gaming',
    'charger',
    'kabel',
    'lampu led',
    'kipas',
    'rice cooker',
    'blender',
  ];

  bool get isRelevantToElectronics {
    final lowerName = name.trim().toLowerCase();
    final lowerSlug = slug.trim().toLowerCase();
    final lowerDesc = (description ?? '').trim().toLowerCase();
    final combined = '$lowerName $lowerSlug $lowerDesc';

    for (final keyword in _excludedKeywords) {
      if (combined.contains(keyword)) {
        return false;
      }
    }

    if (_coreCategorySlugs.contains(lowerSlug) ||
        lowerName == 'elektronik' ||
        lowerName == 'peralatan rumah') {
      return true;
    }

    if (lowerSlug == 'aksesoris' || lowerName == 'aksesoris') {
      if (lowerDesc.isEmpty) {
        return true;
      }
      for (final keyword in _techDescriptionKeywords) {
        if (lowerDesc.contains(keyword)) {
          return true;
        }
      }
      return false;
    }

    for (final keyword in _techDescriptionKeywords) {
      if (combined.contains(keyword)) {
        return true;
      }
    }

    return false;
  }

  // JSON PARSING
  factory CategoryModel.fromJson(Map<String, dynamic> json) {
    final rawId = json['id'];
    final parsedId = rawId is int
        ? rawId
        : int.tryParse(rawId?.toString() ?? '') ?? 0;

    final rawProductsCount = json['products_count'];
    final parsedProductsCount = rawProductsCount == null
        ? null
        : (rawProductsCount is int
              ? rawProductsCount
              : int.tryParse(rawProductsCount.toString()));

    return CategoryModel(
      id: parsedId,
      name: json['name']?.toString() ?? '',
      slug: json['slug']?.toString() ?? '',
      description: _readNullableString(json['description']),
      image: _readNullableString(json['image']),
      isActive: _parseBool(json['is_active'], fallback: true),
      productsCount: parsedProductsCount,
      createdAt: _readNullableString(json['created_at']),
      updatedAt: _readNullableString(json['updated_at']),
    );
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
