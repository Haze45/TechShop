import '../../domain/entities/product_entity.dart';

enum ProductSortOption { newest, priceLowToHigh, priceHighToLow, nameAscending }

class ProductState {
  final List<ProductEntity> products;
  final List<ProductEntity> featuredProducts;
  final List<Map<String, dynamic>> categories;
  final List<Map<String, dynamic>> brands;

  final int? selectedCategoryId;
  final int? selectedBrandId;

  final int currentPage;
  final bool hasMore;
  final bool isLoadingMore;

  final ProductSortOption sortOption;

  const ProductState({
    this.products = const [],
    this.featuredProducts = const [],
    this.categories = const [],
    this.brands = const [],
    this.selectedCategoryId,
    this.selectedBrandId,
    this.currentPage = 0,
    this.hasMore = true,
    this.isLoadingMore = false,
    this.sortOption = ProductSortOption.newest,
  });

  ProductState copyWith({
    List<ProductEntity>? products,
    List<ProductEntity>? featuredProducts,
    List<Map<String, dynamic>>? categories,
    List<Map<String, dynamic>>? brands,
    int? selectedCategoryId,
    int? selectedBrandId,
    int? currentPage,
    bool? hasMore,
    bool? isLoadingMore,
    bool clearCategory = false,
    bool clearBrand = false,
    ProductSortOption? sortOption,
  }) {
    return ProductState(
      products: products ?? this.products,
      featuredProducts: featuredProducts ?? this.featuredProducts,
      categories: categories ?? this.categories,
      brands: brands ?? this.brands,
      selectedCategoryId: clearCategory
          ? null
          : selectedCategoryId ?? this.selectedCategoryId,
      selectedBrandId: clearBrand
          ? null
          : selectedBrandId ?? this.selectedBrandId,
      currentPage: currentPage ?? this.currentPage,
      hasMore: hasMore ?? this.hasMore,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      sortOption: sortOption ?? this.sortOption,
    );
  }
}
