import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../models/catalog_product_model.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../../viewmodels/catalog_viewmodel.dart';
import '../../viewmodels/category_viewmodel.dart';
import '../../widgets/error_banner.dart';
import '../../widgets/product_image_box.dart';

// STORE PRODUCT FORM PAGE (ADMIN ONLY)
class ProductFormScreen extends StatefulWidget {
  const ProductFormScreen({super.key, this.catalogProduct});

  final CatalogProductModel? catalogProduct;

  @override
  State<ProductFormScreen> createState() => _ProductFormScreenState();
}

class _ProductFormScreenState extends State<ProductFormScreen> {
  static const int _maxLocalImageBytes = 1536 * 1024;
  static const List<String> _defaultCategories = <String>[
    'Elektronik',
    'Peralatan Rumah',
    'Aksesoris',
  ];

  final _formKey = GlobalKey<FormState>();
  final _picker = ImagePicker();

  late final TextEditingController _nameController;
  late final TextEditingController _slugController;
  late final TextEditingController _skuController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _priceController;
  late final TextEditingController _stockController;
  late final TextEditingController _weightController;
  late final TextEditingController _imageUrlController;

  String _selectedCategoryName = 'Elektronik';
  bool _isActive = true;
  bool _slugEditedManually = false;

  Uint8List? _selectedImageBytes;
  String? _selectedImageFilename;
  String? _existingImageBase64;
  bool _clearExistingLocalImage = false;

  bool get _isEditMode => widget.catalogProduct != null;

  @override
  void initState() {
    super.initState();
    final p = widget.catalogProduct;
    _nameController = TextEditingController(text: p?.name ?? '');
    _slugController = TextEditingController(text: p?.slug ?? '');
    _skuController = TextEditingController(text: p?.sku ?? '');
    _descriptionController = TextEditingController(text: p?.description ?? '');
    _priceController = TextEditingController(
      text: p != null ? p.price.round().toString() : '',
    );
    _stockController = TextEditingController(
      text: p != null ? p.stock.toString() : '',
    );
    _weightController = TextEditingController(
      text: p?.weight != null ? p!.weight.toString() : '',
    );
    _imageUrlController = TextEditingController(text: p?.imageUrl ?? '');
    _selectedCategoryName = p?.categoryName ?? 'Elektronik';
    _isActive = p?.isActive ?? true;
    _slugEditedManually = _isEditMode;
    _existingImageBase64 = p?.imageBase64;

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      final catalogViewModel = context.read<CatalogViewModel>();
      final categoryViewModel = context.read<CategoryViewModel>();
      await catalogViewModel.loadCatalog();
      if (!mounted) return;
      if (categoryViewModel.categories.isEmpty) {
        await categoryViewModel.fetchCategories(fetchAllPages: true);
      }
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    _slugController.dispose();
    _skuController.dispose();
    _descriptionController.dispose();
    _priceController.dispose();
    _stockController.dispose();
    _weightController.dispose();
    _imageUrlController.dispose();
    super.dispose();
  }

  List<String> _buildCategoryOptions(
    CatalogViewModel catalogViewModel,
    CategoryViewModel categoryViewModel,
  ) {
    final options = <String>[];
    final seen = <String>{};

    void addOption(String value) {
      final trimmed = value.trim();
      if (trimmed.isNotEmpty && seen.add(trimmed.toLowerCase())) {
        options.add(trimmed);
      }
    }

    for (final catName in catalogViewModel.selectableCategoryNames) {
      addOption(catName);
    }
    for (final cat in categoryViewModel.electronicCategories) {
      addOption(cat.name);
    }
    for (final fallback in _defaultCategories) {
      addOption(fallback);
    }
    addOption(_selectedCategoryName);
    return options;
  }

  // IMAGE PICKER
  Future<void> _pickImage() async {
    try {
      final file = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 800,
        imageQuality: 78,
      );
      if (file == null || !mounted) return;
      final bytes = await file.readAsBytes();
      if (!mounted) return;

      final extension = file.name.contains('.')
          ? file.name.split('.').last.toLowerCase().trim()
          : '';
      const allowedExtensions = <String>['jpg', 'jpeg', 'png', 'webp'];
      if (!allowedExtensions.contains(extension)) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            const SnackBar(
              content: Text('Format gambar harus JPG, JPEG, PNG, atau WEBP.'),
              backgroundColor: AppColors.error,
            ),
          );
        return;
      }
      if (bytes.isEmpty) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            const SnackBar(
              content: Text('File gambar kosong atau tidak valid.'),
              backgroundColor: AppColors.error,
            ),
          );
        return;
      }
      if (bytes.length > _maxLocalImageBytes) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            const SnackBar(
              content: Text('Ukuran gambar maksimal 1.5 MB.'),
              backgroundColor: AppColors.error,
            ),
          );
        return;
      }

      setState(() {
        _selectedImageBytes = bytes;
        _selectedImageFilename = file.name;
        _clearExistingLocalImage = false;
      });
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Gagal memilih gambar produk.'),
            backgroundColor: AppColors.error,
          ),
        );
    }
  }

  // FORM SUBMISSION
  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final catalogViewModel = context.read<CatalogViewModel>();
    final categoryViewModel = context.read<CategoryViewModel>();

    int? matchedCategoryId;
    for (final cat in categoryViewModel.electronicCategories) {
      if (cat.name.toLowerCase() == _selectedCategoryName.toLowerCase()) {
        matchedCategoryId = cat.id;
        break;
      }
    }

    final price = double.parse(_priceController.text.trim());
    final stock = int.parse(_stockController.text.trim());
    final weight = double.tryParse(_weightController.text.trim());
    final slug = _slugController.text.trim().isNotEmpty
        ? _slugController.text.trim()
        : AppFormatters.toSlug(_nameController.text);
    final imageUrl = _imageUrlController.text.trim().isEmpty
        ? null
        : _imageUrlController.text.trim();
    final nextImageBase64 = _selectedImageBytes != null
        ? base64Encode(_selectedImageBytes!)
        : (_clearExistingLocalImage ? null : _existingImageBase64);

    final bool success;
    if (_isEditMode) {
      final updated = widget.catalogProduct!.copyWith(
        categoryId: matchedCategoryId ?? widget.catalogProduct!.categoryId,
        categoryName: _selectedCategoryName,
        name: _nameController.text.trim(),
        slug: slug,
        sku: _skuController.text.trim(),
        clearSku: _skuController.text.trim().isEmpty,
        description: _descriptionController.text.trim(),
        clearDescription: _descriptionController.text.trim().isEmpty,
        price: price,
        stock: stock,
        weight: weight,
        clearWeight: _weightController.text.trim().isEmpty,
        imageUrl: imageUrl,
        clearImageUrl: imageUrl == null,
        imageBase64: nextImageBase64,
        clearImageBase64: nextImageBase64 == null,
        isActive: _isActive,
      );
      success = await catalogViewModel.updateCatalogProduct(updated);
    } else {
      success = await catalogViewModel.addManualProduct(
        categoryId: matchedCategoryId,
        categoryName: _selectedCategoryName,
        name: _nameController.text,
        slug: slug,
        sku: _skuController.text,
        description: _descriptionController.text,
        price: price,
        stock: stock,
        weight: weight,
        imageUrl: imageUrl,
        imageBase64: nextImageBase64,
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
                    ? 'Produk berhasil diperbarui.'
                    : 'Produk berhasil ditambahkan.'),
          ),
          backgroundColor: AppColors.success,
        ),
      );
    Navigator.of(context).pop();
  }

  // PRODUCT FORM UI
  @override
  Widget build(BuildContext context) {
    final isAdmin =
        context.watch<AuthViewModel>().currentUser?.isStoreOwner ?? false;

    if (!isAdmin) {
      return Scaffold(
        appBar: AppBar(
          title: Text(_isEditMode ? 'Edit Produk' : 'Tambah Produk'),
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
        title: Text(_isEditMode ? 'Edit Produk' : 'Tambah Produk'),
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 540),
              child: Consumer2<CatalogViewModel, CategoryViewModel>(
                builder: (context, catalogViewModel, categoryViewModel, _) {
                  final categories = _buildCategoryOptions(
                    catalogViewModel,
                    categoryViewModel,
                  );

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
                            _buildImageSection(),
                            const SizedBox(height: 14),
                            TextFormField(
                              controller: _imageUrlController,
                              enabled: !catalogViewModel.isSubmitting,
                              decoration: const InputDecoration(
                                labelText: 'URL Gambar (Opsional)',
                                hintText: 'https://...',
                              ),
                              onChanged: (_) => setState(() {}),
                            ),
                            const SizedBox(height: 14),
                            DropdownButtonFormField<String>(
                              initialValue:
                                  categories.contains(_selectedCategoryName)
                                  ? _selectedCategoryName
                                  : categories.first,
                              validator: (val) => (val == null || val.isEmpty)
                                  ? 'Kategori produk wajib dipilih.'
                                  : null,
                              decoration: const InputDecoration(
                                labelText: 'Kategori',
                              ),
                              items: categories
                                  .map(
                                    (c) => DropdownMenuItem<String>(
                                      value: c,
                                      child: Text(c),
                                    ),
                                  )
                                  .toList(),
                              onChanged: catalogViewModel.isSubmitting
                                  ? null
                                  : (value) {
                                      if (value == null) return;
                                      setState(() {
                                        _selectedCategoryName = value;
                                      });
                                    },
                            ),
                            const SizedBox(height: 14),
                            TextFormField(
                              controller: _nameController,
                              enabled: !catalogViewModel.isSubmitting,
                              validator: (val) =>
                                  (val == null || val.trim().isEmpty)
                                  ? 'Nama produk wajib diisi.'
                                  : null,
                              onChanged: (value) {
                                if (!_slugEditedManually) {
                                  _slugController.text = AppFormatters.toSlug(
                                    value,
                                  );
                                }
                              },
                              decoration: const InputDecoration(
                                labelText: 'Nama Produk',
                                hintText: 'Contoh: Kipas Angin Meja',
                              ),
                            ),
                            const SizedBox(height: 14),
                            TextFormField(
                              controller: _slugController,
                              enabled: !catalogViewModel.isSubmitting,
                              onChanged: (_) => _slugEditedManually = true,
                              validator: (val) =>
                                  (val == null || val.trim().isEmpty)
                                  ? 'Slug produk wajib diisi.'
                                  : null,
                              decoration: const InputDecoration(
                                labelText: 'Slug',
                                hintText: 'contoh: kipas-angin-meja',
                              ),
                            ),
                            const SizedBox(height: 14),
                            TextFormField(
                              controller: _skuController,
                              enabled: !catalogViewModel.isSubmitting,
                              decoration: const InputDecoration(
                                labelText: 'SKU (Opsional)',
                                hintText: 'Contoh: ELK-001',
                              ),
                            ),
                            const SizedBox(height: 14),
                            Row(
                              children: [
                                Expanded(
                                  child: TextFormField(
                                    controller: _priceController,
                                    keyboardType: TextInputType.number,
                                    enabled: !catalogViewModel.isSubmitting,
                                    validator: (val) {
                                      final parsed = double.tryParse(
                                        val?.trim() ?? '',
                                      );
                                      if (parsed == null || parsed < 0) {
                                        return 'Harga tidak valid.';
                                      }
                                      return null;
                                    },
                                    decoration: const InputDecoration(
                                      labelText: 'Harga (Rp)',
                                      hintText: '250000',
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: TextFormField(
                                    controller: _stockController,
                                    keyboardType: TextInputType.number,
                                    enabled: !catalogViewModel.isSubmitting,
                                    validator: (val) {
                                      final parsed = int.tryParse(
                                        val?.trim() ?? '',
                                      );
                                      if (parsed == null || parsed < 0) {
                                        return 'Stok tidak valid.';
                                      }
                                      return null;
                                    },
                                    decoration: const InputDecoration(
                                      labelText: 'Stok',
                                      hintText: '15',
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            TextFormField(
                              controller: _weightController,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              enabled: !catalogViewModel.isSubmitting,
                              validator: (val) {
                                final trimmed = val?.trim() ?? '';
                                if (trimmed.isEmpty) return null;
                                final parsed = double.tryParse(trimmed);
                                if (parsed == null || parsed < 0) {
                                  return 'Berat harus berupa angka valid.';
                                }
                                return null;
                              },
                              decoration: const InputDecoration(
                                labelText: 'Berat (Opsional)',
                                hintText: '500',
                              ),
                            ),
                            const SizedBox(height: 14),
                            TextFormField(
                              controller: _descriptionController,
                              maxLines: 3,
                              enabled: !catalogViewModel.isSubmitting,
                              decoration: const InputDecoration(
                                labelText: 'Deskripsi (Opsional)',
                                hintText: 'Deskripsi singkat produk...',
                              ),
                            ),
                            const SizedBox(height: 8),
                            SwitchListTile(
                              contentPadding: EdgeInsets.zero,
                              title: const Text('Produk Aktif'),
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
                                            : 'Simpan Produk',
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

  // IMAGE PREVIEW SECTION
  Widget _buildImageSection() {
    final activeBase64 = _clearExistingLocalImage ? null : _existingImageBase64;
    final hasLocalImage = _selectedImageBytes != null || activeBase64 != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_selectedImageBytes != null)
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.memory(
              _selectedImageBytes!,
              height: 160,
              fit: BoxFit.cover,
            ),
          )
        else
          SizedBox(
            height: 140,
            child: ProductImageBox(
              imageUrl: _imageUrlController.text.trim(),
              imageBase64: activeBase64,
            ),
          ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            OutlinedButton.icon(
              onPressed: _pickImage,
              icon: const Icon(Icons.image_outlined),
              label: Text(
                _selectedImageFilename != null
                    ? 'Ganti Gambar ($_selectedImageFilename)'
                    : 'Pilih Gambar',
              ),
            ),
            if (hasLocalImage)
              TextButton.icon(
                onPressed: () {
                  setState(() {
                    _selectedImageBytes = null;
                    _selectedImageFilename = null;
                    _clearExistingLocalImage = true;
                  });
                },
                icon: const Icon(Icons.delete_outline),
                label: const Text('Hapus Gambar'),
              ),
          ],
        ),
      ],
    );
  }
}
