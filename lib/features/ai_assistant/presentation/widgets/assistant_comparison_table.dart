import 'package:flutter/material.dart';

import '../../../products/domain/entities/product_entity.dart';

class AssistantComparisonTable extends StatelessWidget {
  final ProductEntity firstProduct;
  final ProductEntity secondProduct;

  const AssistantComparisonTable({
    super.key,
    required this.firstProduct,
    required this.secondProduct,
  });

  String _price(double value) {
    return '₹${value.toStringAsFixed(0)}';
  }

  String _value(dynamic value) {
    if (value == null) return '—';
    if (value is Map || value is List) return value.toString();
    final text = value.toString().trim();
    return text.isEmpty ? '—' : text;
  }

  Widget _cell(String value, {bool header = false, bool emphasized = false}) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Text(
          value,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 12,
            fontWeight: header || emphasized
                ? FontWeight.w600
                : FontWeight.normal,
          ),
        ),
      ),
    );
  }

  Widget _row(
    BuildContext context,
    String label,
    String first,
    String second, {
    bool emphasized = false,
  }) {
    return Container(
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: Theme.of(context).dividerColor),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: Text(
                label,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          _cell(first, emphasized: emphasized),
          _cell(second, emphasized: emphasized),
        ],
      ),
    );
  }

  List<String> _buildInsights() {
    final insights = <String>[];

    if (firstProduct.price < secondProduct.price) {
      insights.add(
        '${firstProduct.name} has the lower price '
        '(${_price(firstProduct.price)}).',
      );
    } else if (secondProduct.price < firstProduct.price) {
      insights.add(
        '${secondProduct.name} has the lower price '
        '(${_price(secondProduct.price)}).',
      );
    } else {
      insights.add('Both products have the same selling price.');
    }

    if (firstProduct.isInStock && !secondProduct.isInStock) {
      insights.add('${firstProduct.name} is currently in stock.');
    } else if (!firstProduct.isInStock && secondProduct.isInStock) {
      insights.add('${secondProduct.name} is currently in stock.');
    } else if (!firstProduct.isInStock && !secondProduct.isInStock) {
      insights.add('Both products are currently out of stock.');
    } else {
      insights.add('Both products are currently in stock.');
    }

    final commonKeys = firstProduct.specifications.keys.toSet().intersection(
      secondProduct.specifications.keys.toSet(),
    );

    final differentSpecs = commonKeys.where((key) {
      return _value(firstProduct.specifications[key]) !=
          _value(secondProduct.specifications[key]);
    }).toList();

    if (differentSpecs.isNotEmpty) {
      insights.add(
        'These products differ in ${differentSpecs.length} '
        'shared specification(s): ${differentSpecs.join(", ")}.',
      );
    } else if (commonKeys.isNotEmpty) {
      insights.add('The available shared specifications have matching values.');
    } else {
      insights.add(
        'There are no common specifications available for comparison.',
      );
    }

    return insights;
  }

  @override
  Widget build(BuildContext context) {
    final firstSpecs = firstProduct.specifications;
    final secondSpecs = secondProduct.specifications;

    final specificationKeys = <String>{
      ...firstSpecs.keys,
      ...secondSpecs.keys,
    }.toList()..sort();

    return Card(
      margin: const EdgeInsets.only(top: 8, bottom: 16),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.all(14),
            child: Text(
              'Product Comparison',
              style: Theme.of(context).textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
          ),

          Row(
            children: [
              const Expanded(
                child: Padding(
                  padding: EdgeInsets.all(10),
                  child: Text(
                    'Feature',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ),
              _cell(firstProduct.name, header: true),
              _cell(secondProduct.name, header: true),
            ],
          ),

          const Divider(height: 1),

          _row(
            context,
            'Price',
            _price(firstProduct.price),
            _price(secondProduct.price),
            emphasized: true,
          ),

          _row(
            context,
            'Original price',
            firstProduct.compareAtPrice == null
                ? '—'
                : _price(firstProduct.compareAtPrice!),
            secondProduct.compareAtPrice == null
                ? '—'
                : _price(secondProduct.compareAtPrice!),
          ),

          _row(
            context,
            'Availability',
            firstProduct.isInStock ? 'In Stock' : 'Out of Stock',
            secondProduct.isInStock ? 'In Stock' : 'Out of Stock',
          ),

          _row(
            context,
            'Discount',
            '${firstProduct.discountPercentage.toStringAsFixed(0)}%',
            '${secondProduct.discountPercentage.toStringAsFixed(0)}%',
          ),

          for (final key in specificationKeys)
            _row(
              context,
              key
                  .replaceAll('_', ' ')
                  .split(' ')
                  .map(
                    (word) => word.isEmpty
                        ? word
                        : '${word[0].toUpperCase()}${word.substring(1)}',
                  )
                  .join(' '),
              _value(firstSpecs[key]),
              _value(secondSpecs[key]),
            ),

          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Quick Insights',
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 10),
                ..._buildInsights().map(
                  (insight) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.check_circle_outline, size: 18),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            insight,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
