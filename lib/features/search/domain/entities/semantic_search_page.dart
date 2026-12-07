import '../../../products/domain/entities/product_entity.dart';

class SemanticSearchPage {
  final List<ProductEntity> products;
  final int page;
  final int pageSize;
  final bool hasMore;
  final String searchType;

  const SemanticSearchPage({
    required this.products,
    required this.page,
    required this.pageSize,
    required this.hasMore,
    required this.searchType,
  });
}
