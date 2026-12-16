import '../core/utils/formatters.dart';

// STORE CATEGORY MODEL
class CatalogCategoryModel {
  const CatalogCategoryModel({
    required this.id,
    required this.name,
    required this.slug,
    this.description,
    this.isActive = true,
  });

  final String id;
  final String name;
  final String slug;
  final String? description;
  final bool isActive;

  static const List<CatalogCategoryModel> defaults = <CatalogCategoryModel>[
    CatalogCategoryModel(
      id: 'cat_elektronik',
      name: 'Elektronik',
      slug: 'elektronik',
      description: 'Perangkat elektronik, laptop, TV, dan audio.',
    ),
    CatalogCategoryModel(
      id: 'cat_peralatan_rumah',
      name: 'Peralatan Rumah',
      slug: 'peralatan-rumah',
      description: 'Peralatan listrik dan elektronik rumah tangga.',
    ),
    CatalogCategoryModel(
      id: 'cat_aksesoris',
      name: 'Aksesoris',
      slug: 'aksesoris',
      description: 'Aksesoris gadget, komputer, kabel, dan charger.',
    ),
  ];

  CatalogCategoryModel copyWith({
    String? id,
    String? name,
    String? slug,
    String? description,
    bool clearDescription = false,
    bool? isActive,
  }) {
    return CatalogCategoryModel(
      id: id ?? this.id,
      name: name ?? this.name,
      slug: slug ?? this.slug,
      description: clearDescription ? null : (description ?? this.description),
      isActive: isActive ?? this.isActive,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'name': name,
      'slug': slug,
      'description': description,
      'is_active': isActive,
    };
  }

  factory CatalogCategoryModel.fromJson(Map<String, dynamic> json) {
    final name = json['name']?.toString().trim() ?? '';
    final slug = json['slug']?.toString().trim() ?? '';
    final rawDesc = json['description']?.toString().trim();

    return CatalogCategoryModel(
      id: json['id']?.toString() ?? 'cat_${AppFormatters.toSlug(name)}',
      name: name,
      slug: slug.isNotEmpty ? slug : AppFormatters.toSlug(name),
      description: (rawDesc == null || rawDesc.isEmpty) ? null : rawDesc,
      isActive: _parseBool(json['is_active'], fallback: true),
    );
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
