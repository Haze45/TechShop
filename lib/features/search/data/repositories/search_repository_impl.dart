import '../../../products/domain/entities/product_entity.dart';
import '../../domain/entities/semantic_search_page.dart';
import '../../domain/repositories/search_repository.dart';
import '../datasources/search_remote_datasource.dart';

class SearchRepositoryImpl implements SearchRepository {
  final SearchRemoteDataSource remoteDataSource;

  SearchRepositoryImpl(this.remoteDataSource);

  @override
  Future<List<ProductEntity>> searchProducts(
    String query, {
    int page = 0,
    int limit = 10,
    String sortOption = 'newest',
  }) {
    return remoteDataSource.searchProducts(
      query,
      page: page,
      limit: limit,
      sortOption: sortOption,
    );
  }

  @override
  Future<SemanticSearchPage> searchProductsSemantic(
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
    return remoteDataSource.searchProductsSemantic(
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

  @override
  Future<List<Map<String, dynamic>>> getCategories() {
    return remoteDataSource.getCategories();
  }

  @override
  Future<List<Map<String, dynamic>>> getBrands() {
    return remoteDataSource.getBrands();
  }
}
