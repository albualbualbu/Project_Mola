import 'package:dio/dio.dart';

import '../constants/api_constants.dart';
import '../storage/token_storage.dart';

// API CLIENT
class ApiClient {
  ApiClient({required this.tokenStorage, Dio? dio})
    : _dio =
          dio ??
          Dio(
            BaseOptions(
              baseUrl: ApiConstants.baseUrl,
              connectTimeout: ApiConstants.connectTimeout,
              receiveTimeout: ApiConstants.receiveTimeout,
              headers: <String, dynamic>{
                ApiConstants.acceptHeader: ApiConstants.acceptJson,
                ApiConstants.apiKeyHeader: ApiConstants.apiKey,
              },
            ),
          ) {
    _dio.interceptors.add(
      InterceptorsWrapper(
        // AUTHENTICATION HEADER INTERCEPTOR
        onRequest: (options, handler) async {
          options.headers[ApiConstants.acceptHeader] = ApiConstants.acceptJson;
          options.headers[ApiConstants.apiKeyHeader] = ApiConstants.apiKey;

          final token = await tokenStorage.getToken();
          if (token != null && token.isNotEmpty) {
            options.headers[ApiConstants.authorizationHeader] =
                '${ApiConstants.bearerPrefix}$token';
          }

          handler.next(options);
        },
      ),
    );
  }

  final TokenStorage tokenStorage;
  final Dio _dio;

  Dio get dio => _dio;
}
