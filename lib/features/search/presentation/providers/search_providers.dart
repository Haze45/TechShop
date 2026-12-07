import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/supabase_provider.dart';
import '../../../products/domain/entities/product_entity.dart';
import '../../data/datasources/search_remote_datasource.dart';
import '../../data/repositories/search_repository_impl.dart';
import '../../domain/entities/semantic_search_page.dart';
import '../../domain/repositories/search_repository.dart';
import '../../domain/usecases/search_products_usecase.dart';

// --------------------------------------------------
// Search Data Source
// --------------------------------------------------

final searchRemoteDataSourceProvider = Provider<SearchRemoteDataSource>((ref) {
  return SearchRemoteDataSource(ref.watch(supabaseProvider));
});

// --------------------------------------------------
// Search Repository
// --------------------------------------------------

final searchRepositoryProvider = Provider<SearchRepository>((ref) {
  return SearchRepositoryImpl(ref.watch(searchRemoteDataSourceProvider));
});

// --------------------------------------------------
// Search Use Case
// --------------------------------------------------

final searchProductsUseCaseProvider = Provider<SearchProductsUseCase>((ref) {
  return SearchProductsUseCase(ref.watch(searchRepositoryProvider));
});

// --------------------------------------------------
// Fuzzy Search Results
// --------------------------------------------------

final searchResultsProvider =
    FutureProvider.family<List<ProductEntity>, String>((ref, query) {
      return ref.watch(searchProductsUseCaseProvider)(
        query,
        page: 0,
        limit: 20,
      );
    });

// --------------------------------------------------
// Search Suggestions
// --------------------------------------------------

final searchSuggestionsProvider =
    FutureProvider.family<List<ProductEntity>, String>((ref, query) {
      return ref.watch(searchProductsUseCaseProvider)(query, page: 0, limit: 5);
    });

// --------------------------------------------------
// Hybrid Semantic Search
// --------------------------------------------------

final semanticSearchResultsProvider =
    FutureProvider.family<SemanticSearchPage, String>((ref, query) {
      return ref
          .watch(searchProductsUseCaseProvider)
          .semanticSearch(query, page: 0, pageSize: 20, matchThreshold: 0.30);
    });

// --------------------------------------------------
// Search Category Filters
// --------------------------------------------------

final searchFilterCategoriesProvider =
    FutureProvider<List<Map<String, dynamic>>>((ref) {
      return ref.watch(searchRepositoryProvider).getCategories();
    });

// --------------------------------------------------
// Search Brand Filters
// --------------------------------------------------

final searchFilterBrandsProvider = FutureProvider<List<Map<String, dynamic>>>((
  ref,
) {
  return ref.watch(searchRepositoryProvider).getBrands();
});
