import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/network/api_client.dart';
import 'core/storage/token_storage.dart';
import 'core/theme/app_theme.dart';
import 'repositories/auth_repository.dart';
import 'repositories/category_repository.dart';
import 'repositories/product_repository.dart';
import 'repositories/profile_repository.dart';
import 'services/local_catalog_service.dart';
import 'viewmodels/auth_viewmodel.dart';
import 'viewmodels/catalog_viewmodel.dart';
import 'viewmodels/category_viewmodel.dart';
import 'viewmodels/product_viewmodel.dart';
import 'viewmodels/profile_viewmodel.dart';
import 'views/splash/splash_screen.dart';

// ENTRY POINT
void main() {
  WidgetsFlutterBinding.ensureInitialized();

  final tokenStorage = TokenStorage();
  final apiClient = ApiClient(tokenStorage: tokenStorage);
  final authRepository = AuthRepository(apiClient: apiClient);
  final profileRepository = ProfileRepository(apiClient: apiClient);
  final categoryRepository = CategoryRepository(apiClient: apiClient);
  final productRepository = ProductRepository(apiClient: apiClient);
  final localCatalogService = LocalCatalogService();

  runApp(
    PujaElektronikApp(
      tokenStorage: tokenStorage,
      apiClient: apiClient,
      authRepository: authRepository,
      profileRepository: profileRepository,
      categoryRepository: categoryRepository,
      productRepository: productRepository,
      localCatalogService: localCatalogService,
    ),
  );
}

// ROOT APPLICATION
class PujaElektronikApp extends StatelessWidget {
  const PujaElektronikApp({
    super.key,
    required this.tokenStorage,
    required this.apiClient,
    required this.authRepository,
    required this.profileRepository,
    this.categoryRepository,
    this.productRepository,
    this.localCatalogService,
    this.authViewModel,
    this.profileViewModel,
    this.categoryViewModel,
    this.productViewModel,
    this.catalogViewModel,
  });

  final TokenStorage tokenStorage;
  final ApiClient apiClient;
  final AuthRepository authRepository;
  final ProfileRepository profileRepository;
  final CategoryRepository? categoryRepository;
  final ProductRepository? productRepository;
  final LocalCatalogService? localCatalogService;
  final AuthViewModel? authViewModel;
  final ProfileViewModel? profileViewModel;
  final CategoryViewModel? categoryViewModel;
  final ProductViewModel? productViewModel;
  final CatalogViewModel? catalogViewModel;

  @override
  Widget build(BuildContext context) {
    final resolvedCategoryRepository =
        categoryRepository ?? CategoryRepository(apiClient: apiClient);
    final resolvedProductRepository =
        productRepository ?? ProductRepository(apiClient: apiClient);
    final resolvedLocalCatalogService =
        localCatalogService ?? LocalCatalogService();

    return MultiProvider(
      // DEPENDENCY & VIEWMODEL PROVIDERS
      providers: [
        Provider<TokenStorage>.value(value: tokenStorage),
        Provider<ApiClient>.value(value: apiClient),
        Provider<AuthRepository>.value(value: authRepository),
        Provider<ProfileRepository>.value(value: profileRepository),
        Provider<CategoryRepository>.value(value: resolvedCategoryRepository),
        Provider<ProductRepository>.value(value: resolvedProductRepository),
        Provider<LocalCatalogService>.value(value: resolvedLocalCatalogService),
        ChangeNotifierProvider<AuthViewModel>(
          create: (_) =>
              authViewModel ??
              AuthViewModel(
                authRepository: authRepository,
                profileRepository: profileRepository,
                tokenStorage: tokenStorage,
              ),
        ),
        ChangeNotifierProvider<ProfileViewModel>(
          create: (_) =>
              profileViewModel ??
              ProfileViewModel(profileRepository: profileRepository),
        ),
        ChangeNotifierProvider<CategoryViewModel>(
          create: (_) =>
              categoryViewModel ??
              CategoryViewModel(categoryRepository: resolvedCategoryRepository),
        ),
        ChangeNotifierProvider<ProductViewModel>(
          create: (_) =>
              productViewModel ??
              ProductViewModel(productRepository: resolvedProductRepository),
        ),
        ChangeNotifierProvider<CatalogViewModel>(
          create: (_) =>
              catalogViewModel ??
              CatalogViewModel(
                localCatalogService: resolvedLocalCatalogService,
              ),
        ),
      ],
      child: MaterialApp(
        title: 'PUJA ELEKTRONIK',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        home: const SplashScreen(),
      ),
    );
  }
}
