import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../models/category_model.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../../viewmodels/category_viewmodel.dart';
import '../../widgets/error_banner.dart';
import 'category_form_screen.dart';

// CATEGORY MANAGEMENT PAGE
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
      context.read<CategoryViewModel>().fetchCategories(fetchAllPages: true);
    });
  }

  // CATEGORY ACTIONS (FORM & DELETE)
  Future<void> _openForm({CategoryModel? category}) async {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    final categoryViewModel = context.read<CategoryViewModel>();
    categoryViewModel.clearMessages();
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => CategoryFormScreen(category: category),
      ),
    );
    if (!mounted) return;
    categoryViewModel.clearMessages();
  }

  Future<void> _confirmDelete(CategoryModel category) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus Kategori'),
        content: Text(
          'Yakin ingin menghapus kategori "${category.name}"?\n'
          'Catatan: Kategori yang masih memiliki produk tidak dapat dihapus.',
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

    final categoryViewModel = context.read<CategoryViewModel>();
    final success = await categoryViewModel.deleteCategory(category.id);

    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            success
                ? (categoryViewModel.successMessage ??
                      'Kategori berhasil dihapus.')
                : (categoryViewModel.errorMessage ??
                      'Gagal menghapus kategori.'),
          ),
          backgroundColor: success ? AppColors.success : AppColors.error,
        ),
      );
  }

  // CATEGORY LIST UI
  @override
  Widget build(BuildContext context) {
    final isStoreOwner =
        context.watch<AuthViewModel>().currentUser?.isStoreOwner ?? false;

    if (!isStoreOwner) {
      return Scaffold(
        appBar: AppBar(title: const Text('Kelola Kategori')),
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
        title: const Text('Kelola Kategori'),
        actions: [
          IconButton(
            tooltip: 'Muat Ulang',
            onPressed: () => context.read<CategoryViewModel>().fetchCategories(
              fetchAllPages: true,
            ),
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
        child: Consumer<CategoryViewModel>(
          builder: (context, categoryViewModel, _) {
            final electronicCategories = categoryViewModel.electronicCategories;

            if (categoryViewModel.isLoading && electronicCategories.isEmpty) {
              return const Center(
                child: CircularProgressIndicator(color: AppColors.primary),
              );
            }

            if (categoryViewModel.errorMessage != null &&
                electronicCategories.isEmpty) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ErrorBanner(message: categoryViewModel.errorMessage!),
                      const SizedBox(height: 16),
                      ElevatedButton.icon(
                        onPressed: () => categoryViewModel.fetchCategories(
                          fetchAllPages: true,
                        ),
                        icon: const Icon(Icons.refresh_rounded),
                        label: const Text('Coba Lagi'),
                      ),
                    ],
                  ),
                ),
              );
            }

            if (electronicCategories.isEmpty) {
              return const Center(
                child: Text('Belum ada kategori elektronik tersedia.'),
              );
            }

            return RefreshIndicator(
              onRefresh: () =>
                  categoryViewModel.fetchCategories(fetchAllPages: true),
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
                itemCount:
                    electronicCategories.length +
                    (categoryViewModel.hasNextPage ? 1 : 0),
                separatorBuilder: (_, _) => const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  if (index >= electronicCategories.length) {
                    return Center(
                      child: OutlinedButton(
                        onPressed: categoryViewModel.isLoadingMore
                            ? null
                            : categoryViewModel.loadMoreCategories,
                        child: categoryViewModel.isLoadingMore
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

                  final category = electronicCategories[index];
                  return Card(
                    child: ListTile(
                      contentPadding: const EdgeInsets.all(14),
                      title: Text(
                        category.name,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          category.description ?? category.slug,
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
                            onPressed: categoryViewModel.isSubmitting
                                ? null
                                : () => _openForm(category: category),
                            icon: const Icon(
                              Icons.edit_outlined,
                              color: AppColors.white,
                            ),
                          ),
                          IconButton(
                            tooltip: 'Hapus Kategori',
                            onPressed: categoryViewModel.isSubmitting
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
