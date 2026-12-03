import 'package:dio/dio.dart';

// API ERROR HANDLING
enum ApiErrorType {
  network,
  unauthorized,
  forbidden,
  validation,
  server,
  unknown,
}

class ApiException implements Exception {
  const ApiException({
    required this.message,
    required this.type,
    this.statusCode,
  });

  final String message;
  final ApiErrorType type;
  final int? statusCode;

  bool get isNetworkError => type == ApiErrorType.network;
  bool get isUnauthorized => type == ApiErrorType.unauthorized;
  bool get isForbidden => type == ApiErrorType.forbidden;

  factory ApiException.fromDioException(DioException error) {
    if (error.type == DioExceptionType.connectionTimeout ||
        error.type == DioExceptionType.sendTimeout ||
        error.type == DioExceptionType.receiveTimeout ||
        error.type == DioExceptionType.connectionError) {
      return const ApiException(
        message:
            'Tidak dapat terhubung ke server. Periksa koneksi internet Anda.',
        type: ApiErrorType.network,
      );
    }

    final response = error.response;
    if (response == null) {
      return const ApiException(
        message: 'Koneksi jaringan bermasalah. Silakan coba lagi.',
        type: ApiErrorType.network,
      );
    }

    final statusCode = response.statusCode;
    final serverMessage = _extractMessage(response.data);

    if (statusCode == 401) {
      return ApiException(
        message: serverMessage ?? 'Sesi tidak valid atau telah berakhir.',
        type: ApiErrorType.unauthorized,
        statusCode: statusCode,
      );
    }

    if (statusCode == 403) {
      return ApiException(
        message:
            serverMessage ??
            'Akses ditolak. Anda tidak memiliki izin untuk melakukan aksi ini.',
        type: ApiErrorType.forbidden,
        statusCode: statusCode,
      );
    }

    if (statusCode == 400 || statusCode == 422) {
      return ApiException(
        message:
            serverMessage ??
            'Data yang dimasukkan tidak valid. Periksa kembali isian Anda.',
        type: ApiErrorType.validation,
        statusCode: statusCode,
      );
    }

    if (statusCode != null && statusCode >= 500) {
      return ApiException(
        message:
            serverMessage ??
            'Terjadi gangguan pada server. Silakan coba beberapa saat lagi.',
        type: ApiErrorType.server,
        statusCode: statusCode,
      );
    }

    return ApiException(
      message: serverMessage ?? 'Terjadi kesalahan saat memproses permintaan.',
      type: ApiErrorType.unknown,
      statusCode: statusCode,
    );
  }

  // DEFENSIVE MESSAGE PARSER
  static String? _extractMessage(dynamic data) {
    if (data is! Map<String, dynamic>) {
      return null;
    }

    final errors = data['errors'];
    if (errors is Map) {
      final messages = <String>[];
      for (final value in errors.values) {
        if (value is List) {
          for (final item in value) {
            if (item is String && item.trim().isNotEmpty) {
              messages.add(item.trim());
            }
          }
        } else if (value is String && value.trim().isNotEmpty) {
          messages.add(value.trim());
        }
      }
      if (messages.isNotEmpty) {
        return messages.join('\n');
      }
    }

    final message = data['message'];
    if (message is String && message.trim().isNotEmpty) {
      return message.trim();
    }

    return null;
  }

  @override
  String toString() => message;
}
