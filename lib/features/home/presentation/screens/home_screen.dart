import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../cart/presentation/viewmodels/cart_viewmodel.dart';
import '../../../recently_viewed/presentation/widgets/recently_viewed_section.dart';
import '../../../wishlist/presentation/viewmodels/wishlist_viewmodel.dart';

import '../../../products/domain/entities/product_entity.dart';
import '../../../products/presentation/providers/product_providers.dart';
import '../../../products/presentation/providers/recommendation_providers.dart';
import '../../../products/presentation/viewmodels/product_state.dart';
import '../../../products/presentation/widgets/personalized_recommendations_section.dart';
import '../../../products/presentation/widgets/promotional_banner_carousel.dart';
import '../widgets/home_brand_section.dart';
import '../widgets/home_category_section.dart';
import '../widgets/home_empty_products.dart';
import '../widgets/home_error_state.dart';
import '../widgets/home_floating_navigation.dart';
import '../widgets/home_loading_state.dart';
import '../widgets/home_product_carousel_section.dart';
import '../widgets/home_product_grid.dart';
import '../widgets/home_search_header.dart';
import '../widgets/home_sort_dropdown.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final GlobalKey _allProductsKey = GlobalKey();
  late final ScrollController _scrollController;

  @override
  void initState() {
    super.initState();

    _scrollController = ScrollController()..addListener(_onScroll);
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;

    final position = _scrollController.position;

    // Start loading when 500 pixels remain below the viewport.
    if (position.extentAfter > 500) return;

    final productState = ref.read(productViewModelProvider).value;

    if (productState == null ||
        !productState.hasMore ||
        productState.isLoadingMore) {
      return;
    }

    unawaited(ref.read(productViewModelProvider.notifier).loadMoreProducts());
  }

  @override
  void dispose() {
    _scrollController
      ..removeListener(_onScroll)
      ..dispose();

    super.dispose();
  }

  Future<void> _refresh() async {
    ref.invalidate(personalizedRecommendationsProvider);

    await Future.wait([
      ref.read(productViewModelProvider.notifier).loadProducts(),
      ref.read(personalizedRecommendationsProvider.future),
    ]);
  }

  void _scrollToAllProducts() {
    final targetContext = _allProductsKey.currentContext;

    if (targetContext == null) return;

    Scrollable.ensureVisible(
      targetContext,
      duration: const Duration(milliseconds: 500),
      curve: Curves.easeInOut,
      alignment: 0.05,
    );
  }

  Future<void> _toggleWishlist(ProductEntity product) async {
    try {
      final wishlistState = ref.read(wishlistViewModelProvider);
      final isAlreadyWishlisted =
          wishlistState.value?.containsProduct(product.id) ?? false;

      if (isAlreadyWishlisted) {
        await ref
            .read(wishlistViewModelProvider.notifier)
            .removeFromWishlist(product.id);
      } else {
        await ref
            .read(wishlistViewModelProvider.notifier)
            .addToWishlist(product.id);
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isAlreadyWishlisted ? 'Removed from wishlist' : 'Added to wishlist',
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please log in to manage your wishlist.')),
      );
    }
  }

  List<ProductEntity> _getRecentlyAddedProducts(
    List<ProductEntity> products,
    List<ProductEntity> featuredProducts,
  ) {
    final featuredIds = featuredProducts.map((product) => product.id).toSet();

    final recentProducts =
        products.where((product) => !featuredIds.contains(product.id)).toList()
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    return recentProducts.take(10).toList();
  }

  @override
  Widget build(BuildContext context) {
    final productAsync = ref.watch(productViewModelProvider);
    final cartItemCount = ref.watch(
      cartViewModelProvider.select(
        (asyncValue) => asyncValue.value?.totalItems ?? 0,
      ),
    );
    final wishlistProductIds = ref.watch(
      wishlistViewModelProvider.select(
        (asyncValue) => asyncValue.value?.wishlist?.items
            .map((item) => item.productId)
            .toSet(),
      ),
    );

    final wishlistItemCount = wishlistProductIds?.length ?? 0;

    return Scaffold(
      bottomNavigationBar: HomeFloatingNavigation(
        cartItemCount: cartItemCount,
        wishlistItemCount: wishlistItemCount,
      ),

      body: productAsync.when(
        loading: () => const HomeLoadingState(),

        error: (error, stackTrace) =>
            HomeErrorState(error: error, onRetry: _refresh),

        data: (productState) {
          return _buildProductContent(productState, wishlistProductIds);
        },
      ),
    );
  }

  Widget _buildProductContent(
    ProductState productState,
    Set<String>? wishlistProductIds,
  ) {
    return Stack(
      children: [
        Positioned.fill(
          child: RefreshIndicator(
            onRefresh: _refresh,
            child: CustomScrollView(
              controller: _scrollController,
              physics: const BouncingScrollPhysics(
                parent: AlwaysScrollableScrollPhysics(),
              ),
              slivers: [
                // Search is the first sliver: no separate app bar above it.
                // It stays pinned while the home content scrolls underneath.
                HomeSearchHeader(
                  onTap: () => context.push('/search'),
                  topInset: MediaQuery.viewPaddingOf(context).top,
                ),

                // Promotional Banner Carousel
                const SliverToBoxAdapter(child: PromotionalBannerCarousel()),

                // Categories
                SliverToBoxAdapter(
                  child: HomeCategorySection(
                    state: productState,
                    onCategorySelected: (categoryId) {
                      final viewModel = ref.read(
                        productViewModelProvider.notifier,
                      );

                      if (categoryId == null) {
                        viewModel.clearFilters();
                      } else {
                        viewModel.filterByCategory(categoryId);
                      }
                    },
                  ),
                ),

                // Brand Filters
                SliverToBoxAdapter(
                  child: HomeBrandSection(
                    state: productState,
                    onBrandSelected: (brandId) {
                      ref
                          .read(productViewModelProvider.notifier)
                          .filterByBrand(brandId);
                    },
                  ),
                ),

                // Featured products
                if (productState.selectedCategoryId == null &&
                    productState.selectedBrandId == null &&
                    productState.featuredProducts.isNotEmpty)
                  SliverToBoxAdapter(
                    child: HomeProductCarouselSection(
                      title: 'Featured Products',
                      subtitle: 'Handpicked devices for you',
                      products: productState.featuredProducts,
                      wishlistProductIds: wishlistProductIds,
                      showProductCount: true,
                      onProductTap: (product) {
                        context.push('/product/${product.id}');
                      },
                      onWishlistTap: _toggleWishlist,
                    ),
                  ),

                // Recently Added Products
                if (productState.selectedCategoryId == null &&
                    productState.selectedBrandId == null &&
                    productState.products.isNotEmpty)
                  SliverToBoxAdapter(
                    child: HomeProductCarouselSection(
                      title: 'Recently Added',
                      subtitle: 'Discover our newest devices',
                      products: _getRecentlyAddedProducts(
                        productState.products,
                        productState.featuredProducts,
                      ),
                      wishlistProductIds: wishlistProductIds,
                      onViewAll: _scrollToAllProducts,
                      onProductTap: (product) {
                        context.push('/product/${product.id}');
                      },
                      onWishlistTap: _toggleWishlist,
                    ),
                  ),

                // Recently Viewed Products
                if (productState.selectedCategoryId == null &&
                    productState.selectedBrandId == null)
                  const SliverToBoxAdapter(child: RecentlyViewedSection()),

                // Personalized Recommendations
                if (productState.selectedCategoryId == null &&
                    productState.selectedBrandId == null)
                  const SliverToBoxAdapter(
                    child: PersonalizedRecommendationsSection(),
                  ),

                // Product toolbar: count, filter, sort and active filters.
                SliverToBoxAdapter(
                  key: _allProductsKey,
                  child: HomeProductToolbar(
                    state: productState,
                    onSortChanged: (option) {
                      ref
                          .read(productViewModelProvider.notifier)
                          .sortProducts(option);
                    },
                    onCategorySelected: (categoryId) {
                      final viewModel = ref.read(
                        productViewModelProvider.notifier,
                      );

                      if (categoryId == null) {
                        viewModel.clearFilters();
                      } else {
                        viewModel.filterByCategory(categoryId);
                      }
                    },
                    onBrandSelected: (brandId) {
                      ref
                          .read(productViewModelProvider.notifier)
                          .filterByBrand(brandId);
                    },
                    onClearFilters: () {
                      ref
                          .read(productViewModelProvider.notifier)
                          .clearFilters();
                    },
                    onFiltersApplied: (categoryId, brandId) {
                      ref
                          .read(productViewModelProvider.notifier)
                          .applyFilters(
                            categoryId: categoryId,
                            brandId: brandId,
                          );
                    },
                  ),
                ),

                // Product grid / empty state
                if (productState.products.isEmpty)
                  HomeEmptyProducts(
                    hasActiveFilters:
                        productState.selectedCategoryId != null ||
                        productState.selectedBrandId != null,
                    onClearFilters: () {
                      ref
                          .read(productViewModelProvider.notifier)
                          .clearFilters();
                    },
                  )
                else
                  HomeProductGrid(
                    products: productState.products,
                    wishlistProductIds: wishlistProductIds,
                    onProductTap: (product) {
                      context.push('/product/${product.id}');
                    },
                    onWishlistTap: _toggleWishlist,
                  ),

                // Automatic pagination loading indicator.
                if (productState.isLoadingMore)
                  const SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.symmetric(vertical: 24),
                      child: Center(
                        child: SizedBox(
                          height: 28,
                          width: 28,
                          child: CircularProgressIndicator(strokeWidth: 2.5),
                        ),
                      ),
                    ),
                  ),

                const SliverToBoxAdapter(child: SizedBox(height: 24)),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
