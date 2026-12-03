import 'package:dio/dio.dart';

import '../core/constants/api_constants.dart';
import '../core/network/api_client.dart';
import '../core/network/api_exception.dart';
import '../models/user_model.dart';

// AUTH RESPONSE MODELS
class RegisterResult {
  const RegisterResult({required this.message, this.user});

  final String message;
  final UserModel? user;
}

class LoginResult {
  const LoginResult({required this.token, required this.message, this.user});

  final String token;
  final String message;
  final UserModel? user;
}

// AUTHENTICATION REPOSITORY
class AuthRepository {
  AuthRepository({required this._apiClient});

  final ApiClient _apiClient;

  // REGISTER
  Future<RegisterResult> register({
    required String name,
    required String email,
    required String phone,
    required String password,
    required String passwordConfirmation,
  }) async {
    final data = await _executeRequest(
      () => _apiClient.dio.post<dynamic>(
        ApiConstants.registerEndpoint,
        data: <String, dynamic>{
          'name': name,
          'email': email,
          'phone': phone,
          'password': password,
          'password_confirmation': passwordConfirmation,
        },
      ),
      fallbackErrorMessage: 'Registrasi gagal. Periksa kembali data Anda.',
    );

    final nestedData = data['data'];
    UserModel? user;
    if (nestedData is Map<String, dynamic> &&
        nestedData['user'] is Map<String, dynamic>) {
      user = UserModel.fromJson(nestedData['user'] as Map<String, dynamic>);
    }

    return RegisterResult(
      message: data['message']?.toString() ?? 'Registrasi berhasil.',
      user: user,
    );
  }

  // LOGIN
  Future<LoginResult> login({
    required String email,
    required String password,
  }) async {
    final data = await _executeRequest(
      () => _apiClient.dio.post<dynamic>(
        ApiConstants.loginEndpoint,
        data: <String, dynamic>{'email': email, 'password': password},
      ),
      fallbackErrorMessage: 'Login gagal. Periksa email dan password Anda.',
    );

    final nestedData = data['data'];
    if (nestedData is! Map<String, dynamic>) {
      throw const ApiException(
        message: 'Format response login dari server tidak sesuai.',
        type: ApiErrorType.server,
      );
    }

    final token = nestedData['token']?.toString();
    if (token == null || token.isEmpty) {
      throw const ApiException(
        message: 'Token autentikasi tidak ditemukan pada response server.',
        type: ApiErrorType.unauthorized,
      );
    }

    UserModel? user;
    if (nestedData['user'] is Map<String, dynamic>) {
      user = UserModel.fromJson(nestedData['user'] as Map<String, dynamic>);
    }

    return LoginResult(
      token: token,
      message: data['message']?.toString() ?? 'Login berhasil.',
      user: user,
    );
  }

  // LOGOUT
  Future<String> logout() async {
    final data = await _executeRequest(
      () => _apiClient.dio.post<dynamic>(ApiConstants.logoutEndpoint),
      fallbackErrorMessage: 'Logout gagal dilakukan.',
    );

    return data['message']?.toString() ?? 'Logout berhasil.';
  }

  // REQUEST VALIDATION
  Future<Map<String, dynamic>> _executeRequest(
    Future<Response<dynamic>> Function() request, {
    required String fallbackErrorMessage,
  }) async {
    try {
      final response = await request();
      final body = response.data;

      if (body is! Map<String, dynamic>) {
        throw const ApiException(
          message: 'Format response server tidak valid.',
          type: ApiErrorType.server,
        );
      }

      if (body['success'] != true) {
        throw ApiException(
          message: body['message']?.toString() ?? fallbackErrorMessage,
          type: ApiErrorType.validation,
          statusCode: response.statusCode,
        );
      }

      return body;
    } on DioException catch (error) {
      throw ApiException.fromDioException(error);
    }
  }
}
