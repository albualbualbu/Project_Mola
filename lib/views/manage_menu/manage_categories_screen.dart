import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../models/catalog_category_model.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../../viewmodels/catalog_viewmodel.dart';
import '../../widgets/error_banner.dart';
import 'category_form_screen.dart';

// STORE CATEGORY MANAGEMENT PAGE (ADMIN ONLY)
class ManageCategoriesScreen extends StatefulWidget {
  const ManageCategoriesScreen({super.key});

  @override
  State<ManageCategoriesScreen> createState() => _ManageCategoriesScreenState();
}

class _ManageCategoriesScreenState extends State<ManageCategoriesScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<CatalogViewModel>().loadCatalog();
    });
  }

  Future<void> _openForm({CatalogCategoryModel? category}) async {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    final catalogViewModel = context.read<CatalogViewModel>();
    catalogViewModel.clearMessages();
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => CategoryFormScreen(category: category),
      ),
    );
    if (!mounted) return;
    catalogViewModel.clearMessages();
  }

  Future<void> _confirmDelete(CatalogCategoryModel category) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus Kategori'),
        content: Text(
          'Yakin ingin menghapus kategori "${category.name}"?\n'
          'Kategori yang masih memiliki produk tidak dapat dihapus.',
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
    final success = await catalogViewModel.deleteStoreCategory(category.id);

    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            success
                ? (catalogViewModel.successMessage ??
                      'Kategori berhasil dihapus.')
                : (catalogViewModel.errorMessage ??
                      'Gagal menghapus kategori.'),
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
        appBar: AppBar(title: const Text('Kelola Kategori')),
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
        title: const Text('Kelola Kategori'),
        actions: [
          IconButton(
            tooltip: 'Muat Ulang',
            onPressed: () =>
                context.read<CatalogViewModel>().loadCatalog(forceReload: true),
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.white,
        onPressed: () => _openForm(),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Tambah Kategori'),
      ),
      body: SafeArea(
        child: Consumer<CatalogViewModel>(
          builder: (context, catalogViewModel, _) {
            final categories = catalogViewModel.storeCategories;

            if (catalogViewModel.isLoading && !catalogViewModel.hasLoaded) {
              return const Center(
                child: CircularProgressIndicator(color: AppColors.primary),
              );
            }

            if (categories.isEmpty) {
              return const Center(
                child: Text('Belum ada kategori tersedia.'),
              );
            }

            return RefreshIndicator(
              onRefresh: () => catalogViewModel.loadCatalog(forceReload: true),
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
                itemCount: categories.length,
                separatorBuilder: (_, _) => const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  final category = categories[index];
                  final productCount = catalogViewModel.productCountInCategory(
                    category.name,
                  );

                  return Card(
                    child: ListTile(
                      contentPadding: const EdgeInsets.all(14),
                      title: Row(
                        children: [
                          Expanded(
                            child: Text(
                              category.name,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          if (!category.isActive)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.error.withValues(alpha: 0.18),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: const Text(
                                'Nonaktif',
                                style: TextStyle(
                                  color: AppColors.error,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                        ],
                      ),
                      subtitle: Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          '${category.description ?? category.slug} • $productCount produk',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                      trailing: Wrap(
                        spacing: 4,
                        children: [
                          IconButton(
                            tooltip: 'Edit Kategori',
                            onPressed: catalogViewModel.isSubmitting
                                ? null
                                : () => _openForm(category: category),
                            icon: const Icon(
                              Icons.edit_outlined,
                              color: AppColors.white,
                            ),
                          ),
                          IconButton(
                            tooltip: 'Hapus Kategori',
                            onPressed: catalogViewModel.isSubmitting
                                ? null
                                : () => _confirmDelete(category),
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
