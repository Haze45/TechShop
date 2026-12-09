import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/product_entity.dart';
import '../providers/product_providers.dart';
import 'product_state.dart';

class ProductViewModel extends AsyncNotifier<ProductState> {
  static const int pageSize = 10;

  @override
  Future<ProductState> build() async {
    final products = await ref.read(getProductsUseCaseProvider)(
      page: 0,
      limit: pageSize,
    );

    final featuredProducts = await ref.read(getFeaturedProductsUseCaseProvider)(
      limit: 10,
    );

    final categories = await ref.read(getCategoriesUseCaseProvider)();
    final brands = await ref.read(getBrandsUseCaseProvider)();

    return ProductState(
      products: products,
      featuredProducts: featuredProducts,
      categories: categories,
      brands: brands,
      currentPage: 0,
      hasMore: products.length == pageSize,
    );
  }

  ProductState get _currentState {
    return state.value ?? const ProductState();
  }

  Future<List<ProductEntity>> _fetchProducts({
    required int page,
    required ProductState current,
  }) {
    final sortOption = current.sortOption.name;

    if (current.selectedCategoryId != null) {
      return ref.read(getProductsByCategoryUseCaseProvider)(
        categoryId: current.selectedCategoryId!,
        page: page,
        limit: pageSize,
        sortOption: sortOption,
      );
    }

    if (current.selectedBrandId != null) {
      return ref.read(getProductsByBrandUseCaseProvider)(
        brandId: current.selectedBrandId!,
        page: page,
        limit: pageSize,
        sortOption: sortOption,
      );
    }

    return ref.read(getProductsUseCaseProvider)(
      page: page,
      limit: pageSize,
      sortOption: sortOption,
    );
  }

  Future<void> loadProducts() async {
    final current = _currentState;

    state = const AsyncLoading();

    try {
      final products = await _fetchProducts(page: 0, current: current);

      state = AsyncData(
        current.copyWith(
          products: products,
          currentPage: 0,
          hasMore: products.length == pageSize,
        ),
      );
    } catch (error, stackTrace) {
      state = AsyncError(error, stackTrace);
    }
  }

  Future<void> filterByCategory(int categoryId) async {
    final current = _currentState.copyWith(
      selectedCategoryId: categoryId,
      clearBrand: true,
    );

    // Keep the existing Home screen visible.
    state = AsyncData(current);

    try {
      final products = await _fetchProducts(page: 0, current: current);

      state = AsyncData(
        current.copyWith(
          products: products,
          currentPage: 0,
          hasMore: products.length == pageSize,
          isLoadingMore: false,
        ),
      );
    } catch (error) {
      // Preserve the existing screen and products if filtering fails.
      state = AsyncData(current);
    }
  }

  Future<void> filterByBrand(int? brandId) async {
    final current = _currentState.copyWith(
      selectedBrandId: brandId,
      clearBrand: brandId == null,
      clearCategory: true,
    );

    // Keep the existing Home screen visible.
    state = AsyncData(current);

    try {
      final products = await _fetchProducts(page: 0, current: current);

      state = AsyncData(
        current.copyWith(
          products: products,
          currentPage: 0,
          hasMore: products.length == pageSize,
          isLoadingMore: false,
        ),
      );
    } catch (error) {
      // Preserve the existing screen and products if filtering fails.
      state = AsyncData(current);
    }
  }

  Future<void> clearFilters() async {
    final current = _currentState.copyWith(
      clearCategory: true,
      clearBrand: true,
    );

    // Keep the existing Home screen visible.
    state = AsyncData(current);

    try {
      final products = await ref.read(getProductsUseCaseProvider)(
        page: 0,
        limit: pageSize,
        sortOption: current.sortOption.name,
      );

      state = AsyncData(
        current.copyWith(
          products: products,
          currentPage: 0,
          hasMore: products.length == pageSize,
          isLoadingMore: false,
        ),
      );
    } catch (error) {
      // Preserve the existing screen and products if filtering fails.
      state = AsyncData(current);
    }
  }

  Future<void> loadMoreProducts() async {
    final current = _currentState;

    if (current.isLoadingMore || !current.hasMore) {
      return;
    }

    state = AsyncData(current.copyWith(isLoadingMore: true));

    try {
      final nextPage = current.currentPage + 1;

      final newProducts = await _fetchProducts(
        page: nextPage,
        current: current,
      );

      state = AsyncData(
        current.copyWith(
          products: [...current.products, ...newProducts],
          currentPage: nextPage,
          hasMore: newProducts.length == pageSize,
          isLoadingMore: false,
        ),
      );
    } catch (error, stackTrace) {
      state = AsyncData(current.copyWith(isLoadingMore: false));

      Error.throwWithStackTrace(error, stackTrace);
    }
  }

  Future<void> sortProducts(ProductSortOption option) async {
    final previous = _currentState;

    final current = previous.copyWith(sortOption: option, isLoadingMore: false);

    state = AsyncData(current);

    try {
      final products = await _fetchProducts(page: 0, current: current);

      state = AsyncData(
        current.copyWith(
          products: products,
          currentPage: 0,
          hasMore: products.length == pageSize,
          isLoadingMore: false,
        ),
      );
    } catch (error, stackTrace) {
      state = AsyncData(previous);

      Error.throwWithStackTrace(error, stackTrace);
    }
  }

  Future<ProductEntity?> getProductDetails(String productId) {
    return ref.read(getProductDetailsUseCaseProvider)(productId);
  }
}
