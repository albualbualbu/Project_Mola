import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../models/product_model.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../../viewmodels/catalog_viewmodel.dart';
import '../../viewmodels/category_viewmodel.dart';
import '../../viewmodels/product_viewmodel.dart';
import '../../widgets/error_banner.dart';
import '../../widgets/product_image_box.dart';
import '../product_detail/product_detail_screen.dart';

// SUPPLIER PRODUCT CATALOG PAGE (ADMIN ONLY)
class ApiReferenceProductsScreen extends StatefulWidget {
  const ApiReferenceProductsScreen({super.key});

  @override
  State<ApiReferenceProductsScreen> createState() =>
      _ApiReferenceProductsScreenState();
}

class _ApiReferenceProductsScreenState
    extends State<ApiReferenceProductsScreen> {
  final _searchController = TextEditingController();
  int? _selectedCategoryId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _loadSupplierProducts();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadSupplierProducts() async {
    final categoryViewModel = context.read<CategoryViewModel>();
    final productViewModel = context.read<ProductViewModel>();
    final catalogViewModel = context.read<CatalogViewModel>();

    await Future.wait<void>([
      catalogViewModel.loadCatalog(),
      categoryViewModel.fetchCategories(fetchAllPages: true),
      productViewModel.resetFilters(fetchAllPages: true),
    ]);
  }

  Future<void> _addToStore(ProductModel supplierProduct) async {
    final catalogViewModel = context.read<CatalogViewModel>();
    final success = await catalogViewModel.importApiProduct(supplierProduct);
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            success
                ? (catalogViewModel.successMessage ??
                      'Produk berhasil ditambahkan.')
                : (catalogViewModel.errorMessage ??
                      'Gagal menambahkan produk.'),
          ),
          backgroundColor: success ? AppColors.success : AppColors.error,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final isAdmin =
        context.watch<AuthViewModel>().currentUser?.isStoreOwner ?? false;

    if (!isAdmin) {
      return Scaffold(
        appBar: AppBar(title: const Text('Katalog Supplier')),
        body: const Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: ErrorBanner(
              message: 'Akses ditolak. Halaman ini hanya dapat diakses Admin.',
            ),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Katalog Supplier'),
        actions: [
          IconButton(
            tooltip: 'Muat Ulang',
            onPressed: _loadSupplierProducts,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            _buildFilterHeader(),
            Expanded(child: _buildProductList()),
          ],
        ),
      ),
    );
  }

  // SEARCH & CATEGORY FILTER BAR
  Widget _buildFilterHeader() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
      decoration: const BoxDecoration(
        color: AppColors.cream,
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _searchController,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: 'Cari produk...',
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: _searchController.text.isNotEmpty
                  ? IconButton(
                      tooltip: 'Bersihkan pencarian',
                      icon: const Icon(Icons.clear),
                      onPressed: () {
                        _searchController.clear();
                        setState(() {});
                      },
                    )
                  : null,
            ),
          ),
          const SizedBox(height: 10),
          Consumer<CategoryViewModel>(
            builder: (context, categoryViewModel, _) {
              final categories = categoryViewModel.electronicCategories;
              return SizedBox(
                height: 38,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: const Text('Semua'),
                        selected: _selectedCategoryId == null,
                        selectedColor: AppColors.primary,
                        labelStyle: TextStyle(
                          color: _selectedCategoryId == null
                              ? AppColors.white
                              : AppColors.dark,
                          fontWeight: FontWeight.w600,
                        ),
                        onSelected: (_) {
                          setState(() {
                            _selectedCategoryId = null;
                          });
                        },
                      ),
                    ),
                    for (final category in categories)
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(category.name),
                          selected: _selectedCategoryId == category.id,
                          selectedColor: AppColors.primary,
                          labelStyle: TextStyle(
                            color: _selectedCategoryId == category.id
                                ? AppColors.white
                                : AppColors.dark,
                            fontWeight: FontWeight.w600,
                          ),
                          onSelected: (_) {
                            setState(() {
                              _selectedCategoryId = category.id;
                            });
                          },
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  // SUPPLIER PRODUCTS LIST
  Widget _buildProductList() {
    return Consumer2<ProductViewModel, CatalogViewModel>(
      builder: (context, productViewModel, catalogViewModel, _) {
        final query = _searchController.text.trim().toLowerCase();
        final items = productViewModel.electronicProducts.where((product) {
          if (_selectedCategoryId != null &&
              product.category?.id != _selectedCategoryId) {
            return false;
          }
          if (query.isNotEmpty) {
            final text =
                '${product.name} ${product.category?.name ?? ''} ${product.description ?? ''}'
                    .toLowerCase();
            if (!text.contains(query)) return false;
          }
          return true;
        }).toList();

        if (productViewModel.isLoading && items.isEmpty) {
          return const Center(
            child: CircularProgressIndicator(color: AppColors.primary),
          );
        }

        if (productViewModel.errorMessage != null && items.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ErrorBanner(message: productViewModel.errorMessage!),
                  const SizedBox(height: 16),
                  ElevatedButton.icon(
                    onPressed: _loadSupplierProducts,
                    icon: const Icon(Icons.refresh_rounded),
                    label: const Text('Coba Lagi'),
                  ),
                ],
              ),
            ),
          );
        }

        if (items.isEmpty) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                'Produk tidak ditemukan.',
                textAlign: TextAlign.center,
              ),
            ),
          );
        }

        return RefreshIndicator(
          onRefresh: _loadSupplierProducts,
          child: ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: items.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final product = items[index];
              final alreadyAdded = catalogViewModel.containsApiProduct(
                product.id,
              );

              return Card(
                child: InkWell(
                  borderRadius: BorderRadius.circular(10),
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
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        ProductImageBox(
                          imageUrl: product.resolvedImageUrl,
                          width: 64,
                          height: 64,
                          borderRadius: 10,
                          iconSize: 28,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                product.category?.name ?? 'Elektronik',
                                style: const TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                product.name,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.white,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${AppFormatters.formatRupiah(product.price)} • Stok: ${product.stock}',
                                style: const TextStyle(
                                  color: AppColors.primary,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        if (alreadyAdded)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.success.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: AppColors.success.withValues(alpha: 0.5),
                              ),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.check_circle_outline,
                                  size: 16,
                                  color: AppColors.success,
                                ),
                                SizedBox(width: 4),
                                Text(
                                  'Ditambahkan',
                                  style: TextStyle(
                                    color: AppColors.success,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          )
                        else
                          ElevatedButton.icon(
                            onPressed: catalogViewModel.isSubmitting
                                ? null
                                : () => _addToStore(product),
                            style: ElevatedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 10,
                              ),
                            ),
                            icon: const Icon(Icons.add_rounded, size: 18),
                            label: const Text('Tambah'),
                          ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }
}
