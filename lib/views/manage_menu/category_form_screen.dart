import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../models/catalog_category_model.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../../viewmodels/catalog_viewmodel.dart';
import '../../widgets/error_banner.dart';

// STORE CATEGORY FORM PAGE (ADMIN ONLY)
class CategoryFormScreen extends StatefulWidget {
  const CategoryFormScreen({super.key, this.category});

  final CatalogCategoryModel? category;

  @override
  State<CategoryFormScreen> createState() => _CategoryFormScreenState();
}

class _CategoryFormScreenState extends State<CategoryFormScreen> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _nameController;
  late final TextEditingController _slugController;
  late final TextEditingController _descriptionController;
  bool _isActive = true;
  bool _slugEditedManually = false;

  bool get _isEditMode => widget.category != null;

  @override
  void initState() {
    super.initState();
    final c = widget.category;
    _nameController = TextEditingController(text: c?.name ?? '');
    _slugController = TextEditingController(text: c?.slug ?? '');
    _descriptionController = TextEditingController(text: c?.description ?? '');
    _isActive = c?.isActive ?? true;
    _slugEditedManually = _isEditMode;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _slugController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final catalogViewModel = context.read<CatalogViewModel>();
    final slug = _slugController.text.trim().isNotEmpty
        ? _slugController.text.trim()
        : AppFormatters.toSlug(_nameController.text);

    final bool success;
    if (_isEditMode) {
      success = await catalogViewModel.updateStoreCategory(
        widget.category!.id,
        name: _nameController.text,
        slug: slug,
        description: _descriptionController.text,
        isActive: _isActive,
      );
    } else {
      success = await catalogViewModel.addStoreCategory(
        name: _nameController.text,
        slug: slug,
        description: _descriptionController.text,
        isActive: _isActive,
      );
    }

    if (!mounted || !success) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            catalogViewModel.successMessage ??
                (_isEditMode
                    ? 'Kategori berhasil diperbarui.'
                    : 'Kategori berhasil ditambahkan.'),
          ),
          backgroundColor: AppColors.success,
        ),
      );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final isAdmin =
        context.watch<AuthViewModel>().currentUser?.isStoreOwner ?? false;

    if (!isAdmin) {
      return Scaffold(
        appBar: AppBar(
          title: Text(_isEditMode ? 'Edit Kategori' : 'Tambah Kategori'),
        ),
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
        title: Text(_isEditMode ? 'Edit Kategori' : 'Tambah Kategori'),
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 500),
              child: Consumer<CatalogViewModel>(
                builder: (context, catalogViewModel, _) {
                  return Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (catalogViewModel.errorMessage != null) ...[
                              ErrorBanner(
                                message: catalogViewModel.errorMessage!,
                              ),
                              const SizedBox(height: 16),
                            ],
                            TextFormField(
                              controller: _nameController,
                              enabled: !catalogViewModel.isSubmitting,
                              validator: (val) =>
                                  (val == null || val.trim().isEmpty)
                                  ? 'Nama kategori wajib diisi.'
                                  : null,
                              onChanged: (value) {
                                if (!_slugEditedManually) {
                                  _slugController.text = AppFormatters.toSlug(
                                    value,
                                  );
                                }
                              },
                              decoration: const InputDecoration(
                                labelText: 'Nama Kategori',
                                hintText: 'Contoh: Aksesoris Komputer',
                              ),
                            ),
                            const SizedBox(height: 14),
                            TextFormField(
                              controller: _slugController,
                              enabled: !catalogViewModel.isSubmitting,
                              onChanged: (_) => _slugEditedManually = true,
                              validator: (val) =>
                                  (val == null || val.trim().isEmpty)
                                  ? 'Slug kategori wajib diisi.'
                                  : null,
                              decoration: const InputDecoration(
                                labelText: 'Slug',
                                hintText: 'contoh: aksesoris-komputer',
                              ),
                            ),
                            const SizedBox(height: 14),
                            TextFormField(
                              controller: _descriptionController,
                              maxLines: 3,
                              enabled: !catalogViewModel.isSubmitting,
                              decoration: const InputDecoration(
                                labelText: 'Deskripsi (Opsional)',
                                hintText: 'Deskripsi singkat kategori...',
                              ),
                            ),
                            const SizedBox(height: 8),
                            SwitchListTile(
                              contentPadding: EdgeInsets.zero,
                              title: const Text('Kategori Aktif'),
                              value: _isActive,
                              activeThumbColor: AppColors.primary,
                              onChanged: catalogViewModel.isSubmitting
                                  ? null
                                  : (value) {
                                      setState(() {
                                        _isActive = value;
                                      });
                                    },
                            ),
                            const SizedBox(height: 16),
                            SizedBox(
                              height: 48,
                              child: ElevatedButton(
                                onPressed: catalogViewModel.isSubmitting
                                    ? null
                                    : _submit,
                                child: catalogViewModel.isSubmitting
                                    ? const SizedBox(
                                        width: 22,
                                        height: 22,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2.5,
                                          color: AppColors.white,
                                        ),
                                      )
                                    : Text(
                                        _isEditMode
                                            ? 'Simpan Perubahan'
                                            : 'Tambah Kategori',
                                      ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}
