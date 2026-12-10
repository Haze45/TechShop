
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

  IconData _categoryIcon(String name) {
    final value = name.toLowerCase();

    if (value.contains('smartphone') || value.contains('mobile')) {
      return Icons.smartphone_rounded;
    }
    if (value.contains('laptop') || value.contains('computer')) {
      return Icons.laptop_mac_rounded;
    }
    if (value.contains('tablet')) {
      return Icons.tablet_mac_rounded;
    }
    if (value.contains('watch')) {
      return Icons.watch_rounded;
    }
    if (value.contains('camera')) {
      return Icons.camera_alt_rounded;
    }
    if (value.contains('accessor')) {
      return Icons.devices_other_rounded;
    }

    return Icons.category_rounded;
  }

  bool _isExcludedCategory(String name) {
    final value = name.toLowerCase();

    return value.contains('audio') ||
        value.contains('headphone') ||
        value.contains('earphone');
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    final visibleCategories = state.categories.where((category) {
      final name = category['name'] as String? ?? '';
      return !_isExcludedCategory(name);
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 24, 16, 16),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'Categories',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Text(
                'Explore',
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: colorScheme.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),

        SizedBox(
          height: 104,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            children: [
              _CategoryItem(
                name: 'All Products',
                icon: Icons.grid_view_rounded,
                isSelected: state.selectedCategoryId == null,
                onTap: () => onCategorySelected(null),
              ),

              ...visibleCategories.map((category) {
                final id = (category['id'] as num).toInt();
                final name = category['name'] as String? ?? 'Category';

                return _CategoryItem(
                  name: name,
                  icon: _categoryIcon(name),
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

class _CategoryItem extends StatelessWidget {
  final String name;
  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;

  const _CategoryItem({
    required this.name,
    required this.icon,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return SizedBox(
      width: 88,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.start,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeInOut,
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isSelected
                    ? colorScheme.primary
                    : colorScheme.surfaceContainerHigh,
              ),
              child: Icon(
                icon,
                size: 29,
                color: isSelected
                    ? colorScheme.onPrimary
                    : colorScheme.onSurfaceVariant,
              ),
            ),

            const SizedBox(height: 9),

            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  fontWeight:
                  isSelected ? FontWeight.bold : FontWeight.w500,
                  color: isSelected
                      ? colorScheme.primary
                      : colorScheme.onSurface,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
