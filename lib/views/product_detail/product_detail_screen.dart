import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../models/product_model.dart';
import '../../viewmodels/product_viewmodel.dart';
import '../../widgets/error_banner.dart';
import '../../widgets/product_image_box.dart';

// PRODUCT DETAIL PAGE
class ProductDetailScreen extends StatefulWidget {
  const ProductDetailScreen({
    super.key,
    required this.productId,
    this.initialProduct,
  });

  final int productId;
  final ProductModel? initialProduct;

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<ProductViewModel>().fetchProductDetail(
        widget.productId,
        initialProduct: widget.initialProduct,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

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
                          widget.productId,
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

            final inStock = product.stock > 0;

            return SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 600),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (productViewModel.isDetailLoading) ...[
                        const LinearProgressIndicator(color: AppColors.primary),
                        const SizedBox(height: 12),
                      ],
                      if (productViewModel.detailErrorMessage != null) ...[
                        ErrorBanner(
                          message: productViewModel.detailErrorMessage!,
                        ),
                        const SizedBox(height: 12),
                      ],
                      AspectRatio(
                        aspectRatio: 16 / 10,
                        child: ProductImageBox(
                          imageUrl: product.resolvedImageUrl,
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
                              if (product.category != null) ...[
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.surfaceSoft,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    product.category!.name,
                                    style: textTheme.labelMedium?.copyWith(
                                      color: AppColors.primary,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 10),
                              ],
                              Text(
                                product.name,
                                style: textTheme.headlineSmall?.copyWith(
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.white,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                AppFormatters.formatRupiah(product.price),
                                style: textTheme.titleLarge?.copyWith(
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.primary,
                                ),
                              ),
                              const Divider(
                                height: 24,
                                color: AppColors.border,
                              ),
                              _DetailRow(
                                label: 'Ketersediaan',
                                value: inStock
                                    ? 'Tersedia (${product.stock})'
                                    : 'Stok habis',
                                valueColor: inStock
                                    ? AppColors.success
                                    : AppColors.error,
                              ),
                              if (product.sku != null) ...[
                                const SizedBox(height: 8),
                                _DetailRow(label: 'SKU', value: product.sku!),
                              ],
                              if (product.weight != null) ...[
                                const SizedBox(height: 8),
                                _DetailRow(
                                  label: 'Berat',
                                  value: '${product.weight}',
                                ),
                              ],
                              const SizedBox(height: 8),
                              _DetailRow(
                                label: 'Status',
                                value: product.isActive ? 'Aktif' : 'Nonaktif',
                              ),
                              const Divider(
                                height: 24,
                                color: AppColors.border,
                              ),
                              Text(
                                'Deskripsi',
                                style: textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.white,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                product.description ??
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
          },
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
