import '../core/constants/admin_config.dart';
import '../core/constants/api_constants.dart';

// USER & PROFILE MODEL
class UserModel {
  const UserModel({
    required this.id,
    required this.name,
    required this.email,
    this.phone,
    this.role,
    this.isActive = true,
    this.fullName,
    this.gender,
    this.birthDate,
    this.address,
    this.city,
    this.province,
    this.postalCode,
    this.avatarUrl,
  });

  final int id;
  final String name;
  final String email;
  final String? phone;
  final String? role;
  final bool isActive;
  final String? fullName;
  final String? gender;
  final String? birthDate;
  final String? address;
  final String? city;
  final String? province;
  final String? postalCode;
  final String? avatarUrl;

  // ROLE HELPERS
  bool get isPujaAdmin => AdminConfig.isPujaAdminEmail(email);

  bool get isStoreOwner => isPujaAdmin;

  String get roleDisplayLabel {
    if (isPujaAdmin) {
      return 'Admin';
    }
    if (role?.toLowerCase() == 'customer') {
      return 'Pembeli';
    }
    return role != null && role!.isNotEmpty ? 'Pembeli' : '-';
  }

  // JSON PARSING
  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel.fromProfileData(userJson: json);
  }

  factory UserModel.fromProfileData({
    required Map<String, dynamic> userJson,
    Map<String, dynamic>? profileJson,
  }) {
    final rawId = userJson['id'];
    final parsedId = rawId is int
        ? rawId
        : int.tryParse(rawId?.toString() ?? '') ?? 0;

    final sourceProfile = profileJson ?? userJson;

    return UserModel(
      id: parsedId,
      name: userJson['name']?.toString() ?? '',
      email: userJson['email']?.toString() ?? '',
      phone: _readNullableString(userJson['phone']),
      role: _readNullableString(userJson['role']),
      isActive: _parseBool(userJson['is_active'], fallback: true),
      fullName: _readNullableString(sourceProfile['full_name']),
      gender: _readNullableString(sourceProfile['gender']),
      birthDate: _normalizeBirthDate(sourceProfile['birth_date']),
      address: _readNullableString(sourceProfile['address']),
      city: _readNullableString(sourceProfile['city']),
      province: _readNullableString(sourceProfile['province']),
      postalCode: _readNullableString(sourceProfile['postal_code']),
      avatarUrl: resolveStorageUrl(
        _readNullableString(sourceProfile['avatar_url']) ??
            _readNullableString(sourceProfile['avatar']),
      ),
    );
  }

  UserModel copyWith({
    String? name,
    String? email,
    String? phone,
    String? role,
    bool? isActive,
    String? fullName,
    String? gender,
    String? birthDate,
    String? address,
    String? city,
    String? province,
    String? postalCode,
    String? avatarUrl,
  }) {
    return UserModel(
      id: id,
      name: name ?? this.name,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      role: role ?? this.role,
      isActive: isActive ?? this.isActive,
      fullName: fullName ?? this.fullName,
      gender: gender ?? this.gender,
      birthDate: birthDate ?? this.birthDate,
      address: address ?? this.address,
      city: city ?? this.city,
      province: province ?? this.province,
      postalCode: postalCode ?? this.postalCode,
      avatarUrl: avatarUrl ?? this.avatarUrl,
    );
  }

  // PROFILE HELPERS
  String? get formattedAddress {
    final parts = <String>[
      if (address != null && address!.isNotEmpty) address!,
      if (city != null && city!.isNotEmpty) city!,
      if (province != null && province!.isNotEmpty) province!,
      if (postalCode != null && postalCode!.isNotEmpty) postalCode!,
    ];
    if (parts.isEmpty) return null;
    return parts.join(', ');
  }

  // STORAGE URL RESOLUTION
  static String? resolveStorageUrl(String? rawUrl) {
    if (rawUrl == null || rawUrl.isEmpty) return null;
    if (rawUrl.startsWith('http://') || rawUrl.startsWith('https://')) {
      return rawUrl;
    }
    final origin = Uri.parse(ApiConstants.baseUrl).origin;
    if (rawUrl.startsWith('/storage/')) {
      return '$origin$rawUrl';
    }
    if (rawUrl.startsWith('/')) {
      return '$origin$rawUrl';
    }
    return '$origin/storage/$rawUrl';
  }

  static String? _normalizeBirthDate(dynamic value) {
    final raw = _readNullableString(value);
    if (raw == null) return null;
    final match = RegExp(r'^(\d{4}-\d{2}-\d{2})').firstMatch(raw);
    if (match != null) {
      return match.group(1);
    }
    return raw;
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
