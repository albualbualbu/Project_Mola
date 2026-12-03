import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../../viewmodels/category_viewmodel.dart';
import '../../viewmodels/product_viewmodel.dart';
import '../../viewmodels/profile_viewmodel.dart';
import '../../widgets/error_banner.dart';
import '../../widgets/product_card.dart';
import '../auth/login_screen.dart';
import '../manage_menu/manage_categories_screen.dart';
import '../manage_menu/manage_products_screen.dart';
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

    if (authViewModel.currentUser?.role == null) {
      final profileUser = await profileViewModel.fetchProfile();
      if (mounted && profileUser != null) {
        authViewModel.syncUser(profileUser);
      }
    }

    if (!mounted) return;
    await Future.wait<void>([
      categoryViewModel.fetchCategories(fetchAllPages: true),
      productViewModel.resetFilters(),
    ]);
  }

  Future<void> _openCatalog({int? categoryId, String? searchKeyword}) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => MenuCatalogScreen(
          initialCategoryId: categoryId,
          initialSearchKeyword: searchKeyword,
        ),
      ),
    );
    if (!mounted) return;
    await context.read<ProductViewModel>().resetFilters();
  }

  void _openProfile() {
    context.read<ProfileViewModel>().clearMessages();
    Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => const ProfileScreen()));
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
            tooltip: 'Katalog Produk',
            onPressed: () => _openCatalog(),
            icon: const Icon(Icons.devices_other_rounded),
          ),
          IconButton(
            tooltip: 'Profil Saya',
            onPressed: _openProfile,
            icon: const Icon(Icons.person_outline_rounded),
          ),
          Consumer<AuthViewModel>(
            builder: (context, authViewModel, _) {
              return IconButton(
                tooltip: 'Logout',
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
            label: 'Home',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.grid_view_rounded),
            label: 'Katalog',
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
                child:
                    Consumer3<
                      AuthViewModel,
                      CategoryViewModel,
                      ProductViewModel
                    >(
                      builder:
                          (
                            context,
                            authViewModel,
                            categoryViewModel,
                            productViewModel,
                            _,
                          ) {
                            final user = authViewModel.currentUser;
                            final isStoreOwner = user?.isStoreOwner ?? false;

                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                _buildGreetingBanner(
                                  textTheme,
                                  user?.name,
                                  user?.role != null
                                      ? user!.roleDisplayLabel
                                      : null,
                                ),
                                const SizedBox(height: 16),
                                _buildSearchBar(),
                                const SizedBox(height: 16),
                                if (isStoreOwner) ...[
                                  _buildStoreOwnerSection(
                                    textTheme,
                                    productViewModel.electronicProducts.length,
                                    categoryViewModel
                                        .electronicCategories
                                        .length,
                                  ),
                                  const SizedBox(height: 16),
                                ],
                                _buildCategorySection(
                                  textTheme,
                                  categoryViewModel,
                                ),
                                const SizedBox(height: 20),
                                _buildProductPreviewSection(
                                  textTheme,
                                  productViewModel,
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
  Widget _buildGreetingBanner(
    TextTheme textTheme,
    String? userName,
    String? role,
  ) {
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
          Row(
            children: [
              Expanded(
                child: Text(
                  'Halo, ${userName ?? 'Pengguna'}!',
                  style: textTheme.titleLarge?.copyWith(
                    color: AppColors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (role != null)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    role.toUpperCase(),
                    style: textTheme.labelSmall?.copyWith(
                      color: AppColors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Katalog elektronik pilihan',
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
              hintText: 'Cari perangkat dan aksesoris',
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

  // STORE OWNER MANAGEMENT SECTION
  Widget _buildStoreOwnerSection(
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
                    'Menu Pengelolaan Pemilik Toko',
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
                    label: 'Produk termuat',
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
                    await context.read<ProductViewModel>().resetFilters();
                  },
                  icon: const Icon(Icons.inventory_2_outlined, size: 18),
                  label: const Text('Kelola Produk'),
                ),
                OutlinedButton.icon(
                  onPressed: () async {
                    await Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const ManageCategoriesScreen(),
                      ),
                    );
                    if (!mounted) return;
                    await context.read<CategoryViewModel>().fetchCategories(
                      fetchAllPages: true,
                    );
                  },
                  icon: const Icon(Icons.category_outlined, size: 18),
                  label: const Text('Kelola Kategori'),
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
    CategoryViewModel categoryViewModel,
  ) {
    final relevantCategories = categoryViewModel.electronicCategories;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Kategori Elektronik',
          style: textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
            color: AppColors.white,
          ),
        ),
        const SizedBox(height: 10),
        if (categoryViewModel.isLoading && categoryViewModel.categories.isEmpty)
          const LinearProgressIndicator(color: AppColors.primary)
        else if (categoryViewModel.errorMessage != null &&
            categoryViewModel.categories.isEmpty)
          ErrorBanner(message: categoryViewModel.errorMessage!)
        else if (relevantCategories.isEmpty)
          Text(
            'Belum ada kategori elektronik tersedia.',
            style: textTheme.bodySmall?.copyWith(
              color: AppColors.textSecondary,
            ),
          )
        else
          SizedBox(
            height: 40,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: relevantCategories.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final category = relevantCategories[index];
                return ActionChip(
                  label: Text(category.name),
                  backgroundColor: AppColors.surfaceSoft,
                  side: const BorderSide(color: AppColors.border),
                  onPressed: () => _openCatalog(categoryId: category.id),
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
    ProductViewModel productViewModel,
  ) {
    final previewProducts = productViewModel.electronicProducts
        .take(4)
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Produk Elektronik',
              style: textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: AppColors.white,
              ),
            ),
            TextButton(
              onPressed: () => _openCatalog(),
              child: const Text(
                'Semua Produk',
                style: TextStyle(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (productViewModel.isLoading && previewProducts.isEmpty)
          const Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: CircularProgressIndicator(color: AppColors.primary),
            ),
          )
        else if (productViewModel.errorMessage != null &&
            previewProducts.isEmpty)
          ErrorBanner(message: productViewModel.errorMessage!)
        else if (previewProducts.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Text(
                'Belum ada produk yang tersedia dari server.',
                style: textTheme.bodyMedium?.copyWith(
                  color: AppColors.textSecondary,
                ),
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
                          builder: (_) => ProductDetailScreen(
                            productId: product.id,
                            initialProduct: product,
                          ),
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
