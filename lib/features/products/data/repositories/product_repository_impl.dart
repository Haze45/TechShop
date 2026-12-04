import '../../domain/entities/product_entity.dart';
import '../../domain/entities/semantic_search_page.dart';
import '../../domain/repositories/product_repository.dart';
import '../datasources/product_remote_datasource.dart';

class ProductRepositoryImpl implements ProductRepository {
  final ProductRemoteDataSource remoteDataSource;

  ProductRepositoryImpl(this.remoteDataSource);

  @override
  Future<List<ProductEntity>> getProducts({
    int page = 0,
    int limit = 10,
    String sortOption = 'newest',
  }) {
    return remoteDataSource.getProducts(
      page: page,
      limit: limit,
      sortOption: sortOption,
    );
  }

  @override
  Future<List<ProductEntity>> getFeaturedProducts({int limit = 10}) {
    return remoteDataSource.getFeaturedProducts(limit: limit);
  }

  @override
  Future<ProductEntity?> getProductById(String productId) {
    return remoteDataSource.getProductById(productId);
  }

  @override
  Future<List<ProductEntity>> getProductsByCategory({
    required int categoryId,
    int page = 0,
    int limit = 10,
    String sortOption = 'newest',
  }) {
    return remoteDataSource.getProductsByCategory(
      categoryId: categoryId,
      page: page,
      limit: limit,
      sortOption: sortOption,
    );
  }

  @override
  Future<List<ProductEntity>> getProductsByBrand({
    required int brandId,
    int page = 0,
    int limit = 10,
    String sortOption = 'newest',
  }) {
    return remoteDataSource.getProductsByBrand(
      brandId: brandId,
      page: page,
      limit: limit,
      sortOption: sortOption,
    );
  }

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
  }) {
    return remoteDataSource.searchProductsSemantic(
      query,
      page: page,
      pageSize: pageSize,
      matchThreshold: matchThreshold,
      categoryId: categoryId,
      brandId: brandId,
    );
  }

  @override
  Future<List<ProductEntity>> getRelatedProducts({
    required int categoryId,
    required String excludeProductId,
    int limit = 10,
  }) {
    return remoteDataSource.getRelatedProducts(
      categoryId: categoryId,
      excludeProductId: excludeProductId,
      limit: limit,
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
