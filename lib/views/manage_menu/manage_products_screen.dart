import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../models/product_model.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../../viewmodels/category_viewmodel.dart';
import '../../viewmodels/product_viewmodel.dart';
import '../../widgets/error_banner.dart';
import '../../widgets/product_image_box.dart';
import 'product_form_screen.dart';

// PRODUCT MANAGEMENT PAGE
class ManageProductsScreen extends StatefulWidget {
  const ManageProductsScreen({super.key});

  @override
  State<ManageProductsScreen> createState() => _ManageProductsScreenState();
}

class _ManageProductsScreenState extends State<ManageProductsScreen> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _loadData();
    });
  }

  Future<void> _loadData() async {
    final categoryViewModel = context.read<CategoryViewModel>();
    final productViewModel = context.read<ProductViewModel>();

    if (categoryViewModel.categories.isEmpty) {
      await categoryViewModel.fetchCategories(fetchAllPages: true);
    }
    if (!mounted) return;
    await productViewModel.resetFilters(fetchAllPages: true);
  }

  // PRODUCT ACTIONS (FORM & DELETE)
  Future<void> _openForm({ProductModel? product}) async {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    final productViewModel = context.read<ProductViewModel>();
    productViewModel.clearMessages();
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ProductFormScreen(product: product),
      ),
    );
    if (!mounted) return;
    productViewModel.clearMessages();
    await productViewModel.resetFilters(fetchAllPages: true);
  }

  Future<void> _confirmDelete(ProductModel product) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus Produk'),
        content: Text('Yakin ingin menghapus produk "${product.name}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    final productViewModel = context.read<ProductViewModel>();
    final success = await productViewModel.deleteProduct(product.id);

    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            success
                ? (productViewModel.successMessage ??
                      'Produk berhasil dihapus.')
                : (productViewModel.errorMessage ?? 'Gagal menghapus produk.'),
          ),
          backgroundColor: success ? AppColors.success : AppColors.error,
        ),
      );
  }

  // PRODUCT LIST UI
  @override
  Widget build(BuildContext context) {
    final isStoreOwner =
        context.watch<AuthViewModel>().currentUser?.isStoreOwner ?? false;

    if (!isStoreOwner) {
      return Scaffold(
        appBar: AppBar(title: const Text('Kelola Produk')),
        body: const Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: ErrorBanner(
              message:
                  'Akses ditolak. Fitur ini hanya tersedia untuk Pemilik Toko.',
            ),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Kelola Produk'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(64),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: TextField(
              controller: _searchController,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                hintText: 'Cari produk di daftar ini',
                prefixIcon: Icon(Icons.search_rounded),
              ),
            ),
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Muat Ulang',
            onPressed: _loadData,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.white,
        onPressed: () => _openForm(),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Tambah Produk'),
      ),
      body: SafeArea(
        child: Consumer<ProductViewModel>(
          builder: (context, productViewModel, _) {
            final query = _searchController.text.trim().toLowerCase();
            final electronicProducts = productViewModel.electronicProducts
                .where((product) => product.name.toLowerCase().contains(query))
                .toList();

            if (productViewModel.isLoading && electronicProducts.isEmpty) {
              return const Center(
                child: CircularProgressIndicator(color: AppColors.primary),
              );
            }

            if (productViewModel.errorMessage != null &&
                electronicProducts.isEmpty) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ErrorBanner(message: productViewModel.errorMessage!),
                      const SizedBox(height: 16),
                      ElevatedButton.icon(
                        onPressed: _loadData,
                        icon: const Icon(Icons.refresh_rounded),
                        label: const Text('Coba Lagi'),
                      ),
                    ],
                  ),
                ),
              );
            }

            if (electronicProducts.isEmpty) {
              return const Center(
                child: Text('Belum ada produk elektronik tersedia.'),
              );
            }

            return RefreshIndicator(
              onRefresh: _loadData,
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
                itemCount:
                    electronicProducts.length +
                    (productViewModel.hasNextPage ? 1 : 0),
                separatorBuilder: (_, _) => const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  if (index >= electronicProducts.length) {
                    return Center(
                      child: OutlinedButton(
                        onPressed: productViewModel.isLoadingMore
                            ? null
                            : productViewModel.loadMoreProducts,
                        child: productViewModel.isLoadingMore
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Text('Muat Lebih Banyak'),
                      ),
                    );
                  }

                  final product = electronicProducts[index];
                  return Card(
                    child: ListTile(
                      contentPadding: const EdgeInsets.all(12),
                      leading: ProductImageBox(
                        imageUrl: product.resolvedImageUrl,
                        width: 56,
                        height: 56,
                        borderRadius: 10,
                        iconSize: 28,
                      ),
                      title: Text(
                        product.name,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          '${AppFormatters.formatRupiah(product.price)} • Stok: ${product.stock}'
                          '${product.category != null ? ' • ${product.category!.name}' : ''}',
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                      trailing: Wrap(
                        spacing: 4,
                        children: [
                          IconButton(
                            tooltip: 'Edit Produk',
                            onPressed: productViewModel.isSubmitting
                                ? null
                                : () => _openForm(product: product),
                            icon: const Icon(
                              Icons.edit_outlined,
                              color: AppColors.white,
                            ),
                          ),
                          IconButton(
                            tooltip: 'Hapus Produk',
                            onPressed: productViewModel.isSubmitting
                                ? null
                                : () => _confirmDelete(product),
                            icon: const Icon(
                              Icons.delete_outline,
                              color: AppColors.error,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            );
          },
        ),
      ),
    );
  }
}
