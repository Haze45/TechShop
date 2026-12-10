import '../../../products/domain/entities/product_entity.dart';
import '../entities/semantic_search_page.dart';

abstract class SearchRepository {
  Future<List<ProductEntity>> searchProducts(
    String query, {
    int page = 0,
    int limit = 10,
    String sortOption = 'newest',
  });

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
  });

  Future<List<Map<String, dynamic>>> getCategories();

  Future<List<Map<String, dynamic>>> getBrands();
}
