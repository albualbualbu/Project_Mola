import 'package:dio/dio.dart';

import '../core/constants/api_constants.dart';
import '../core/network/api_client.dart';
import '../core/network/api_exception.dart';
import '../models/user_model.dart';

// PROFILE RESPONSE MODEL
class ProfileActionResult {
  const ProfileActionResult({required this.message, this.user, this.avatarUrl});

  final String message;
  final UserModel? user;
  final String? avatarUrl;
}

// PROFILE REPOSITORY
class ProfileRepository {
  ProfileRepository({required this._apiClient});

  final ApiClient _apiClient;

  // FETCH PROFILE
  Future<UserModel> getProfile() async {
    try {
      final response = await _apiClient.dio.get<dynamic>(
        ApiConstants.profileEndpoint,
      );
      final body = response.data;

      if (body is! Map<String, dynamic> || body['success'] != true) {
        throw ApiException(
          message: body is Map<String, dynamic>
              ? body['message']?.toString() ?? 'Gagal mengambil data profil.'
              : 'Format response profil tidak valid.',
          type: ApiErrorType.server,
          statusCode: response.statusCode,
        );
      }

      final nestedData = body['data'];
      if (nestedData is! Map<String, dynamic> ||
          nestedData['user'] is! Map<String, dynamic>) {
        throw const ApiException(
          message: 'Data pengguna tidak ditemukan pada response profil.',
          type: ApiErrorType.server,
        );
      }

      final userJson = nestedData['user'] as Map<String, dynamic>;
      final profileJson = nestedData['profile'] is Map<String, dynamic>
          ? nestedData['profile'] as Map<String, dynamic>
          : null;

      return UserModel.fromProfileData(
        userJson: userJson,
        profileJson: profileJson,
      );
    } on DioException catch (error) {
      throw ApiException.fromDioException(error);
    }
  }

  // UPDATE PROFILE
  Future<ProfileActionResult> updateProfile(
    Map<String, dynamic> payload,
  ) async {
    try {
      final response = await _apiClient.dio.put<dynamic>(
        ApiConstants.profileEndpoint,
        data: payload,
      );
      return _parseActionResponse(
        response,
        defaultMessage: 'Profil berhasil diperbarui.',
        fallbackError: 'Gagal memperbarui profil.',
      );
    } on DioException catch (error) {
      throw ApiException.fromDioException(error);
    }
  }

  // UPLOAD AVATAR
  Future<ProfileActionResult> uploadAvatar({
    required List<int> bytes,
    required String filename,
  }) async {
    try {
      final formData = FormData.fromMap(<String, dynamic>{
        'avatar': MultipartFile.fromBytes(bytes, filename: filename),
      });

      final response = await _apiClient.dio.post<dynamic>(
        ApiConstants.profileAvatarEndpoint,
        data: formData,
      );

      return _parseActionResponse(
        response,
        defaultMessage: 'Foto profil berhasil diperbarui.',
        fallbackError: 'Gagal mengunggah foto profil.',
      );
    } on DioException catch (error) {
      throw ApiException.fromDioException(error);
    }
  }

  // DELETE AVATAR
  Future<String> deleteAvatar() async {
    try {
      final response = await _apiClient.dio.delete<dynamic>(
        ApiConstants.profileAvatarEndpoint,
      );
      final body = response.data;

      if (body is! Map<String, dynamic>) {
        throw const ApiException(
          message: 'Format response hapus foto profil tidak valid.',
          type: ApiErrorType.server,
        );
      }

      if (body['success'] != true) {
        throw ApiException(
          message:
              body['message']?.toString() ?? 'Gagal menghapus foto profil.',
          type: ApiErrorType.validation,
          statusCode: response.statusCode,
        );
      }

      return body['message']?.toString() ?? 'Foto profil berhasil dihapus.';
    } on DioException catch (error) {
      throw ApiException.fromDioException(error);
    }
  }

  // RESPONSE PARSING
  ProfileActionResult _parseActionResponse(
    Response<dynamic> response, {
    required String defaultMessage,
    required String fallbackError,
  }) {
    final body = response.data;
    if (body is! Map<String, dynamic>) {
      throw const ApiException(
        message: 'Format response server tidak valid.',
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

    UserModel? user;
    String? avatarUrl;
    final nestedData = body['data'];
    if (nestedData is Map<String, dynamic>) {
      if (nestedData['user'] is Map<String, dynamic>) {
        final userJson = nestedData['user'] as Map<String, dynamic>;
        final profileJson = nestedData['profile'] is Map<String, dynamic>
            ? nestedData['profile'] as Map<String, dynamic>
            : null;
        user = UserModel.fromProfileData(
          userJson: userJson,
          profileJson: profileJson,
        );
      }
      final rawAvatar =
          nestedData['avatar_url']?.toString() ??
          nestedData['avatar']?.toString();
      avatarUrl = UserModel.resolveStorageUrl(rawAvatar);
    }

    final message = body['message']?.toString();
    return ProfileActionResult(
      message: (message != null && message.trim().isNotEmpty)
          ? message.trim()
          : defaultMessage,
      user: user,
      avatarUrl: avatarUrl,
    );
  }
}
