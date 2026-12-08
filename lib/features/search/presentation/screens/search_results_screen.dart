import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/widgets/skeleton_box.dart';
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

  Widget _buildSortMenu() {
    return PopupMenuButton<String>(
      tooltip: 'Sort products',
      initialValue: _sortOption,
      icon: const Icon(Icons.sort),
      onSelected: (value) {
        setState(() {
          _sortOption = value;
        });
      },
      itemBuilder: (context) => [
        const PopupMenuItem(value: 'relevance', child: Text('Relevance')),
        const PopupMenuItem(
          value: 'price_low',
          child: Text('Price: Low to High'),
        ),
        const PopupMenuItem(
          value: 'price_high',
          child: Text('Price: High to Low'),
        ),
      ],
    );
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

  Widget _buildCategoryFilter() {
    final categoriesAsync = ref.watch(searchFilterCategoriesProvider);

    return categoriesAsync.when(
      loading: () => const SizedBox(width: 110, child: SkeletonBox(height: 38)),
      error: (_, _) => const Text('Categories unavailable'),
      data: (categories) {
        return DropdownButton<int?>(
          value: _selectedCategoryId,
          hint: const Text('Category'),
          underline: const SizedBox(),
          items: [
            const DropdownMenuItem<int?>(
              value: null,
              child: Text('All categories'),
            ),
            ...categories.map((category) {
              final id = (category['id'] as num).toInt();

              return DropdownMenuItem<int?>(
                value: id,
                child: Text(category['name'].toString()),
              );
            }),
          ],
          onChanged: (value) {
            if (_selectedCategoryId == value) return;

            setState(() {
              _selectedCategoryId = value;
            });

            _loadInitialResults();
          },
        );
      },
    );
  }

  Widget _buildBrandFilter() {
    final brandsAsync = ref.watch(searchFilterBrandsProvider);

    return brandsAsync.when(
      loading: () => const SizedBox(width: 90, child: SkeletonBox(height: 38)),
      error: (_, _) => const Text('Brands unavailable'),
      data: (brands) {
        return DropdownButton<int?>(
          value: _selectedBrandId,
          hint: const Text('Brand'),
          underline: const SizedBox(),
          items: [
            const DropdownMenuItem<int?>(
              value: null,
              child: Text('All brands'),
            ),
            ...brands.map((brand) {
              final id = (brand['id'] as num).toInt();

              return DropdownMenuItem<int?>(
                value: id,
                child: Text(brand['name'].toString()),
              );
            }),
          ],
          onChanged: (value) {
            if (_selectedBrandId == value) return;

            setState(() {
              _selectedBrandId = value;
            });

            _loadInitialResults();
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final displayedProducts = _sortedProducts;
    return Scaffold(
      appBar: AppBar(
        title: Text('Results for "${widget.query}"'),
        actions: [_buildSortMenu()],
      ),
      body: _isInitialLoading
          ? const SkeletonProductGrid(itemCount: 6, childAspectRatio: 0.62)
          : _initialError != null
          ? _buildInitialError()
          : _products.isEmpty
          ? _buildEmptyResults()
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                  child: Text(
                    '${displayedProducts.length} products loaded',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Row(
                    children: [
                      Expanded(child: _buildCategoryFilter()),
                      const SizedBox(width: 12),
                      Expanded(child: _buildBrandFilter()),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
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
