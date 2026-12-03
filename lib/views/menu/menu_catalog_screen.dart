import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../viewmodels/category_viewmodel.dart';
import '../../viewmodels/product_viewmodel.dart';
import '../../widgets/error_banner.dart';
import '../../widgets/product_card.dart';
import '../product_detail/product_detail_screen.dart';

// PRODUCT CATALOG PAGE
class MenuCatalogScreen extends StatefulWidget {
  const MenuCatalogScreen({
    super.key,
    this.initialCategoryId,
    this.initialSearchKeyword,
  });

  final int? initialCategoryId;
  final String? initialSearchKeyword;

  @override
  State<MenuCatalogScreen> createState() => _MenuCatalogScreenState();
}

class _MenuCatalogScreenState extends State<MenuCatalogScreen> {
  late final TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController(
      text: widget.initialSearchKeyword ?? '',
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _loadInitialData();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadInitialData() async {
    final categoryViewModel = context.read<CategoryViewModel>();
    final productViewModel = context.read<ProductViewModel>();

    if (categoryViewModel.categories.isEmpty) {
      await categoryViewModel.fetchCategories(fetchAllPages: true);
    }

    if (!mounted) return;
    await productViewModel.applyFilters(
      search: widget.initialSearchKeyword ?? '',
      categoryId: widget.initialCategoryId,
      clearCategory: widget.initialCategoryId == null,
      clearPriceFilter: true,
    );
  }

  Future<void> _submitSearch() async {
    FocusScope.of(context).unfocus();
    await context.read<ProductViewModel>().applyFilters(
      search: _searchController.text,
    );
  }

  // PRICE FILTER BOTTOM SHEET
  Future<void> _showPriceFilterSheet() async {
    final productViewModel = context.read<ProductViewModel>();
    final minController = TextEditingController(
      text: productViewModel.minPrice?.round().toString() ?? '',
    );
    final maxController = TextEditingController(
      text: productViewModel.maxPrice?.round().toString() ?? '',
    );

    final action = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) {
        return Padding(
          padding: EdgeInsets.only(
            left: 24,
            right: 24,
            top: 20,
            bottom: MediaQuery.of(sheetContext).viewInsets.bottom + 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Filter Rentang Harga',
                style: Theme.of(sheetContext).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: AppColors.white,
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: minController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Harga Minimum (Rp)',
                  hintText: 'Contoh: 3000',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: maxController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Harga Maksimum (Rp)',
                  hintText: 'Contoh: 25000',
                ),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(sheetContext).pop('reset'),
                      child: const Text('Reset'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => Navigator.of(sheetContext).pop('apply'),
                      child: const Text('Terapkan'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );

    if (!mounted || action == null) {
      minController.dispose();
      maxController.dispose();
      return;
    }

    if (action == 'reset') {
      await productViewModel.applyFilters(clearPriceFilter: true);
    } else if (action == 'apply') {
      final minVal = double.tryParse(minController.text.trim());
      final maxVal = double.tryParse(maxController.text.trim());

      if ((minVal != null && minVal < 0) ||
          (maxVal != null && maxVal < 0) ||
          (minVal != null && maxVal != null && minVal > maxVal)) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            const SnackBar(
              content: Text(
                'Rentang harga tidak valid. Pastikan harga minimum <= harga maksimum.',
              ),
              backgroundColor: AppColors.error,
            ),
          );
      } else {
        await productViewModel.applyFilters(
          minPrice: minVal,
          maxPrice: maxVal,
          clearPriceFilter: minVal == null && maxVal == null,
        );
      }
    }

    minController.dispose();
    maxController.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Katalog Produk'),
        actions: [
          Consumer<ProductViewModel>(
            builder: (context, productViewModel, _) {
              final hasPriceFilter =
                  productViewModel.minPrice != null ||
                  productViewModel.maxPrice != null;
              return IconButton(
                tooltip: 'Filter Harga',
                onPressed: _showPriceFilterSheet,
                icon: Icon(
                  Icons.tune_rounded,
                  color: hasPriceFilter ? AppColors.primary : null,
                ),
              );
            },
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            _buildSearchAndCategories(),
            Expanded(child: _buildProductContent()),
          ],
        ),
      ),
    );
  }

  // SEARCH & CATEGORY FILTER BAR
  Widget _buildSearchAndCategories() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
      decoration: const BoxDecoration(
        color: AppColors.cream,
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _searchController,
                  textInputAction: TextInputAction.search,
                  onSubmitted: (_) => _submitSearch(),
                  decoration: InputDecoration(
                    hintText: 'Cari produk elektronik...',
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: _searchController.text.isNotEmpty
                        ? IconButton(
                            tooltip: 'Bersihkan pencarian',
                            icon: const Icon(Icons.clear),
                            onPressed: () {
                              _searchController.clear();
                              setState(() {});
                              _submitSearch();
                            },
                          )
                        : null,
                  ),
                  onChanged: (_) => setState(() {}),
                ),
              ),
              const SizedBox(width: 8),
              ElevatedButton(
                onPressed: _submitSearch,
                child: const Text('Cari'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Consumer2<CategoryViewModel, ProductViewModel>(
            builder: (context, categoryViewModel, productViewModel, _) {
              final categories = categoryViewModel.electronicCategories;
              final selectedCategoryId = productViewModel.selectedCategoryId;

              return SizedBox(
                height: 38,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: const Text('Semua'),
                        selected: selectedCategoryId == null,
                        selectedColor: AppColors.primary,
                        labelStyle: TextStyle(
                          color: selectedCategoryId == null
                              ? AppColors.white
                              : AppColors.dark,
                          fontWeight: FontWeight.w600,
                        ),
                        onSelected: (_) {
                          productViewModel.applyFilters(clearCategory: true);
                        },
                      ),
                    ),
                    for (final category in categories)
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(category.name),
                          selected: selectedCategoryId == category.id,
                          selectedColor: AppColors.primary,
                          labelStyle: TextStyle(
                            color: selectedCategoryId == category.id
                                ? AppColors.white
                                : AppColors.dark,
                            fontWeight: FontWeight.w600,
                          ),
                          onSelected: (_) {
                            productViewModel.applyFilters(
                              categoryId: category.id,
                            );
                          },
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  // PRODUCT GRID & PAGINATION
  Widget _buildProductContent() {
    return Consumer<ProductViewModel>(
      builder: (context, productViewModel, _) {
        final visibleProducts = productViewModel.electronicProducts;

        if (productViewModel.isLoading && visibleProducts.isEmpty) {
          return const Center(
            child: CircularProgressIndicator(color: AppColors.primary),
          );
        }

        if (productViewModel.errorMessage != null && visibleProducts.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ErrorBanner(message: productViewModel.errorMessage!),
                  const SizedBox(height: 16),
                  ElevatedButton.icon(
                    onPressed: productViewModel.fetchProducts,
                    icon: const Icon(Icons.refresh_rounded),
                    label: const Text('Coba Lagi'),
                  ),
                ],
              ),
            ),
          );
        }

        if (visibleProducts.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.search_off_rounded,
                    size: 56,
                    color: AppColors.textSecondary,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Belum ada produk elektronik yang sesuai.',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: AppColors.white,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Coba ubah kata kunci pencarian, pilih kategori lain, atau muat halaman berikutnya.',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall
                        ?.copyWith(color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    alignment: WrapAlignment.center,
                    children: [
                      if (productViewModel.hasNextPage)
                        ElevatedButton(
                          onPressed: productViewModel.isLoadingMore
                              ? null
                              : productViewModel.loadMoreProducts,
                          child: const Text('Muat Halaman Berikutnya'),
                        ),
                      OutlinedButton(
                        onPressed: () {
                          _searchController.clear();
                          setState(() {});
                          productViewModel.resetFilters();
                        },
                        child: const Text('Reset Filter'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        }

        return RefreshIndicator(
          onRefresh: productViewModel.fetchProducts,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final crossAxisCount = constraints.maxWidth >= 900
                  ? 4
                  : constraints.maxWidth >= 600
                  ? 3
                  : 2;

              return CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  if (productViewModel.isLoading)
                    const SliverToBoxAdapter(
                      child: LinearProgressIndicator(color: AppColors.primary),
                    ),
                  if (productViewModel.errorMessage != null)
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                        child: ErrorBanner(
                          message: productViewModel.errorMessage!,
                        ),
                      ),
                    ),
                  SliverPadding(
                    padding: const EdgeInsets.all(16),
                    sliver: SliverGrid(
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: crossAxisCount,
                        crossAxisSpacing: 12,
                        mainAxisSpacing: 12,
                        childAspectRatio: 0.72,
                      ),
                      delegate: SliverChildBuilderDelegate((context, index) {
                        final product = visibleProducts[index];
                        return ProductCard(
                          product: product,
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => ProductDetailScreen(
                                  productId: product.id,
                                  initialProduct: product,
                                ),
                              ),
                            );
                          },
                        );
                      }, childCount: visibleProducts.length),
                    ),
                  ),
                  if (productViewModel.hasNextPage)
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                        child: Center(
                          child: OutlinedButton(
                            onPressed: productViewModel.isLoadingMore
                                ? null
                                : productViewModel.loadMoreProducts,
                            child: productViewModel.isLoadingMore
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: AppColors.white,
                                    ),
                                  )
                                : const Text('Muat Lebih Banyak'),
                          ),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        );
      },
    );
  }
}
