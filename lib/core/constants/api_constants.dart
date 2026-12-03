// API CONFIGURATION
class ApiConstants {
  ApiConstants._();

  static const String baseUrl = 'https://mola.forloop.my.id/api';

  // COMMON HEADERS
  static const String apiKeyHeader = 'api-key';
  static const String apiKey = 'moL@-2026';

  static const String acceptHeader = 'Accept';
  static const String acceptJson = 'application/json';

  static const String authorizationHeader = 'Authorization';
  static const String bearerPrefix = 'Bearer ';

  static const Duration connectTimeout = Duration(seconds: 15);
  static const Duration receiveTimeout = Duration(seconds: 15);

  // AUTHENTICATION & PROFILE ENDPOINTS
  static const String registerEndpoint = '/register';
  static const String loginEndpoint = '/login';
  static const String logoutEndpoint = '/logout';
  static const String profileEndpoint = '/profile';
  static const String profileAvatarEndpoint = '/profile/avatar';

  // CATEGORY ENDPOINTS
  static const String categoriesEndpoint = '/categories';
  static String categoryDetailEndpoint(int id) => '/categories/$id';

  // PRODUCT ENDPOINTS
  static const String productsEndpoint = '/products';
  static String productDetailEndpoint(int id) => '/products/$id';
  static const String productSearchEndpoint = '/products/search';
  static String productsByCategoryEndpoint(int categoryId) =>
      '/products/category/$categoryId';
}
