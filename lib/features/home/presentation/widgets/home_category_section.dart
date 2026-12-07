import 'package:flutter/material.dart';

import '../../../products/presentation/viewmodels/product_state.dart';

class HomeCategorySection extends StatelessWidget {
  final ProductState state;
  final ValueChanged<int?> onCategorySelected;

  const HomeCategorySection({
    super.key,
    required this.state,
    required this.onCategorySelected,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 12),
          child: Text(
            'Shop by Category',
            style: Theme.of(context).textTheme.titleLarge
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
        ),
        SizedBox(
          height: 125,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            children: [
              _CategoryCard(
                name: 'All Products',
                icon: Icons.devices_other,
                color: const Color(0xFF1565C0),
                isSelected: state.selectedCategoryId == null,
                onTap: () => onCategorySelected(null),
              ),
              ...state.categories.map((category) {
                final id = (category['id'] as num).toInt();
                final name = category['name'] as String? ?? 'Category';
                final isSmartphone = name.toLowerCase().contains('smartphone');

                return _CategoryCard(
                  name: name,
                  icon: isSmartphone ? Icons.smartphone : Icons.laptop_mac,
                  color: isSmartphone
                      ? const Color(0xFF00897B)
                      : const Color(0xFF6A1B9A),
                  isSelected: state.selectedCategoryId == id,
                  onTap: () => onCategorySelected(id),
                );
              }),
            ],
          ),
        ),
      ],
    );
  }
}

class _CategoryCard extends StatelessWidget {
  final String name;
  final IconData icon;
  final Color color;
  final bool isSelected;
  final VoidCallback onTap;

  const _CategoryCard({
    required this.name,
    required this.icon,
    required this.color,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: 115,
        margin: const EdgeInsets.only(right: 12),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: color.withValues(alpha: isSelected ? 0.20 : 0.08),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? color : color.withValues(alpha: 0.20),
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 38, color: color),
            const SizedBox(height: 10),
            Text(
              name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
