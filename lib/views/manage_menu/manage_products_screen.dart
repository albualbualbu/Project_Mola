import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../models/catalog_product_model.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../../viewmodels/catalog_viewmodel.dart';
import '../../viewmodels/product_viewmodel.dart';
import '../../widgets/error_banner.dart';
import '../../widgets/product_image_box.dart';
import 'api_reference_products_screen.dart';
import 'product_form_screen.dart';

// STORE PRODUCT MANAGEMENT PAGE (ADMIN ONLY)
class ManageProductsScreen extends StatefulWidget {
  const ManageProductsScreen({super.key});

  @override
  State<ManageProductsScreen> createState() => _ManageProductsScreenState();
}

class _ManageProductsScreenState extends State<ManageProductsScreen> {
  final _searchController = TextEditingController();
  AdminProductFilter _selectedFilter = AdminProductFilter.all;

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
    await context.read<CatalogViewModel>().loadCatalog(forceReload: true);
  }

  // PRODUCT ACTIONS
  Future<void> _openSupplierCatalog() async {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const ApiReferenceProductsScreen(),
      ),
    );
  }

  Future<void> _openForm({CatalogProductModel? product}) async {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    final catalogViewModel = context.read<CatalogViewModel>();
    catalogViewModel.clearMessages();
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ProductFormScreen(catalogProduct: product),
      ),
    );
    if (!mounted) return;
    catalogViewModel.clearMessages();
  }

  Future<void> _seedInitialCatalog() async {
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
                      'Belum ada produk yang bisa dimuat.'),
          ),
          backgroundColor: count > 0 ? AppColors.success : AppColors.error,
        ),
      );
  }

  Future<void> _showBackupDialog() async {
    final catalogViewModel = context.read<CatalogViewModel>();
    final importController = TextEditingController();

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Cadangkan & Pulihkan Data'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Salin data produk toko untuk dipindahkan ke perangkat lain, atau tempel data cadangan di bawah ini.',
                  style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: () async {
                    final exported = catalogViewModel.exportCatalogBackup();
                    await Clipboard.setData(ClipboardData(text: exported));
                    if (!dialogContext.mounted) return;
                    Navigator.of(dialogContext).pop();
                    if (!mounted) return;
                    ScaffoldMessenger.of(context)
                      ..hideCurrentSnackBar()
                      ..showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Data cadangan toko berhasil disalin ke clipboard.',
                          ),
                          backgroundColor: AppColors.success,
                        ),
                      );
                  },
                  icon: const Icon(Icons.copy_rounded, size: 18),
                  label: const Text('Salin Data Cadangan'),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: importController,
                  maxLines: 4,
                  decoration: const InputDecoration(
                    labelText: 'Tempel Data Cadangan',
                    hintText: 'Tempel teks cadangan di sini...',
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Tutup'),
            ),
            ElevatedButton(
              onPressed: () async {
                final text = importController.text.trim();
                if (text.isEmpty) return;
                final ok = await catalogViewModel.importCatalogBackup(text);
                if (!dialogContext.mounted) return;
                Navigator.of(dialogContext).pop();
                if (!mounted) return;
                ScaffoldMessenger.of(context)
                  ..hideCurrentSnackBar()
                  ..showSnackBar(
                    SnackBar(
                      content: Text(
                        ok
                            ? (catalogViewModel.successMessage ??
                                  'Data berhasil dipulihkan.')
                            : (catalogViewModel.errorMessage ??
                                  'Gagal memulihkan data.'),
                      ),
                      backgroundColor: ok ? AppColors.success : AppColors.error,
                    ),
                  );
              },
              child: const Text('Pulihkan'),
            ),
          ],
        );
      },
    );

    importController.dispose();
  }

  Future<void> _confirmDelete(CatalogProductModel product) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus Produk'),
        content: Text(
          'Yakin ingin menghapus "${product.name}" dari daftar produk toko?',
        ),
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

    final catalogViewModel = context.read<CatalogViewModel>();
    final success = await catalogViewModel.deleteCatalogProduct(product.id);

    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            success
                ? (catalogViewModel.successMessage ??
                      'Produk berhasil dihapus.')
                : (catalogViewModel.errorMessage ?? 'Gagal menghapus produk.'),
          ),
          backgroundColor: success ? AppColors.success : AppColors.error,
        ),
      );
  }

  // PRODUCT LIST UI
  @override
  Widget build(BuildContext context) {
    final isAdmin =
        context.watch<AuthViewModel>().currentUser?.isStoreOwner ?? false;

    if (!isAdmin) {
      return Scaffold(
        appBar: AppBar(title: const Text('Kelola Produk')),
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
        title: const Text('Kelola Produk'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(110),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: Column(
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
                SizedBox(
                  height: 36,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: [
                      for (final filter in AdminProductFilter.values)
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(filter.label),
                            selected: _selectedFilter == filter,
                            selectedColor: AppColors.primary,
                            labelStyle: TextStyle(
                              color: _selectedFilter == filter
                                  ? AppColors.white
                                  : AppColors.dark,
                              fontWeight: FontWeight.w600,
                              fontSize: 12,
                            ),
                            onSelected: (_) {
                              setState(() {
                                _selectedFilter = filter;
                              });
                            },
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Katalog Supplier',
            onPressed: _openSupplierCatalog,
            icon: const Icon(Icons.store_mall_directory_outlined),
          ),
          IconButton(
            tooltip: 'Cadangkan & Pulihkan Data',
            onPressed: _showBackupDialog,
            icon: const Icon(Icons.save_alt_rounded),
          ),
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
        child: Consumer<CatalogViewModel>(
          builder: (context, catalogViewModel, _) {
            final allItems = catalogViewModel.catalogProducts;
            final visibleItems = catalogViewModel.filteredAdminProducts(
              query: _searchController.text,
              filter: _selectedFilter,
            );

            if (catalogViewModel.isLoading && allItems.isEmpty) {
              return const Center(
                child: CircularProgressIndicator(color: AppColors.primary),
              );
            }

            if (catalogViewModel.errorMessage != null && allItems.isEmpty) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ErrorBanner(message: catalogViewModel.errorMessage!),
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

            if (allItems.isEmpty) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.inventory_2_outlined,
                        size: 56,
                        color: AppColors.textSecondary,
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Belum ada produk di toko',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: AppColors.white,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Tambahkan produk baru, muat koleksi awal, atau pilih dari katalog supplier.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: AppColors.textSecondary),
                      ),
                      const SizedBox(height: 16),
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        alignment: WrapAlignment.center,
                        children: [
                          ElevatedButton.icon(
                            onPressed: _openSupplierCatalog,
                            icon: const Icon(
                              Icons.store_mall_directory_outlined,
                              size: 18,
                            ),
                            label: const Text('Katalog Supplier'),
                          ),
                          OutlinedButton.icon(
                            onPressed: catalogViewModel.isSubmitting
                                ? null
                                : _seedInitialCatalog,
                            icon: const Icon(
                              Icons.auto_awesome_outlined,
                              size: 18,
                            ),
                            label: const Text('Muat Koleksi Awal'),
                          ),
                          OutlinedButton.icon(
                            onPressed: () => _openForm(),
                            icon: const Icon(Icons.add_rounded, size: 18),
                            label: const Text('Tambah Produk'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            }

            if (visibleItems.isEmpty) {
              return const Center(
                child: Text('Produk tidak sesuai dengan filter saat ini.'),
              );
            }

            return RefreshIndicator(
              onRefresh: _loadData,
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
                itemCount: visibleItems.length + 1,
                separatorBuilder: (_, _) => const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  if (index == 0) {
                    return _buildActionSummaryCard(catalogViewModel);
                  }

                  final product = visibleItems[index - 1];
                  final outOfStock = product.stock <= 0;

                  return Card(
                    child: ListTile(
                      contentPadding: const EdgeInsets.all(12),
                      leading: ProductImageBox(
                        imageUrl: product.resolvedImageUrl,
                        imageBase64: product.imageBase64,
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
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${AppFormatters.formatRupiah(product.price)} • Stok: ${product.stock} • ${product.categoryName}',
                              style: const TextStyle(
                                color: AppColors.textSecondary,
                              ),
                            ),
                            if (!product.isActive || outOfStock) ...[
                              const SizedBox(height: 6),
                              Wrap(
                                spacing: 6,
                                children: [
                                  if (!product.isActive)
                                    _StatusTag(
                                      label: 'Nonaktif',
                                      color: AppColors.error,
                                    ),
                                  if (outOfStock)
                                    _StatusTag(
                                      label: 'Stok Habis',
                                      color: AppColors.primary,
                                    ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                      trailing: Wrap(
                        spacing: 4,
                        children: [
                          IconButton(
                            tooltip: 'Edit Produk',
                            onPressed: catalogViewModel.isSubmitting
                                ? null
                                : () => _openForm(product: product),
                            icon: const Icon(
                              Icons.edit_outlined,
                              color: AppColors.white,
                            ),
                          ),
                          IconButton(
                            tooltip: 'Hapus Produk',
                            onPressed: catalogViewModel.isSubmitting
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

  Widget _buildActionSummaryCard(CatalogViewModel catalogViewModel) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.secondary,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Total ${catalogViewModel.catalogProducts.length} produk toko',
                  style: const TextStyle(
                    color: AppColors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Aktif: ${catalogViewModel.activeCatalogProducts.length} • '
                  'Nonaktif: ${catalogViewModel.inactiveCount} • '
                  'Stok habis: ${catalogViewModel.outOfStockCount}',
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          OutlinedButton.icon(
            onPressed: _openSupplierCatalog,
            icon: const Icon(Icons.store_mall_directory_outlined, size: 18),
            label: const Text('Katalog Supplier'),
          ),
        ],
      ),
    );
  }
}

class _StatusTag extends StatelessWidget {
  const _StatusTag({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
