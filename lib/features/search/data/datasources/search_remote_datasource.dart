import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../products/data/models/product_model.dart';
import '../../domain/entities/semantic_search_page.dart';

class SearchRemoteDataSource {
  final SupabaseClient supabase;

  static const String _productSelect = '''
    id,
    category_id,
    brand_id,
    name,
    slug,
    sku,
    description,
    price,
    compare_at_price,
    stock_quantity,
    specifications,
    is_active,
    is_featured,
    created_at,
    updated_at,
    product_images (
      id,
      product_id,
      image_url,
      alt_text,
      display_order,
      is_primary
    )
  ''';

  SearchRemoteDataSource(this.supabase);

  /// Fuzzy search using the search_products_paginated RPC.
  Future<List<ProductModel>> searchProducts(
    String query, {
    int page = 0,
    int limit = 10,
    String sortOption = 'newest',
  }) async {
    final searchQuery = query.trim();

    if (searchQuery.isEmpty) return [];

    final response = await supabase.rpc(
      'search_products_paginated',
      params: {
        'p_query': searchQuery,
        'p_page': page,
        'p_limit': limit,
        'p_sort_option': sortOption,
      },
    );

    final productIds = (response as List)
        .map((item) => item['id'] as String)
        .toList();

    if (productIds.isEmpty) return [];

    final productsResponse = await supabase
        .from('products')
        .select(_productSelect)
        .inFilter('id', productIds)
        .eq('is_active', true);

    final productsById = <String, ProductModel>{};

    for (final json in productsResponse) {
      final product = ProductModel.fromJson(Map<String, dynamic>.from(json));
      productsById[product.id] = product;
    }

    // Preserve the RPC ranking.
    return productIds
        .map((id) => productsById[id])
        .whereType<ProductModel>()
        .toList();
  }

  /// Hybrid fuzzy + Gemini semantic search with pagination and filters.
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
  }) async {
    final searchQuery = query.trim();

    if (searchQuery.isEmpty) {
      return SemanticSearchPage(
        products: [],
        page: page,
        pageSize: pageSize,
        hasMore: false,
        searchType: 'hybrid',
      );
    }

    final functionResponse = await supabase.functions.invoke(
      'search-products-semantic',
      body: {
        'query': searchQuery,
        'page': page,
        'page_size': pageSize,
        'match_threshold': matchThreshold,
        'category_id': categoryId,
        'brand_id': brandId,
        'min_price': minPrice,
        'max_price': maxPrice,
        'in_stock_only': inStockOnly,
        'discount_only': discountOnly,
      },
    );

    final responseData = functionResponse.data;

    if (responseData is! Map) {
      throw Exception('Invalid hybrid search response');
    }

    if (responseData['success'] != true) {
      throw Exception(responseData['error'] ?? 'Hybrid search failed');
    }

    final results = responseData['results'];

    if (results is! List) {
      throw Exception('Invalid search results');
    }

    final productIds = results
        .map((item) => item['product_id'] as String)
        .toList();

    if (productIds.isEmpty) {
      return SemanticSearchPage(
        products: [],
        page: (responseData['page'] as num?)?.toInt() ?? page,
        pageSize: (responseData['page_size'] as num?)?.toInt() ?? pageSize,
        hasMore: responseData['has_more'] == true,
        searchType: responseData['search_type']?.toString() ?? 'hybrid',
      );
    }

    final productsResponse = await supabase
        .from('products')
        .select(_productSelect)
        .inFilter('id', productIds)
        .eq('is_active', true);

    final productsById = <String, ProductModel>{};

    for (final json in productsResponse) {
      final product = ProductModel.fromJson(Map<String, dynamic>.from(json));
      productsById[product.id] = product;
    }

    // Preserve the ranking returned by the Edge Function.
    final products = productIds
        .map((id) => productsById[id])
        .whereType<ProductModel>()
        .toList();

    return SemanticSearchPage(
      products: products,
      page: (responseData['page'] as num?)?.toInt() ?? page,
      pageSize: (responseData['page_size'] as num?)?.toInt() ?? pageSize,
      hasMore: responseData['has_more'] == true,
      searchType: responseData['search_type']?.toString() ?? 'hybrid',
    );
  }

  /// Categories available to the search filter.
  Future<List<Map<String, dynamic>>> getCategories() async {
    final response = await supabase
        .from('categories')
        .select('id, name')
        .order('name');

    return List<Map<String, dynamic>>.from(response);
  }

  /// Brands available to the search filter.
  Future<List<Map<String, dynamic>>> getBrands() async {
    final response = await supabase
        .from('brands')
        .select('id, name')
        .order('name');

    return List<Map<String, dynamic>>.from(response);
  }
}
