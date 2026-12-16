import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../models/catalog_product_model.dart';
import '../../models/product_model.dart';
import '../../viewmodels/product_viewmodel.dart';
import '../../widgets/error_banner.dart';
import '../../widgets/product_image_box.dart';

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
    final localProduct = widget.catalogProduct;

    if (localProduct != null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Detail Produk')),
        body: SafeArea(
          child: _buildContent(
            textTheme: textTheme,
            name: localProduct.name,
            categoryName: localProduct.categoryName,
            price: localProduct.price,
            stock: localProduct.stock,
            sku: localProduct.sku,
            weight: localProduct.weight,
            isActive: localProduct.isActive,
            description: localProduct.description,
            imageUrl: localProduct.resolvedImageUrl,
            imageBase64: localProduct.imageBase64,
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
      padding: const EdgeInsets.all(24),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AspectRatio(
                aspectRatio: 16 / 10,
                child: ProductImageBox(
                  imageUrl: imageUrl,
                  imageBase64: imageBase64,
                  borderRadius: 10,
                  iconSize: 64,
                ),
              ),
              const SizedBox(height: 16),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (categoryName != null && categoryName.isNotEmpty) ...[
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.secondary,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            categoryName,
                            style: textTheme.labelMedium?.copyWith(
                              color: AppColors.primary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],
                      Text(
                        name,
                        style: textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w800,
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
                      const Divider(height: 24, color: AppColors.border),
                      _DetailRow(
                        label: 'Ketersediaan',
                        value: inStock ? 'Tersedia ($stock)' : 'Stok habis',
                        valueColor: inStock
                            ? AppColors.success
                            : AppColors.error,
                      ),
                      if (sku != null) ...[
                        const SizedBox(height: 8),
                        _DetailRow(label: 'SKU', value: sku),
                      ],
                      if (weight != null) ...[
                        const SizedBox(height: 8),
                        _DetailRow(label: 'Berat', value: '$weight'),
                      ],
                      const SizedBox(height: 8),
                      _DetailRow(
                        label: 'Status',
                        value: isActive ? 'Aktif' : 'Nonaktif',
                      ),
                      const Divider(height: 24, color: AppColors.border),
                      Text(
                        'Deskripsi',
                        style: textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: AppColors.white,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        description ?? 'Belum ada deskripsi untuk produk ini.',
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
          width: 112,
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
              color: valueColor ?? AppColors.dark,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}
