import 'package:flutter/material.dart';

import '../../../products/presentation/viewmodels/product_state.dart';

class HomeSortDropdown extends StatelessWidget {
  final ProductState state;
  final ValueChanged<ProductSortOption> onSortChanged;

  const HomeSortDropdown({
    super.key,
    required this.state,
    required this.onSortChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          const Text('Sort by:', style: TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(width: 12),
          DropdownButton<ProductSortOption>(
            value: state.sortOption,
            underline: const SizedBox(),
            borderRadius: BorderRadius.circular(12),
            items: const [
              DropdownMenuItem(
                value: ProductSortOption.newest,
                child: Text('Newest First'),
              ),
              DropdownMenuItem(
                value: ProductSortOption.priceLowToHigh,
                child: Text('Price: Low to High'),
              ),
              DropdownMenuItem(
                value: ProductSortOption.priceHighToLow,
                child: Text('Price: High to Low'),
              ),
              DropdownMenuItem(
                value: ProductSortOption.nameAscending,
                child: Text('Name: A to Z'),
              ),
            ],
            onChanged: (option) {
              if (option != null) {
                onSortChanged(option);
              }
            },
          ),
        ],
      ),
    );
  }
}
