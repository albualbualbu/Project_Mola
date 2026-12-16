import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../../viewmodels/catalog_viewmodel.dart';
import '../../viewmodels/category_viewmodel.dart';
import '../../viewmodels/product_viewmodel.dart';
import '../../viewmodels/profile_viewmodel.dart';
import '../../widgets/error_banner.dart';
import '../../widgets/product_card.dart';
import '../auth/login_screen.dart';
import '../manage_menu/api_reference_products_screen.dart';
import '../manage_menu/manage_categories_screen.dart';
import '../manage_menu/manage_products_screen.dart';
import '../manage_menu/product_form_screen.dart';
import '../menu/menu_catalog_screen.dart';
import '../product_detail/product_detail_screen.dart';
import '../profile/profile_screen.dart';

// HOME PAGE
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _loadHomeData();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  // INITIAL DATA & NAVIGATION
  Future<void> _loadHomeData() async {
    final authViewModel = context.read<AuthViewModel>();
    final profileViewModel = context.read<ProfileViewModel>();
    final categoryViewModel = context.read<CategoryViewModel>();
    final productViewModel = context.read<ProductViewModel>();
    final catalogViewModel = context.read<CatalogViewModel>();

    if (authViewModel.currentUser?.role == null) {
      final profileUser = await profileViewModel.fetchProfile();
      if (mounted && profileUser != null) {
        authViewModel.syncUser(profileUser);
      }
    }

    if (!mounted) return;
    await Future.wait<void>([
      catalogViewModel.loadCatalog(forceReload: true),
      categoryViewModel.fetchCategories(fetchAllPages: true),
      productViewModel.resetFilters(fetchAllPages: true),
    ]);
  }

  Future<void> _seedInitialProducts() async {
    final productViewModel = context.read<ProductViewModel>();
    final catalogViewModel = context.read<CatalogViewModel>();

    if (productViewModel.electronicProducts.isEmpty) {
      await productViewModel.resetFilters(fetchAllPages: true);
    }
    if (!mounted) return;

    final count = await catalogViewModel.seedInitialProducts(
      productViewModel.electronicProducts,
    );
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            count > 0
                ? (catalogViewModel.successMessage ??
                      '$count produk awal berhasil dimuat.')
                : (catalogViewModel.errorMessage ??
                      'Belum ada produk yang siap dimuat.'),
          ),
          backgroundColor: count > 0 ? AppColors.success : AppColors.error,
        ),
      );
  }

  Future<void> _openCatalog({
    String? categoryName,
    String? searchKeyword,
  }) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => MenuCatalogScreen(
          initialCategoryName: categoryName,
          initialSearchKeyword: searchKeyword,
        ),
      ),
    );
    if (!mounted) return;
    context.read<CatalogViewModel>().resetFilters();
  }

  void _openProfile() {
    context.read<ProfileViewModel>().clearMessages();
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const ProfileScreen()));
  }

  Future<void> _handleLogout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Konfirmasi Logout'),
        content: const Text('Apakah Anda yakin ingin keluar dari akun ini?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Logout'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    final authViewModel = context.read<AuthViewModel>();
    final profileViewModel = context.read<ProfileViewModel>();
    final success = await authViewModel.logout();

    if (!mounted) return;

    if (success) {
      profileViewModel.clearProfile();
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
        (route) => false,
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            authViewModel.errorMessage ?? 'Gagal keluar dari akun.',
          ),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  // HEADER & NAVIGATION BAR
  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Row(
          children: [
            Icon(Icons.memory_rounded, color: AppColors.primary, size: 23),
            SizedBox(width: 9),
            Text('PUJA ELEKTRONIK'),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Daftar Produk',
            onPressed: () => _openCatalog(),
            icon: const Icon(Icons.devices_other_rounded),
          ),
          IconButton(
            tooltip: 'Profil',
            onPressed: _openProfile,
            icon: const Icon(Icons.person_outline_rounded),
          ),
          Consumer<AuthViewModel>(
            builder: (context, authViewModel, _) {
              return IconButton(
                tooltip: 'Keluar',
                onPressed: authViewModel.isLoading ? null : _handleLogout,
                icon: authViewModel.isLoading
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.white,
                        ),
                      )
                    : const Icon(Icons.logout_rounded),
              );
            },
          ),
        ],
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: 0,
        onTap: (index) {
          if (index == 1) _openCatalog();
          if (index == 2) _openProfile();
        },
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home_outlined),
            label: 'Beranda',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.grid_view_rounded),
            label: 'Produk',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person_outline),
            label: 'Profil',
          ),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _loadHomeData,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(20),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: Consumer2<AuthViewModel, CatalogViewModel>(
                  builder: (context, authViewModel, catalogViewModel, _) {
                    final user = authViewModel.currentUser;
                    final isAdmin = user?.isStoreOwner ?? false;

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _buildGreetingBanner(textTheme, user?.name),
                        const SizedBox(height: 16),
                        _buildSearchBar(),
                        const SizedBox(height: 16),
                        if (isAdmin) ...[
                          _buildAdminManagementSection(
                            textTheme,
                            catalogViewModel.catalogProducts.length,
                            catalogViewModel.storeCategories.length,
                          ),
                          const SizedBox(height: 16),
                        ],
                        _buildCategorySection(textTheme, catalogViewModel),
                        const SizedBox(height: 20),
                        _buildProductPreviewSection(
                          textTheme,
                          catalogViewModel,
                          isAdmin: isAdmin,
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // GREETING HEADER
  Widget _buildGreetingBanner(TextTheme textTheme, String? userName) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.secondary,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Halo, ${userName ?? 'Pengguna'}!',
            style: textTheme.titleLarge?.copyWith(
              color: AppColors.white,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Temukan produk elektronik pilihan Anda',
            style: textTheme.bodyMedium?.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  // SEARCH BAR
  Widget _buildSearchBar() {
    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: _searchController,
            textInputAction: TextInputAction.search,
            onSubmitted: (value) {
              _openCatalog(searchKeyword: value.trim());
            },
            decoration: const InputDecoration(
              hintText: 'Cari produk elektronik...',
              prefixIcon: Icon(Icons.search_rounded),
            ),
          ),
        ),
        const SizedBox(width: 8),
        IconButton.filled(
          tooltip: 'Cari produk',
          onPressed: () {
            _openCatalog(searchKeyword: _searchController.text.trim());
          },
          icon: const Icon(Icons.arrow_forward_rounded),
        ),
      ],
    );
  }

  // ADMIN DASHBOARD SECTION
  Widget _buildAdminManagementSection(
    TextTheme textTheme,
    int productCount,
    int categoryCount,
  ) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.storefront_outlined, color: AppColors.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Dashboard',
                    style: textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: AppColors.white,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _StoreMetric(
                    label: 'Produk Toko',
                    value: '$productCount',
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _StoreMetric(
                    label: 'Kategori',
                    value: '$categoryCount',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                ElevatedButton.icon(
                  onPressed: () async {
                    await Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const ManageProductsScreen(),
                      ),
                    );
                    if (!mounted) return;
                    context.read<CatalogViewModel>().resetFilters();
                  },
                  icon: const Icon(Icons.inventory_2_outlined, size: 18),
                  label: const Text('Kelola Produk'),
                ),
                OutlinedButton.icon(
                  onPressed: () async {
                    await Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const ProductFormScreen(),
                      ),
                    );
                  },
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: const Text('Tambah Produk'),
                ),
                OutlinedButton.icon(
                  onPressed: () async {
                    await Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const ManageCategoriesScreen(),
                      ),
                    );
                  },
                  icon: const Icon(Icons.category_outlined, size: 18),
                  label: const Text('Kelola Kategori'),
                ),
                OutlinedButton.icon(
                  onPressed: () async {
                    await Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const ApiReferenceProductsScreen(),
                      ),
                    );
                  },
                  icon: const Icon(
                    Icons.store_mall_directory_outlined,
                    size: 18,
                  ),
                  label: const Text('Katalog Supplier'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // CATEGORY SECTION
  Widget _buildCategorySection(
    TextTheme textTheme,
    CatalogViewModel catalogViewModel,
  ) {
    final categories = catalogViewModel.availableCategoryNames;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Kategori',
          style: textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
            color: AppColors.white,
          ),
        ),
        const SizedBox(height: 10),
        if (catalogViewModel.isLoading && !catalogViewModel.hasLoaded)
          const LinearProgressIndicator(color: AppColors.primary)
        else if (categories.isEmpty)
          Text(
            'Belum ada kategori tersedia.',
            style: textTheme.bodySmall?.copyWith(
              color: AppColors.textSecondary,
            ),
          )
        else
          SizedBox(
            height: 40,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: categories.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final categoryName = categories[index];
                return ActionChip(
                  label: Text(categoryName),
                  backgroundColor: AppColors.surfaceSoft,
                  side: const BorderSide(color: AppColors.border),
                  onPressed: () => _openCatalog(categoryName: categoryName),
                );
              },
            ),
          ),
      ],
    );
  }

  // PRODUCT PREVIEW SECTION
  Widget _buildProductPreviewSection(
    TextTheme textTheme,
    CatalogViewModel catalogViewModel, {
    required bool isAdmin,
  }) {
    final previewProducts = catalogViewModel.activeCatalogProducts
        .take(4)
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Produk Toko',
              style: textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: AppColors.white,
              ),
            ),
            TextButton(
              onPressed: () => _openCatalog(),
              child: const Text(
                'Daftar Produk',
                style: TextStyle(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (catalogViewModel.isLoading && !catalogViewModel.hasLoaded)
          const Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: CircularProgressIndicator(color: AppColors.primary),
            ),
          )
        else if (catalogViewModel.errorMessage != null &&
            previewProducts.isEmpty)
          ErrorBanner(message: catalogViewModel.errorMessage!)
        else if (previewProducts.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isAdmin
                        ? 'Belum ada produk di toko. Tambahkan produk baru atau muat koleksi awal untuk mulai menjual.'
                        : 'Belum ada produk yang tersedia saat ini.',
                    style: textTheme.bodyMedium?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                  if (isAdmin) ...[
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        ElevatedButton.icon(
                          onPressed: catalogViewModel.isSubmitting
                              ? null
                              : _seedInitialProducts,
                          icon: const Icon(
                            Icons.auto_awesome_outlined,
                            size: 18,
                          ),
                          label: const Text('Muat Koleksi Awal'),
                        ),
                        OutlinedButton.icon(
                          onPressed: () {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => const ProductFormScreen(),
                              ),
                            );
                          },
                          icon: const Icon(Icons.add_rounded, size: 18),
                          label: const Text('Tambah Produk'),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          )
        else
          LayoutBuilder(
            builder: (context, constraints) {
              final crossAxisCount = constraints.maxWidth >= 600 ? 3 : 2;
              return GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: previewProducts.length,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: crossAxisCount,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: 0.72,
                ),
                itemBuilder: (context, index) {
                  final product = previewProducts[index];
                  return ProductCard(
                    product: product,
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) =>
                              ProductDetailScreen(catalogProduct: product),
                        ),
                      );
                    },
                  );
                },
              );
            },
          ),
      ],
    );
  }
}

class _StoreMetric extends StatelessWidget {
  const _StoreMetric({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.cream,
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Text(
            value,
            style: const TextStyle(
              color: AppColors.primary,
              fontWeight: FontWeight.w700,
              fontSize: 18,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 11,
              ),
              maxLines: 2,
            ),
          ),
        ],
      ),
    );
  }
}
