import 'package:flutter/material.dart';

import '../../../products/domain/entities/product_entity.dart';
import '../../../products/presentation/widgets/product_card.dart';

class HomeProductGrid extends StatelessWidget {
  final List<ProductEntity> products;
  final Set<String>? wishlistProductIds;
  final ValueChanged<ProductEntity> onProductTap;
  final Future<void> Function(ProductEntity) onWishlistTap;

  const HomeProductGrid({
    super.key,
    required this.products,
    required this.wishlistProductIds,
    required this.onProductTap,
    required this.onWishlistTap,
  });

  @override
  Widget build(BuildContext context) {
    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      sliver: SliverGrid(
        delegate: SliverChildBuilderDelegate(
          (context, index) {
            final product = products[index];

            return ProductCard(
              product: product,
              isWishlisted: wishlistProductIds?.contains(product.id) ?? false,
              onTap: () => onProductTap(product),
              onWishlistTap: () => onWishlistTap(product),
            );
          },
          childCount: products.length,
          addAutomaticKeepAlives: false,
        ),
        gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
          maxCrossAxisExtent: 220,
          mainAxisSpacing: 14,
          crossAxisSpacing: 12,
          childAspectRatio: 0.58,
        ),
      ),
    );
  }
}
