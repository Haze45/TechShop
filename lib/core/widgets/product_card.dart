import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tech_shop/core/widgets/skeleton_box.dart';

import '../../features/comparison/presentation/providers/comparison_provider.dart';
import '../../features/reviews/presentation/widgets/product_rating_widget.dart';

class ProductCard extends ConsumerWidget {
  final String productId;
  final String name;
  final String brand;
  final String imageUrl;
  final double price;
  final double? oldPrice;
  final double rating;
  final bool isWishlisted;
  final int categoryId;

  final VoidCallback? onTap;
  final VoidCallback? onWishlistTap;

  const ProductCard({
    super.key,
    required this.name,
    required this.brand,
    required this.imageUrl,
    required this.price,
    this.oldPrice,
    this.rating = 0,
    this.isWishlisted = false,
    this.onTap,
    this.onWishlistTap,
    required this.productId,
    required this.categoryId,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final comparisonIds = ref.watch(comparisonProvider);
    final isCompared = comparisonIds.contains(productId);

    return Card(
      elevation: 0,
      color: theme.colorScheme.surface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: theme.dividerColor.withValues(alpha: 0.2)),
      ),

      child: InkWell(
        onTap: onTap,

        child: Padding(
          padding: const EdgeInsets.all(10),

          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Product Image and Wishlist
              Expanded(
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: CachedNetworkImage(
                        imageUrl: imageUrl,
                        fit: BoxFit.contain,

                        placeholder: (context, url) => const Padding(
                          padding: EdgeInsets.all(8),
                          child: SkeletonBox(
                            width: double.infinity,
                            height: double.infinity,
                            borderRadius: BorderRadius.all(Radius.circular(10)),
                          ),
                        ),

                        errorWidget: (context, url, error) {
                          return const Icon(
                            Icons.image_not_supported_outlined,
                            size: 40,
                          );
                        },
                      ),
                    ),

                    Positioned(
                      top: 0,
                      right: 0,

                      child: IconButton(
                        onPressed: onWishlistTap,

                        icon: Icon(
                          isWishlisted ? Icons.favorite : Icons.favorite_border,
                          color: isWishlisted
                              ? Colors.red
                              : theme.colorScheme.onSurface,
                        ),
                      ),
                    ),
                    Positioned(
                      bottom: 0,
                      right: 0,
                      child: IconButton.filledTonal(
                        tooltip: isCompared
                            ? 'Remove from comparison'
                            : 'Compare product',
                        onPressed: () {
                          try {
                            if (isCompared) {
                              ref
                                  .read(comparisonProvider.notifier)
                                  .removeProduct(productId);
                            } else {
                              ref
                                  .read(comparisonProvider.notifier)
                                  .addProduct(
                                    productId,
                                    categoryId: categoryId,
                                  );
                            }

                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  isCompared
                                      ? 'Removed from comparison'
                                      : 'Added to comparison',
                                ),
                              ),
                            );
                          } catch (error) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(error.toString())),
                            );
                          }
                        },
                        icon: Icon(
                          isCompared
                              ? Icons.compare_arrows
                              : Icons.compare_arrows_outlined,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 8),

              // Brand
              Text(
                brand,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall,
              ),

              const SizedBox(height: 4),

              // Product Name
              Text(
                name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),

              const SizedBox(height: 6),

              // Rating
              ProductRatingWidget(productId: productId, starSize: 15),

              const SizedBox(height: 6),

              // Price
              Row(
                children: [
                  Flexible(
                    child: Text(
                      '₹${price.toStringAsFixed(0)}',
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),

                  if (oldPrice != null) ...[
                    const SizedBox(width: 6),

                    Flexible(
                      child: Text(
                        '₹${oldPrice!.toStringAsFixed(0)}',
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          decoration: TextDecoration.lineThrough,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
