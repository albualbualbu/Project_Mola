import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../models/product_model.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../../viewmodels/category_viewmodel.dart';
import '../../viewmodels/product_viewmodel.dart';
import '../../widgets/error_banner.dart';
import '../../widgets/product_image_box.dart';

// PRODUCT MANAGEMENT FORM PAGE
class ProductFormScreen extends StatefulWidget {
  const ProductFormScreen({super.key, this.product});

  final ProductModel? product;

  @override
  State<ProductFormScreen> createState() => _ProductFormScreenState();
}

class _ProductFormScreenState extends State<ProductFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _picker = ImagePicker();

  late final TextEditingController _nameController;
  late final TextEditingController _slugController;
  late final TextEditingController _skuController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _priceController;
  late final TextEditingController _stockController;
  late final TextEditingController _weightController;

  int? _selectedCategoryId;
  bool _isActive = true;
  bool _slugEditedManually = false;

  Uint8List? _selectedImageBytes;
  String? _selectedImageFilename;

  bool get _isEditMode => widget.product != null;

  @override
  void initState() {
    super.initState();
    final p = widget.product;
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
    _selectedCategoryId = p?.category?.id;
    _isActive = p?.isActive ?? true;
    _slugEditedManually = _isEditMode;

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      final categoryViewModel = context.read<CategoryViewModel>();
      if (categoryViewModel.categories.isEmpty) {
        await categoryViewModel.fetchCategories(fetchAllPages: true);
      }
      if (!mounted) return;
      final allowedCategories = categoryViewModel.electronicCategories;
      final currentIsAllowed = allowedCategories.any(
        (category) => category.id == _selectedCategoryId,
      );
      if (!currentIsAllowed && allowedCategories.isNotEmpty) {
        setState(() {
          _selectedCategoryId = allowedCategories.first.id;
        });
      } else if (!currentIsAllowed) {
        setState(() {
          _selectedCategoryId = null;
        });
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
    super.dispose();
  }

  // IMAGE PICKER
  Future<void> _pickImage() async {
    try {
      final file = await _picker.pickImage(source: ImageSource.gallery);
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

      setState(() {
        _selectedImageBytes = bytes;
        _selectedImageFilename = file.name;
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

    if (_selectedCategoryId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Pilih kategori produk terlebih dahulu.'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    final productViewModel = context.read<ProductViewModel>();
    final price = double.parse(_priceController.text.trim());
    final stock = int.parse(_stockController.text.trim());
    final weight = double.tryParse(_weightController.text.trim());
    final slug = _slugController.text.trim().isNotEmpty
        ? _slugController.text.trim()
        : AppFormatters.toSlug(_nameController.text);

    final bool success;
    if (_isEditMode) {
      success = await productViewModel.updateProduct(
        widget.product!.id,
        categoryId: _selectedCategoryId,
        name: _nameController.text,
        slug: slug,
        sku: _skuController.text,
        description: _descriptionController.text,
        price: price,
        stock: stock,
        weight: weight,
        isActive: _isActive,
        imageBytes: _selectedImageBytes,
        imageFilename: _selectedImageFilename,
      );
    } else {
      success = await productViewModel.createProduct(
        categoryId: _selectedCategoryId!,
        name: _nameController.text,
        slug: slug,
        sku: _skuController.text,
        description: _descriptionController.text,
        price: price,
        stock: stock,
        weight: weight,
        isActive: _isActive,
        imageBytes: _selectedImageBytes,
        imageFilename: _selectedImageFilename,
      );
    }

    if (!mounted || !success) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            productViewModel.successMessage ??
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
    final isStoreOwner =
        context.watch<AuthViewModel>().currentUser?.isStoreOwner ?? false;

    if (!isStoreOwner) {
      return Scaffold(
        appBar: AppBar(
          title: Text(_isEditMode ? 'Edit Produk' : 'Tambah Produk'),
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
        title: Text(_isEditMode ? 'Edit Produk' : 'Tambah Produk'),
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 540),
              child: Consumer2<ProductViewModel, CategoryViewModel>(
                builder: (context, productViewModel, categoryViewModel, _) {
                  final categories = categoryViewModel.electronicCategories;

                  return Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (productViewModel.errorMessage != null) ...[
                              ErrorBanner(
                                message: productViewModel.errorMessage!,
                              ),
                              const SizedBox(height: 16),
                            ],
                            _buildImageSection(),
                            const SizedBox(height: 16),
                            DropdownButtonFormField<int>(
                              initialValue:
                                  categories.any(
                                    (c) => c.id == _selectedCategoryId,
                                  )
                                  ? _selectedCategoryId
                                  : null,
                              validator: (val) => val == null
                                  ? 'Kategori produk wajib dipilih.'
                                  : null,
                              decoration: const InputDecoration(
                                labelText: 'Kategori',
                              ),
                              items: categories
                                  .map(
                                    (c) => DropdownMenuItem<int>(
                                      value: c.id,
                                      child: Text(c.name),
                                    ),
                                  )
                                  .toList(),
                              onChanged: productViewModel.isSubmitting
                                  ? null
                                  : (value) {
                                      setState(() {
                                        _selectedCategoryId = value;
                                      });
                                    },
                            ),
                            const SizedBox(height: 14),
                            TextFormField(
                              controller: _nameController,
                              enabled: !productViewModel.isSubmitting,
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
                              enabled: !productViewModel.isSubmitting,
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
                              enabled: !productViewModel.isSubmitting,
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
                                    enabled: !productViewModel.isSubmitting,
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
                                      hintText: '3500',
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: TextFormField(
                                    controller: _stockController,
                                    keyboardType: TextInputType.number,
                                    enabled: !productViewModel.isSubmitting,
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
                                      hintText: '20',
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
                              enabled: !productViewModel.isSubmitting,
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
                                hintText: '0.08',
                              ),
                            ),
                            const SizedBox(height: 14),
                            TextFormField(
                              controller: _descriptionController,
                              maxLines: 3,
                              enabled: !productViewModel.isSubmitting,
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
                              onChanged: productViewModel.isSubmitting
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
                                onPressed: productViewModel.isSubmitting
                                    ? null
                                    : _submit,
                                child: productViewModel.isSubmitting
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
                                            : 'Tambah Produk',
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
            child: ProductImageBox(imageUrl: widget.product?.resolvedImageUrl),
          ),
        const SizedBox(height: 10),
        OutlinedButton.icon(
          onPressed: _pickImage,
          icon: const Icon(Icons.image_outlined),
          label: Text(
            _selectedImageFilename != null
                ? 'Ganti Gambar ($_selectedImageFilename)'
                : 'Pilih Gambar Produk',
          ),
        ),
      ],
    );
  }
}
