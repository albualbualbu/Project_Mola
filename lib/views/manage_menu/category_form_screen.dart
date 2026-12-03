import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../models/category_model.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../../viewmodels/category_viewmodel.dart';
import '../../widgets/error_banner.dart';

// CATEGORY MANAGEMENT FORM PAGE
class CategoryFormScreen extends StatefulWidget {
  const CategoryFormScreen({super.key, this.category});

  final CategoryModel? category;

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

  // FORM SUBMISSION
  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final categoryViewModel = context.read<CategoryViewModel>();
    final slug = _slugController.text.trim().isNotEmpty
        ? _slugController.text.trim()
        : AppFormatters.toSlug(_nameController.text);

    final candidateCategory = CategoryModel(
      id: widget.category?.id ?? 0,
      name: _nameController.text.trim(),
      slug: slug,
      description: _descriptionController.text.trim(),
    );
    if (!candidateCategory.isRelevantToElectronics) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text(
              'Kategori harus relevan dengan produk elektronik, aksesoris, atau peralatan rumah.',
            ),
            backgroundColor: AppColors.error,
          ),
        );
      return;
    }

    final bool success;
    if (_isEditMode) {
      success = await categoryViewModel.updateCategory(
        widget.category!.id,
        name: _nameController.text,
        slug: slug,
        description: _descriptionController.text,
        isActive: _isActive,
      );
    } else {
      success = await categoryViewModel.createCategory(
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
            categoryViewModel.successMessage ??
                (_isEditMode
                    ? 'Kategori berhasil diperbarui.'
                    : 'Kategori berhasil ditambahkan.'),
          ),
          backgroundColor: AppColors.success,
        ),
      );
    Navigator.of(context).pop();
  }

  // CATEGORY FORM UI
  @override
  Widget build(BuildContext context) {
    final isStoreOwner =
        context.watch<AuthViewModel>().currentUser?.isStoreOwner ?? false;

    if (!isStoreOwner) {
      return Scaffold(
        appBar: AppBar(
          title: Text(_isEditMode ? 'Edit Kategori' : 'Tambah Kategori'),
        ),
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
        title: Text(_isEditMode ? 'Edit Kategori' : 'Tambah Kategori'),
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 500),
              child: Consumer<CategoryViewModel>(
                builder: (context, categoryViewModel, _) {
                  return Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (categoryViewModel.errorMessage != null) ...[
                              ErrorBanner(
                                message: categoryViewModel.errorMessage!,
                              ),
                              const SizedBox(height: 16),
                            ],
                            TextFormField(
                              controller: _nameController,
                              enabled: !categoryViewModel.isSubmitting,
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
                              enabled: !categoryViewModel.isSubmitting,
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
                              enabled: !categoryViewModel.isSubmitting,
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
                              onChanged: categoryViewModel.isSubmitting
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
                                onPressed: categoryViewModel.isSubmitting
                                    ? null
                                    : _submit,
                                child: categoryViewModel.isSubmitting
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
