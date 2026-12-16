import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/widgets/skeleton_box.dart';
import '../../../cart/presentation/viewmodels/cart_viewmodel.dart';
import '../../../products/domain/entities/product_entity.dart';
import '../../../products/presentation/providers/product_interaction_providers.dart';
import '../../../products/presentation/providers/product_providers.dart';
import '../providers/comparison_provider.dart';

class ComparisonScreen extends ConsumerWidget {
  const ComparisonScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedIds = ref.watch(comparisonProvider);

    // Read brands safely while the product catalog is loading.
    final productState = ref.watch(productViewModelProvider);
    final brands = productState.asData?.value.brands ?? [];

    if (selectedIds.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Compare Products')),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.compare_arrows,
                size: 70,
                color: Theme.of(context).colorScheme.primary,
              ),
              const SizedBox(height: 16),
              const Text('No products selected for comparison'),
              const SizedBox(height: 8),
              const Text('Add products using the compare button.'),
            ],
          ),
        ),
      );
    }

    final productAsyncList = selectedIds
        .map((id) => ref.watch(productDetailsProvider(id)))
        .toList();

    final isLoading = productAsyncList.any((item) => item.isLoading);

    Object? loadError;

    for (final item in productAsyncList) {
      if (item.hasError) {
        loadError = item.error;
        break;
      }
    }

    final products = productAsyncList
        .map((item) => item.asData?.value)
        .whereType<ProductEntity>()
        .toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Compare Products'),
        actions: [
          IconButton(
            tooltip: 'Clear comparison',
            onPressed: () {
              ref.read(comparisonProvider.notifier).clearComparison();
            },
            icon: const Icon(Icons.delete_outline),
          ),
        ],
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : loadError != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.error_outline,
                      size: 48,
                      color: Colors.red,
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Unable to load comparison products.',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      loadError.toString(),
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton.icon(
                      onPressed: () {
                        for (final id in selectedIds) {
                          ref.invalidate(productDetailsProvider(id));
                        }
                      },
                      icon: const Icon(Icons.refresh),
                      label: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            )
          : products.isEmpty
          ? const Center(
              child: Text(
                'No product details could be loaded. Please try again.',
                textAlign: TextAlign.center,
              ),
            )
          : _buildComparison(context, ref, products, brands),
    );
  }

  Widget _buildComparison(
    BuildContext context,
    WidgetRef ref,
    List<ProductEntity> products,
    List<Map<String, dynamic>> brands,
  ) {
    if (products.isEmpty) {
      return const Center(child: Text('No products available.'));
    }

    final categoryIds = products.map((p) => p.categoryId).toSet();

    if (categoryIds.length > 1) {
      return _buildCategoryMismatch(context, ref, products);
    }

    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildSectionHeading(
              context,
              'Selected Products (${products.length}/4)',
              'Review the products you want to compare.',
            ),

            const SizedBox(height: 16),

            _buildProductCards(context, ref, products, brands),

            const SizedBox(height: 28),

            _buildSectionHeading(
              context,
              'Specification Comparison',
              'Compare technical features side by side.',
            ),

            const SizedBox(height: 14),

            _buildSpecificationsTable(context, products),

            const SizedBox(height: 28),

            _buildSectionHeading(
              context,
              'Product Details',
              'Compare pricing, availability and other details.',
            ),

            const SizedBox(height: 14),

            _buildBasicComparisonTable(context, products, brands),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeading(
    BuildContext context,
    String title,
    String subtitle,
  ) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          subtitle,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }

  Widget _buildCategoryMismatch(
    BuildContext context,
    WidgetRef ref,
    List<ProductEntity> products,
  ) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Icon(Icons.warning_amber_rounded, size: 55, color: Colors.orange),
        const SizedBox(height: 12),
        Text(
          'Different product categories selected',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 8),
        const Text(
          'Please remove products from other categories. '
          'Smartphones can only be compared with smartphones, '
          'and laptops with laptops.',
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 20),
        ...products.map(
          (product) => ListTile(
            title: Text(product.name),
            subtitle: Text('Category ID: ${product.categoryId}'),
            trailing: IconButton(
              icon: const Icon(Icons.close),
              onPressed: () {
                ref.read(comparisonProvider.notifier).removeProduct(product.id);
              },
            ),
          ),
        ),
        const SizedBox(height: 12),
        OutlinedButton(
          onPressed: () {
            ref.read(comparisonProvider.notifier).clearComparison();
          },
          child: const Text('Clear Comparison'),
        ),
      ],
    );
  }

  Widget _buildProductCards(
    BuildContext context,
    WidgetRef ref,
    List<ProductEntity> products,
    List<Map<String, dynamic>> brands,
  ) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: products.map((product) {
          final primaryImages = product.images.where(
            (image) => image.isPrimary,
          );

          final imageUrl = product.images.isEmpty
              ? null
              : (primaryImages.isNotEmpty
                    ? primaryImages.first.imageUrl
                    : product.images.first.imageUrl);

          final inStock = product.stockQuantity > 0;

          return Container(
            width: 190,
            margin: const EdgeInsets.only(right: 12),
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: colors.outlineVariant),
              boxShadow: [
                BoxShadow(
                  color: colors.shadow.withValues(alpha: 0.04),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Product image
                ClipRRect(
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(18),
                    topRight: Radius.circular(18),
                  ),
                  child: Container(
                    height: 160,
                    width: double.infinity,
                    padding: const EdgeInsets.all(4),
                    color: colors.surfaceContainerLow,
                    child: imageUrl == null
                        ? Icon(
                            Icons.image_not_supported_outlined,
                            size: 48,
                            color: colors.onSurfaceVariant,
                          )
                        : CachedNetworkImage(
                            imageUrl: imageUrl,
                            fit: BoxFit.contain,
                            placeholder: (context, url) => const SkeletonBox(
                              width: double.infinity,
                              height: double.infinity,
                            ),
                            errorWidget: (context, url, error) => Icon(
                              Icons.broken_image_outlined,
                              color: colors.onSurfaceVariant,
                              size: 42,
                            ),
                          ),
                  ),
                ),

                Padding(
                  padding: const EdgeInsets.fromLTRB(10, 8, 10, 6),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Product name
                      SizedBox(
                        height: 36,
                        child: Text(
                          product.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),

                      const SizedBox(height: 5),

                      // Price
                      Text(
                        '₹${product.price.toStringAsFixed(0)}',
                        style: theme.textTheme.titleLarge?.copyWith(
                          color: colors.primary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),

                      if (product.compareAtPrice != null &&
                          product.compareAtPrice! > product.price)
                        Text(
                          '₹${product.compareAtPrice!.toStringAsFixed(0)}',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colors.onSurfaceVariant,
                            decoration: TextDecoration.lineThrough,
                          ),
                        ),

                      const SizedBox(height: 5),

                      // Brand
                      Text(
                        _getBrandName(product.brandId, brands),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),

                      const SizedBox(height: 10),

                      // Stock status
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: inStock
                                ? colors.primaryContainer
                                : colors.errorContainer,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            inStock ? 'In Stock' : 'Out of Stock',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: inStock
                                  ? colors.onPrimaryContainer
                                  : colors.onErrorContainer,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(height: 12),

                      // Add to cart
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          onPressed: !inStock
                              ? null
                              : () async {
                                  try {
                                    await ref
                                        .read(cartViewModelProvider.notifier)
                                        .addToCart(
                                          productId: product.id,
                                          quantity: 1,
                                        );

                                    try {
                                      await ref
                                          .read(
                                            productInteractionRepositoryProvider,
                                          )
                                          .recordInteraction(
                                            productId: product.id,
                                            interactionType: 'add_to_cart',
                                          );
                                    } catch (error) {
                                      debugPrint(
                                        'Add-to-cart tracking failed: $error',
                                      );
                                    }

                                    if (!context.mounted) return;

                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          '${product.name} added to cart!',
                                        ),
                                      ),
                                    );
                                  } catch (error) {
                                    if (!context.mounted) return;

                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          'Unable to add product: $error',
                                        ),
                                        backgroundColor: colors.error,
                                      ),
                                    );
                                  }
                                },
                          icon: const Icon(
                            Icons.shopping_cart_outlined,
                            size: 17,
                          ),
                          label: const Text('Add to Cart'),
                        ),
                      ),

                      // Remove from comparison
                      Center(
                        child: TextButton.icon(
                          onPressed: () {
                            ref
                                .read(comparisonProvider.notifier)
                                .removeProduct(product.id);
                          },
                          icon: const Icon(
                            Icons.remove_circle_outline,
                            size: 17,
                          ),
                          label: const Text('Remove'),
                          style: TextButton.styleFrom(
                            foregroundColor: colors.error,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildSpecificationsTable(
    BuildContext context,
    List<ProductEntity> products,
  ) {
    final allKeys = <String>{};

    for (final product in products) {
      allKeys.addAll(product.specifications.keys);
    }

    if (allKeys.isEmpty) {
      return _buildEmptyComparisonSection(
        context,
        'No specifications are available for these products.',
      );
    }

    final rows = allKeys.map((key) {
      return MapEntry(
        _formatLabel(key),
        products.map((product) {
          final value = product.specifications[key];

          if (value == null || value.toString().trim().isEmpty) {
            return 'Not specified';
          }

          return value.toString();
        }).toList(),
      );
    }).toList();

    return _buildComparisonMatrix(
      context: context,
      products: products,
      firstColumnTitle: 'Specification',
      rows: rows,
    );
  }

  Widget _buildBasicComparisonTable(
    BuildContext context,
    List<ProductEntity> products,
    List<Map<String, dynamic>> brands,
  ) {
    final rows = <String, String Function(ProductEntity)>{
      'Price': (p) => '₹${p.price.toStringAsFixed(0)}',
      'Original Price': (p) => p.compareAtPrice == null
          ? 'Not available'
          : '₹${p.compareAtPrice!.toStringAsFixed(0)}',
      'Brand': (p) => _getBrandName(p.brandId, brands),
      'Availability': (p) => p.isInStock ? 'In Stock' : 'Out of Stock',
      'Stock Quantity': (p) => p.stockQuantity.toString(),
      'SKU': (p) => p.sku,
      'Featured': (p) => p.isFeatured ? 'Yes' : 'No',
    };

    final tableRows = rows.entries.map((entry) {
      return MapEntry(entry.key, products.map(entry.value).toList());
    }).toList();

    return _buildComparisonMatrix(
      context: context,
      products: products,
      firstColumnTitle: 'Details',
      rows: tableRows,
    );
  }

  Widget _buildComparisonMatrix({
    required BuildContext context,
    required List<ProductEntity> products,
    required String firstColumnTitle,
    required List<MapEntry<String, List<String>>> rows,
  }) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    const labelWidth = 125.0;
    const productWidth = 155.0;

    final tableWidth = labelWidth + (products.length * productWidth);

    return Container(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: SizedBox(
            width: tableWidth,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Table header
                Container(
                  color: colors.surfaceContainerHighest,
                  child: Row(
                    children: [
                      _buildMatrixCell(
                        context: context,
                        width: labelWidth,
                        child: Text(
                          firstColumnTitle,
                          style: theme.textTheme.labelLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      ...products.map(
                        (product) => _buildMatrixCell(
                          context: context,
                          width: productWidth,
                          child: Text(
                            product.name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.labelLarge?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: colors.primary,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                Divider(height: 1, thickness: 1, color: colors.outlineVariant),

                // Comparison rows
                ...rows.asMap().entries.map((entry) {
                  final index = entry.key;
                  final row = entry.value;

                  final values = row.value;

                  final hasDifference = values.toSet().length > 1;

                  final backgroundColor = index.isEven
                      ? colors.surface
                      : colors.surfaceContainerLow;

                  return Container(
                    color: backgroundColor,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Specification name
                        _buildMatrixCell(
                          context: context,
                          width: labelWidth,
                          backgroundColor: backgroundColor,
                          child: Text(
                            row.key,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),

                        // Product values
                        ...values.map((value) {
                          return _buildMatrixCell(
                            context: context,
                            width: productWidth,
                            backgroundColor: hasDifference
                                ? colors.primaryContainer.withValues(
                                    alpha: 0.22,
                                  )
                                : backgroundColor,
                            child: Text(
                              value,
                              softWrap: true,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: value == 'Not specified'
                                    ? colors.onSurfaceVariant
                                    : colors.onSurface,
                              ),
                            ),
                          );
                        }),
                      ],
                    ),
                  );
                }),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMatrixCell({
    required BuildContext context,
    required double width,
    required Widget child,
    Color? backgroundColor,
  }) {
    return Container(
      width: width,
      constraints: const BoxConstraints(minHeight: 58),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(
        color: backgroundColor,
        border: Border(
          right: BorderSide(
            color: Theme.of(context).colorScheme.outlineVariant
                .withValues(alpha: 0.5),
          ),
        ),
      ),
      alignment: Alignment.centerLeft,
      child: child,
    );
  }

  Widget _buildEmptyComparisonSection(BuildContext context, String message) {
    final colors = Theme.of(context).colorScheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: colors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Column(
        children: [
          Icon(Icons.info_outline, size: 28, color: colors.onSurfaceVariant),
          const SizedBox(height: 8),
          Text(
            message,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(color: colors.onSurfaceVariant),
          ),
        ],
      ),
    );
  }

  String _getBrandName(int brandId, List<Map<String, dynamic>> brands) {
    for (final brand in brands) {
      final id = (brand['id'] as num?)?.toInt();

      if (id == brandId) {
        return brand['name']?.toString() ?? 'Unknown Brand';
      }
    }

    return 'Brand #$brandId';
  }

  String _formatLabel(String value) {
    return value
        .replaceAll('_', ' ')
        .split(' ')
        .map(
          (word) => word.isEmpty
              ? word
              : '${word[0].toUpperCase()}${word.substring(1)}',
        )
        .join(' ');
  }
}
