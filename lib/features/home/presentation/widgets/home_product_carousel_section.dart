import 'package:flutter/material.dart';

import '../../../products/domain/entities/product_entity.dart';
import '../../../products/presentation/widgets/product_card.dart';

class HomeProductCarouselSection extends StatelessWidget {
  final String title;
  final String subtitle;
  final List<ProductEntity> products;
  final Set<String>? wishlistProductIds;
  final ValueChanged<ProductEntity> onProductTap;
  final Future<void> Function(ProductEntity) onWishlistTap;
  final VoidCallback? onViewAll;
  final bool showProductCount;

  const HomeProductCarouselSection({
    super.key,
    required this.title,
    required this.subtitle,
    required this.products,
    required this.wishlistProductIds,
    required this.onProductTap,
    required this.onWishlistTap,
    this.onViewAll,
    this.showProductCount = false,
  });

  @override
  Widget build(BuildContext context) {
    if (products.isEmpty) {
      return const SizedBox.shrink();
    }

    final colorScheme = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 12),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: Theme.of(context).textTheme.titleLarge
                          ?.copyWith(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: Theme.of(context).textTheme.bodySmall
                          ?.copyWith(color: Colors.grey),
                    ),
                  ],
                ),
              ),
              if (onViewAll != null)
                TextButton(onPressed: onViewAll, child: const Text('View All'))
              else if (showProductCount)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: colorScheme.primary.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '${products.length} Products',
                    style: TextStyle(
                      color: colorScheme.primary,
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                    ),
                  ),
                ),
            ],
          ),
        ),
        SizedBox(
          height: 285,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            itemCount: products.length,
            itemBuilder: (context, index) {
              final product = products[index];

              return SizedBox(
                width: 180,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: ProductCard(
                    product: product,
                    isWishlisted:
                        wishlistProductIds?.contains(product.id) ?? false,
                    onTap: () => onProductTap(product),
                    onWishlistTap: () => onWishlistTap(product),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
