import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../viewmodels/catalog_viewmodel.dart';
import '../../widgets/error_banner.dart';
import '../../widgets/product_card.dart';
import '../product_detail/product_detail_screen.dart';

// INDEPENDENT CATALOG PAGE
class MenuCatalogScreen extends StatefulWidget {
  const MenuCatalogScreen({
    super.key,
    this.initialCategoryName,
    this.initialSearchKeyword,
  });

  final String? initialCategoryName;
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
    final catalogViewModel = context.read<CatalogViewModel>();
    await catalogViewModel.loadCatalog();
    if (!mounted) return;
    catalogViewModel.applyFilters(
      search: widget.initialSearchKeyword ?? '',
      categoryName: widget.initialCategoryName,
      clearCategory: widget.initialCategoryName == null,
      clearPriceFilter: true,
    );
  }

  void _submitSearch() {
    FocusScope.of(context).unfocus();
    context.read<CatalogViewModel>().applyFilters(
      search: _searchController.text,
    );
  }

  // PRICE FILTER BOTTOM SHEET
  Future<void> _showPriceFilterSheet() async {
    final catalogViewModel = context.read<CatalogViewModel>();
    final minController = TextEditingController(
      text: catalogViewModel.minPrice?.round().toString() ?? '',
    );
    final maxController = TextEditingController(
      text: catalogViewModel.maxPrice?.round().toString() ?? '',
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
                  hintText: 'Contoh: 50000',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: maxController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Harga Maksimum (Rp)',
                  hintText: 'Contoh: 5000000',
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
      catalogViewModel.applyFilters(clearPriceFilter: true);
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
        catalogViewModel.applyFilters(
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
        title: const Text('Daftar Produk'),
        actions: [
          Consumer<CatalogViewModel>(
            builder: (context, catalogViewModel, _) {
              return PopupMenuButton<CatalogSortOption>(
                tooltip: 'Urutkan Produk',
                initialValue: catalogViewModel.sortOption,
                onSelected: (option) {
                  catalogViewModel.applyFilters(sortOption: option);
                },
                icon: Icon(
                  Icons.sort_rounded,
                  color: catalogViewModel.sortOption != CatalogSortOption.newest
                      ? AppColors.primary
                      : null,
                ),
                itemBuilder: (context) => [
                  for (final option in CatalogSortOption.values)
                    PopupMenuItem<CatalogSortOption>(
                      value: option,
                      child: Row(
                        children: [
                          if (catalogViewModel.sortOption == option)
                            const Icon(
                              Icons.check_rounded,
                              size: 18,
                              color: AppColors.primary,
                            )
                          else
                            const SizedBox(width: 18),
                          const SizedBox(width: 8),
                          Text(option.label),
                        ],
                      ),
                    ),
                ],
              );
            },
          ),
          Consumer<CatalogViewModel>(
            builder: (context, catalogViewModel, _) {
              final hasPriceFilter =
                  catalogViewModel.minPrice != null ||
                  catalogViewModel.maxPrice != null;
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
              ElevatedButton(onPressed: _submitSearch, child: const Text('Cari')),
            ],
          ),
          const SizedBox(height: 12),
          Consumer<CatalogViewModel>(
            builder: (context, catalogViewModel, _) {
              final categories = catalogViewModel.availableCategoryNames;
              final selectedCategory = catalogViewModel.selectedCategoryName;

              return SizedBox(
                height: 38,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: const Text('Semua'),
                        selected: selectedCategory == null,
                        selectedColor: AppColors.primary,
                        labelStyle: TextStyle(
                          color: selectedCategory == null
                              ? AppColors.white
                              : AppColors.dark,
                          fontWeight: FontWeight.w600,
                        ),
                        onSelected: (_) {
                          catalogViewModel.applyFilters(clearCategory: true);
                        },
                      ),
                    ),
                    for (final categoryName in categories)
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(categoryName),
                          selected:
                              selectedCategory?.toLowerCase() ==
                              categoryName.toLowerCase(),
                          selectedColor: AppColors.primary,
                          labelStyle: TextStyle(
                            color:
                                selectedCategory?.toLowerCase() ==
                                    categoryName.toLowerCase()
                                ? AppColors.white
                                : AppColors.dark,
                            fontWeight: FontWeight.w600,
                          ),
                          onSelected: (_) {
                            catalogViewModel.applyFilters(
                              categoryName: categoryName,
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

  // PRODUCT GRID
  Widget _buildProductContent() {
    return Consumer<CatalogViewModel>(
      builder: (context, catalogViewModel, _) {
        final visibleProducts = catalogViewModel.filteredActiveProducts;

        if (catalogViewModel.isLoading && !catalogViewModel.hasLoaded) {
          return const Center(
            child: CircularProgressIndicator(color: AppColors.primary),
          );
        }

        if (catalogViewModel.errorMessage != null &&
            catalogViewModel.catalogProducts.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ErrorBanner(message: catalogViewModel.errorMessage!),
                  const SizedBox(height: 16),
                  ElevatedButton.icon(
                    onPressed: () =>
                        catalogViewModel.loadCatalog(forceReload: true),
                    icon: const Icon(Icons.refresh_rounded),
                    label: const Text('Coba Lagi'),
                  ),
                ],
              ),
            ),
          );
        }

        if (visibleProducts.isEmpty) {
          final isEmptyCatalog = catalogViewModel.activeCatalogProducts.isEmpty;
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.devices_other_rounded,
                    size: 56,
                    color: AppColors.textSecondary,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    isEmptyCatalog
                        ? 'Belum ada produk tersedia.'
                        : 'Produk tidak ditemukan.',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: AppColors.white,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    isEmptyCatalog
                        ? 'Silakan periksa kembali nanti.'
                        : 'Coba ubah kata kunci pencarian atau reset filter.',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                  if (!isEmptyCatalog) ...[
                    const SizedBox(height: 16),
                    OutlinedButton(
                      onPressed: () {
                        _searchController.clear();
                        setState(() {});
                        catalogViewModel.resetFilters();
                      },
                      child: const Text('Reset Filter'),
                    ),
                  ],
                ],
              ),
            ),
          );
        }

        return RefreshIndicator(
          onRefresh: () => catalogViewModel.loadCatalog(forceReload: true),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final crossAxisCount = constraints.maxWidth >= 900
                  ? 4
                  : constraints.maxWidth >= 600
                  ? 3
                  : 2;

              return GridView.builder(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                itemCount: visibleProducts.length,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: crossAxisCount,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: 0.72,
                ),
                itemBuilder: (context, index) {
                  final product = visibleProducts[index];
                  return ProductCard(
                    product: product,
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) =>
                              ProductDetailScreen(catalogProduct: product),
                        ),
                      );
                    },
                  );
                },
              );
            },
          ),
        );
      },
    );
  }
}
