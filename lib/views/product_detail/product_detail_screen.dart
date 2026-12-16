import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../models/catalog_product_model.dart';
import '../../models/product_model.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../../viewmodels/catalog_viewmodel.dart';
import '../../viewmodels/product_viewmodel.dart';
import '../../widgets/error_banner.dart';
import '../../widgets/product_image_box.dart';
import '../manage_menu/product_form_screen.dart';

// PRODUCT DETAIL PAGE
class ProductDetailScreen extends StatefulWidget {
  const ProductDetailScreen({
    super.key,
    this.catalogProduct,
    this.productId,
    this.initialProduct,
  }) : assert(catalogProduct != null || productId != null);

  final CatalogProductModel? catalogProduct;
  final int? productId;
  final ProductModel? initialProduct;

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  @override
  void initState() {
    super.initState();
    if (widget.catalogProduct == null && widget.productId != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        context.read<ProductViewModel>().fetchProductDetail(
          widget.productId!,
          initialProduct: widget.initialProduct,
        );
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final isAdmin =
        context.watch<AuthViewModel>().currentUser?.isStoreOwner ?? false;

    if (widget.catalogProduct != null) {
      final liveProduct =
          context.watch<CatalogViewModel>().findById(
            widget.catalogProduct!.id,
          ) ??
          widget.catalogProduct!;

      return Scaffold(
        appBar: AppBar(
          title: const Text('Detail Produk'),
          actions: [
            if (isAdmin)
              IconButton(
                tooltip: 'Edit Produk',
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) =>
                          ProductFormScreen(catalogProduct: liveProduct),
                    ),
                  );
                },
                icon: const Icon(Icons.edit_outlined),
              ),
          ],
        ),
        body: SafeArea(
          child: _buildContent(
            textTheme: textTheme,
            name: liveProduct.name,
            categoryName: liveProduct.categoryName,
            price: liveProduct.price,
            stock: liveProduct.stock,
            sku: liveProduct.sku,
            weight: liveProduct.weight,
            isActive: liveProduct.isActive,
            description: liveProduct.description,
            imageUrl: liveProduct.resolvedImageUrl,
            imageBase64: liveProduct.imageBase64,
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Detail Produk')),
      body: SafeArea(
        child: Consumer<ProductViewModel>(
          builder: (context, productViewModel, _) {
            final product = productViewModel.selectedProduct;

            if (productViewModel.isDetailLoading && product == null) {
              return const Center(
                child: CircularProgressIndicator(color: AppColors.primary),
              );
            }

            if (product == null) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ErrorBanner(
                        message:
                            productViewModel.detailErrorMessage ??
                            'Detail produk tidak ditemukan.',
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton.icon(
                        onPressed: () => productViewModel.fetchProductDetail(
                          widget.productId!,
                          initialProduct: widget.initialProduct,
                        ),
                        icon: const Icon(Icons.refresh_rounded),
                        label: const Text('Coba Lagi'),
                      ),
                    ],
                  ),
                ),
              );
            }

            return Column(
              children: [
                if (productViewModel.isDetailLoading)
                  const LinearProgressIndicator(color: AppColors.primary),
                if (productViewModel.detailErrorMessage != null)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 12, 24, 0),
                    child: ErrorBanner(
                      message: productViewModel.detailErrorMessage!,
                    ),
                  ),
                Expanded(
                  child: _buildContent(
                    textTheme: textTheme,
                    name: product.name,
                    categoryName: product.category?.name,
                    price: product.price,
                    stock: product.stock,
                    sku: product.sku,
                    weight: product.weight,
                    isActive: product.isActive,
                    description: product.description,
                    imageUrl: product.resolvedImageUrl,
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildContent({
    required TextTheme textTheme,
    required String name,
    required String? categoryName,
    required double price,
    required int stock,
    required String? sku,
    required double? weight,
    required bool isActive,
    required String? description,
    required String? imageUrl,
    String? imageBase64,
  }) {
    final inStock = stock > 0;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AspectRatio(
                aspectRatio: 16 / 10,
                child: ProductImageBox(
                  imageUrl: imageUrl,
                  imageBase64: imageBase64,
                  borderRadius: 12,
                  iconSize: 64,
                ),
              ),
              const SizedBox(height: 20),
              if (categoryName != null && categoryName.isNotEmpty)
                Align(
                  alignment: Alignment.centerLeft,
                  child: Chip(label: Text(categoryName)),
                ),
              const SizedBox(height: 8),
              Text(
                name,
                style: textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: AppColors.white,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                AppFormatters.formatRupiah(price),
                style: textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: 16),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _DetailRow(
                        label: 'Ketersediaan',
                        value: inStock ? 'Tersedia ($stock)' : 'Stok habis',
                        valueColor: inStock
                            ? AppColors.success
                            : AppColors.error,
                      ),
                      if (sku != null) ...[
                        const Divider(height: 20),
                        _DetailRow(label: 'SKU', value: sku),
                      ],
                      if (weight != null) ...[
                        const Divider(height: 20),
                        _DetailRow(label: 'Berat', value: '$weight'),
                      ],
                      const Divider(height: 20),
                      _DetailRow(
                        label: 'Status',
                        value: isActive ? 'Aktif' : 'Nonaktif',
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Deskripsi Produk',
                        style: textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: AppColors.white,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        description ??
                            'Belum ada deskripsi untuk produk ini.',
                        style: textTheme.bodyMedium?.copyWith(
                          color: AppColors.textSecondary,
                          height: 1.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// DETAIL METADATA ROW
class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value, this.valueColor});

  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 118,
          child: Text(
            label,
            style: textTheme.bodySmall?.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: textTheme.bodyMedium?.copyWith(
              color: valueColor ?? AppColors.white,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}
