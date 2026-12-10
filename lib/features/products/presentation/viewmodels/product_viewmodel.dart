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
    return ref.read(getProductsUseCaseProvider)(
      page: page,
      limit: pageSize,
      sortOption: current.sortOption.name,
      categoryId: current.selectedCategoryId,
      brandId: current.selectedBrandId,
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

  Future<void> filterByCategory(int? categoryId) async {
    final previous = _currentState;

    final current = previous.copyWith(
      selectedCategoryId: categoryId,
      clearCategory: categoryId == null,
      isLoadingMore: false,
    );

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

  Future<void> filterByBrand(int? brandId) async {
    final previous = _currentState;

    final current = previous.copyWith(
      selectedBrandId: brandId,
      clearBrand: brandId == null,
      isLoadingMore: false,
    );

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

  Future<void> clearFilters() async {
    final previous = _currentState;

    final current = previous.copyWith(
      clearCategory: true,
      clearBrand: true,
      isLoadingMore: false,
    );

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

  Future<void> applyFilters({int? categoryId, int? brandId}) async {
    final previous = _currentState;

    final current = previous.copyWith(
      selectedCategoryId: categoryId,
      selectedBrandId: brandId,
      clearCategory: categoryId == null,
      clearBrand: brandId == null,
      isLoadingMore: false,
    );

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
