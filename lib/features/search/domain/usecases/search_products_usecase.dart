import '../../../products/domain/entities/product_entity.dart';
import '../entities/semantic_search_page.dart';
import '../repositories/search_repository.dart';

class SearchProductsUseCase {
  final SearchRepository repository;

  SearchProductsUseCase(this.repository);

  Future<List<ProductEntity>> call(
    String query, {
    int page = 0,
    int limit = 10,
    String sortOption = 'newest',
  }) {
    return repository.searchProducts(
      query,
      page: page,
      limit: limit,
      sortOption: sortOption,
    );
  }

  Future<SemanticSearchPage> semanticSearch(
    String query, {
    int page = 0,
    int pageSize = 20,
    double matchThreshold = 0.30,
    int? categoryId,
    int? brandId,
    double? minPrice,
    double? maxPrice,
    bool inStockOnly = false,
    bool discountOnly = false,
  }) {
    return repository.searchProductsSemantic(
      query,
      page: page,
      pageSize: pageSize,
      matchThreshold: matchThreshold,
      categoryId: categoryId,
      brandId: brandId,
      minPrice: minPrice,
      maxPrice: maxPrice,
      inStockOnly: inStockOnly,
      discountOnly: discountOnly,
    );
  }
}
