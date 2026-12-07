import 'package:flutter/material.dart';

class HomeEmptyProducts extends StatelessWidget {
  final bool hasActiveFilters;
  final VoidCallback onClearFilters;

  const HomeEmptyProducts({
    super.key,
    required this.hasActiveFilters,
    required this.onClearFilters,
  });

  @override
  Widget build(BuildContext context) {
    return SliverFillRemaining(
      hasScrollBody: false,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.inventory_2_outlined,
                size: 60,
                color: Colors.grey,
              ),
              const SizedBox(height: 16),
              const Text(
                'No products available',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              const Text(
                'There are currently no products to display.',
                textAlign: TextAlign.center,
              ),
              if (hasActiveFilters) ...[
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: onClearFilters,
                  child: const Text('Clear Filters'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
