import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/widgets/skeleton_product_grid.dart';
import '../providers/search_providers.dart';
import '../../../products/domain/entities/product_entity.dart';
import '../../../products/presentation/widgets/product_card.dart';

class SearchResultsScreen extends ConsumerStatefulWidget {
  final String query;

  const SearchResultsScreen({super.key, required this.query});

  @override
  ConsumerState<SearchResultsScreen> createState() =>
      _SearchResultsScreenState();
}

class _SearchResultsScreenState extends ConsumerState<SearchResultsScreen> {
  static const int _pageSize = 20;
  String _sortOption = 'relevance';
  int? _selectedCategoryId;
  int? _selectedBrandId;
  double? _minPrice;
  double? _maxPrice;

  bool _inStockOnly = false;
  bool _discountOnly = false;

  List<ProductEntity> get _sortedProducts {
    final products = List<ProductEntity>.from(_products);

    switch (_sortOption) {
      case 'price_low':
        products.sort((a, b) => a.price.compareTo(b.price));
        break;

      case 'price_high':
        products.sort((a, b) => b.price.compareTo(a.price));
        break;

      case 'relevance':
      default:
        // Preserve the original hybrid search ranking.
        break;
    }

    return products;
  }

  final ScrollController _scrollController = ScrollController();

  List<ProductEntity> _products = [];

  int _currentPage = 0;
  int _requestVersion = 0;

  bool _isInitialLoading = true;
  bool _isLoadingMore = false;
  bool _hasMore = true;

  String? _initialError;
  String? _loadMoreError;

  @override
  void initState() {
    super.initState();

    _scrollController.addListener(_onScroll);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadInitialResults();
    });
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();

    super.dispose();
  }

  Future<void> _loadInitialResults() async {
    final requestVersion = ++_requestVersion;

    setState(() {
      _isInitialLoading = true;
      _initialError = null;
      _loadMoreError = null;
      _products = [];
      _currentPage = 0;
      _hasMore = true;
    });

    try {
      final result = await ref
          .read(searchProductsUseCaseProvider)
          .semanticSearch(
            widget.query,
            page: 0,
            pageSize: _pageSize,
            matchThreshold: 0.30,
            categoryId: _selectedCategoryId,
            brandId: _selectedBrandId,
            minPrice: _minPrice,
            maxPrice: _maxPrice,
            inStockOnly: _inStockOnly,
            discountOnly: _discountOnly,
          );

      if (!mounted || requestVersion != _requestVersion) return;

      setState(() {
        _products = result.products;
        _currentPage = 0;
        _hasMore = result.hasMore;
        _isInitialLoading = false;
      });
    } catch (error) {
      if (!mounted || requestVersion != _requestVersion) return;

      setState(() {
        _initialError = error.toString();
        _isInitialLoading = false;
      });
    }
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;

    final position = _scrollController.position;

    if (position.maxScrollExtent - position.pixels <= 300) {
      _loadNextPage();
    }
  }

  Future<void> _loadNextPage() async {
    if (_isInitialLoading ||
        _isLoadingMore ||
        !_hasMore ||
        _loadMoreError != null) {
      return;
    }

    final requestVersion = _requestVersion;
    final nextPage = _currentPage + 1;

    setState(() {
      _isLoadingMore = true;
      _loadMoreError = null;
    });

    try {
      final result = await ref
          .read(searchProductsUseCaseProvider)
          .semanticSearch(
            widget.query,
            page: nextPage,
            pageSize: _pageSize,
            matchThreshold: 0.30,
            categoryId: _selectedCategoryId,
            brandId: _selectedBrandId,
            minPrice: _minPrice,
            maxPrice: _maxPrice,
            inStockOnly: _inStockOnly,
            discountOnly: _discountOnly,
          );

      if (!mounted || requestVersion != _requestVersion) return;

      setState(() {
        final existingIds = _products.map((product) => product.id).toSet();

        final newProducts = result.products
            .where((product) => !existingIds.contains(product.id))
            .toList();

        _products = [..._products, ...newProducts];
        _currentPage = nextPage;
        _hasMore = result.hasMore;
        _isLoadingMore = false;
      });
    } catch (error) {
      if (!mounted || requestVersion != _requestVersion) return;

      setState(() {
        _loadMoreError = error.toString();
        _isLoadingMore = false;
      });
    }
  }

  String? _getCategoryName(List<Map<String, dynamic>> categories) {
    for (final category in categories) {
      if ((category['id'] as num).toInt() == _selectedCategoryId) {
        return category['name']?.toString();
      }
    }
    return _selectedCategoryId == null ? null : 'Category';
  }

  String? _getBrandName(List<Map<String, dynamic>> brands) {
    for (final brand in brands) {
      if ((brand['id'] as num).toInt() == _selectedBrandId) {
        return brand['name']?.toString();
      }
    }
    return _selectedBrandId == null ? null : 'Brand';
  }

  Widget _buildProductsToolbar({
    required List<Map<String, dynamic>> categories,
    required List<Map<String, dynamic>> brands,
  }) {
    final colorScheme = Theme.of(context).colorScheme;

    final categoryName = _getCategoryName(categories);
    final brandName = _getBrandName(brands);

    final hasFilters =
        categoryName != null ||
        brandName != null ||
        _minPrice != null ||
        _maxPrice != null ||
        _inStockOnly ||
        _discountOnly;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: colorScheme.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: colorScheme.outlineVariant.withValues(alpha: 0.5),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Products',
                    style: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                ),
                Text(
                  '${_products.length} loaded',
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: colorScheme.onSurfaceVariant),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _buildToolbarButton(
                    icon: Icons.tune_rounded,
                    label: 'Filter',
                    onTap: () => _showFilterSheet(
                      categories: categories,
                      brands: brands,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _buildToolbarButton(
                    icon: Icons.swap_vert_rounded,
                    label: 'Sort',
                    onTap: _showSortSheet,
                  ),
                ),
              ],
            ),
            if (hasFilters) ...[
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  if (categoryName != null)
                    _buildActiveFilterChip(
                      label: categoryName,
                      onRemove: () {
                        setState(() => _selectedCategoryId = null);
                        _loadInitialResults();
                      },
                    ),
                  if (brandName != null)
                    _buildActiveFilterChip(
                      label: brandName,
                      onRemove: () {
                        setState(() => _selectedBrandId = null);
                        _loadInitialResults();
                      },
                    ),
                  if (_minPrice != null || _maxPrice != null)
                    _buildActiveFilterChip(
                      label:
                          '₹${_minPrice?.toStringAsFixed(0) ?? '0'}'
                          ' - ₹${_maxPrice?.toStringAsFixed(0) ?? 'Any'}',
                      onRemove: () {
                        setState(() {
                          _minPrice = null;
                          _maxPrice = null;
                        });
                        _loadInitialResults();
                      },
                    ),
                  if (_inStockOnly)
                    _buildActiveFilterChip(
                      label: 'In Stock',
                      onRemove: () {
                        setState(() => _inStockOnly = false);
                        _loadInitialResults();
                      },
                    ),
                  if (_discountOnly)
                    _buildActiveFilterChip(
                      label: 'Discounted',
                      onRemove: () {
                        setState(() => _discountOnly = false);
                        _loadInitialResults();
                      },
                    ),
                  ActionChip(
                    label: const Text('Clear all'),
                    visualDensity: VisualDensity.compact,
                    backgroundColor: colorScheme.surfaceContainerHighest,
                    side: BorderSide.none,
                    onPressed: () {
                      setState(() {
                        _selectedCategoryId = null;
                        _selectedBrandId = null;
                        _minPrice = null;
                        _maxPrice = null;
                        _inStockOnly = false;
                        _discountOnly = false;
                      });
                      _loadInitialResults();
                    },
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildToolbarButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    final colorScheme = Theme.of(context).colorScheme;

    return SizedBox(
      height: 46,
      child: OutlinedButton.icon(
        onPressed: onTap,
        icon: Icon(icon, size: 19),
        label: Text(label),
        style: OutlinedButton.styleFrom(
          foregroundColor: colorScheme.onSurface,
          side: BorderSide(
            color: colorScheme.outlineVariant.withValues(alpha: 0.6),
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(11),
          ),
          textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
        ),
      ),
    );
  }

  Widget _buildActiveFilterChip({
    required String label,
    required VoidCallback onRemove,
  }) {
    final colorScheme = Theme.of(context).colorScheme;

    return InputChip(
      label: Text(label),
      onDeleted: onRemove,
      deleteIcon: const Icon(Icons.close_rounded, size: 15),
      visualDensity: VisualDensity.compact,
      backgroundColor: colorScheme.surfaceContainerHighest,
      side: BorderSide.none,
      labelStyle: TextStyle(
        color: colorScheme.onSurface,
        fontSize: 12,
        fontWeight: FontWeight.w600,
      ),
    );
  }

  void _showSortSheet() {
    final colorScheme = Theme.of(context).colorScheme;

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Sort Products',
                  style: Theme.of(context).textTheme.titleLarge
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                RadioGroup<String>(
                  groupValue: _sortOption,
                  onChanged: (value) {
                    if (value == null) return;

                    setState(() {
                      _sortOption = value;
                    });

                    Navigator.pop(sheetContext);
                  },
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const RadioListTile<String>(
                        value: 'relevance',
                        title: Text('Relevance'),
                        contentPadding: EdgeInsets.zero,
                      ),
                      const RadioListTile<String>(
                        value: 'price_low',
                        title: Text('Price: Low to High'),
                        contentPadding: EdgeInsets.zero,
                      ),
                      const RadioListTile<String>(
                        value: 'price_high',
                        title: Text('Price: High to Low'),
                        contentPadding: EdgeInsets.zero,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showFilterSheet({
    required List<Map<String, dynamic>> categories,
    required List<Map<String, dynamic>> brands,
  }) {
    final colorScheme = Theme.of(context).colorScheme;

    int? selectedCategory = _selectedCategoryId;
    int? selectedBrand = _selectedBrandId;

    double? selectedMinPrice = _minPrice;
    double? selectedMaxPrice = _maxPrice;

    bool selectedInStock = _inStockOnly;
    bool selectedDiscount = _discountOnly;

    final minPriceController = TextEditingController(
      text: selectedMinPrice?.toStringAsFixed(0) ?? '',
    );

    final maxPriceController = TextEditingController(
      text: selectedMaxPrice?.toStringAsFixed(0) ?? '',
    );

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return SafeArea(
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  20,
                  20,
                  20,
                  20 + MediaQuery.viewInsetsOf(context).bottom,
                ),
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Header
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Filter Products',
                              style: Theme.of(context).textTheme.titleLarge
                                  ?.copyWith(fontWeight: FontWeight.bold),
                            ),
                          ),
                          TextButton(
                            onPressed: () {
                              setSheetState(() {
                                selectedCategory = null;
                                selectedBrand = null;
                                selectedMinPrice = null;
                                selectedMaxPrice = null;
                                selectedInStock = false;
                                selectedDiscount = false;

                                minPriceController.clear();
                                maxPriceController.clear();
                              });
                            },
                            child: const Text('Reset'),
                          ),
                        ],
                      ),

                      const SizedBox(height: 20),

                      // Category
                      Text(
                        'Category',
                        style: Theme.of(context).textTheme.titleSmall
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 10),

                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          ChoiceChip(
                            label: const Text('All'),
                            selected: selectedCategory == null,
                            onSelected: (_) {
                              setSheetState(() {
                                selectedCategory = null;
                              });
                            },
                          ),
                          ...categories.map((category) {
                            final id = (category['id'] as num).toInt();
                            final name =
                                category['name']?.toString() ?? 'Category';

                            return ChoiceChip(
                              label: Text(name),
                              selected: selectedCategory == id,
                              onSelected: (_) {
                                setSheetState(() {
                                  selectedCategory = id;
                                });
                              },
                            );
                          }),
                        ],
                      ),

                      const SizedBox(height: 20),

                      // Brand
                      Text(
                        'Brand',
                        style: Theme.of(context).textTheme.titleSmall
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 10),

                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          ChoiceChip(
                            label: const Text('All'),
                            selected: selectedBrand == null,
                            onSelected: (_) {
                              setSheetState(() {
                                selectedBrand = null;
                              });
                            },
                          ),
                          ...brands.map((brand) {
                            final id = (brand['id'] as num).toInt();
                            final name = brand['name']?.toString() ?? 'Brand';

                            return ChoiceChip(
                              label: Text(name),
                              selected: selectedBrand == id,
                              onSelected: (_) {
                                setSheetState(() {
                                  selectedBrand = id;
                                });
                              },
                            );
                          }),
                        ],
                      ),

                      const SizedBox(height: 20),

                      // Price range
                      Text(
                        'Price Range',
                        style: Theme.of(context).textTheme.titleSmall
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 10),

                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: minPriceController,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              decoration: InputDecoration(
                                labelText: 'Minimum Price',
                                prefixText: '₹ ',
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              onChanged: (value) {
                                selectedMinPrice = value.trim().isEmpty
                                    ? null
                                    : double.tryParse(value.trim());
                              },
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: TextField(
                              controller: maxPriceController,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              decoration: InputDecoration(
                                labelText: 'Maximum Price',
                                prefixText: '₹ ',
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              onChanged: (value) {
                                selectedMaxPrice = value.trim().isEmpty
                                    ? null
                                    : double.tryParse(value.trim());
                              },
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 20),

                      // Availability
                      Text(
                        'Availability & Offers',
                        style: Theme.of(context).textTheme.titleSmall
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),

                      const SizedBox(height: 8),

                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('In Stock Only'),
                        subtitle: const Text(
                          'Show products currently available',
                        ),
                        value: selectedInStock,
                        onChanged: (value) {
                          setSheetState(() {
                            selectedInStock = value;
                          });
                        },
                      ),

                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Discounted Products Only'),
                        subtitle: const Text(
                          'Show products with an active discount',
                        ),
                        value: selectedDiscount,
                        onChanged: (value) {
                          setSheetState(() {
                            selectedDiscount = value;
                          });
                        },
                      ),

                      const SizedBox(height: 20),

                      // Apply
                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: FilledButton(
                          onPressed: () {
                            final minText = minPriceController.text.trim();
                            final maxText = maxPriceController.text.trim();

                            final min = minText.isEmpty
                                ? null
                                : double.tryParse(minText);

                            final max = maxText.isEmpty
                                ? null
                                : double.tryParse(maxText);

                            if ((minText.isNotEmpty && min == null) ||
                                (maxText.isNotEmpty && max == null)) {
                              ScaffoldMessenger.of(sheetContext).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Please enter valid price values.',
                                  ),
                                ),
                              );
                              return;
                            }

                            if ((min != null && min < 0) ||
                                (max != null && max < 0)) {
                              ScaffoldMessenger.of(sheetContext).showSnackBar(
                                const SnackBar(
                                  content: Text('Price cannot be negative.'),
                                ),
                              );
                              return;
                            }

                            if (min != null && max != null && min > max) {
                              ScaffoldMessenger.of(sheetContext).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Minimum price cannot exceed maximum price.',
                                  ),
                                ),
                              );
                              return;
                            }

                            Navigator.pop(sheetContext);

                            setState(() {
                              _selectedCategoryId = selectedCategory;
                              _selectedBrandId = selectedBrand;
                              _minPrice = min;
                              _maxPrice = max;
                              _inStockOnly = selectedInStock;
                              _discountOnly = selectedDiscount;
                            });

                            _loadInitialResults();
                          },
                          child: const Text('Apply Filters'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    ).whenComplete(() {
      minPriceController.dispose();
      maxPriceController.dispose();
    });
  }

  Widget _buildInitialError() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, size: 48),
            const SizedBox(height: 12),
            const Text('Unable to load search results'),
            const SizedBox(height: 8),
            Text(
              _initialError ?? 'Something went wrong',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _loadInitialResults,
              child: const Text('Try Again'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyResults() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.search_off, size: 64, color: Colors.grey),
            const SizedBox(height: 16),
            Text(
              'No results found for "${widget.query}"',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            const Text('Try another product name or brand.'),
          ],
        ),
      ),
    );
  }

  Widget _buildPaginationFooter() {
    if (_isLoadingMore) {
      return const Padding(
        padding: EdgeInsets.all(20),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    if (_loadMoreError != null) {
      return Padding(
        padding: const EdgeInsets.all(16),
        child: Center(
          child: Column(
            children: [
              const Text('Unable to load more products'),
              const SizedBox(height: 8),
              TextButton(
                onPressed: _loadNextPage,
                child: const Text('Try Again'),
              ),
            ],
          ),
        ),
      );
    }

    if (!_hasMore && _products.isNotEmpty) {
      return const Padding(
        padding: EdgeInsets.all(20),
        child: Center(child: Text('You have reached the end')),
      );
    }

    return const SizedBox(height: 16);
  }

  @override
  Widget build(BuildContext context) {
    final displayedProducts = _sortedProducts;
    final categories = ref
        .watch(searchFilterCategoriesProvider)
        .when(
          data: (data) => data,
          loading: () => <Map<String, dynamic>>[],
          error: (error, stackTrace) => <Map<String, dynamic>>[],
        );

    final brands = ref
        .watch(searchFilterBrandsProvider)
        .when(
          data: (data) => data,
          loading: () => <Map<String, dynamic>>[],
          error: (error, stackTrace) => <Map<String, dynamic>>[],
        );
    return Scaffold(
      appBar: AppBar(title: Text('Results for "${widget.query}"')),
      body: _isInitialLoading
          ? const SkeletonProductGrid(itemCount: 6, childAspectRatio: 0.62)
          : _initialError != null
          ? _buildInitialError()
          : _products.isEmpty
          ? _buildEmptyResults()
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildProductsToolbar(categories: categories, brands: brands),
                Expanded(
                  child: displayedProducts.isEmpty
                      ? const Center(
                          child: Text('No products match the selected filters'),
                        )
                      : GridView.builder(
                          controller: _scrollController,
                          padding: const EdgeInsets.all(12),
                          itemCount: displayedProducts.length + 1,
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 2,
                                crossAxisSpacing: 12,
                                mainAxisSpacing: 12,
                                childAspectRatio: 0.62,
                              ),
                          itemBuilder: (context, index) {
                            if (index == displayedProducts.length) {
                              return _buildPaginationFooter();
                            }

                            final product = displayedProducts[index];

                            return ProductCard(
                              product: product,
                              onTap: () {
                                context.push('/product/${product.id}');
                              },
                            );
                          },
                        ),
                ),
              ],
            ),
    );
  }
}
