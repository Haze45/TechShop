import 'package:flutter/material.dart';

import '../../../products/presentation/viewmodels/product_state.dart';

class HomeProductToolbar extends StatelessWidget {
  final ProductState state;
  final ValueChanged<ProductSortOption> onSortChanged;
  final ValueChanged<int?> onCategorySelected;
  final ValueChanged<int?> onBrandSelected;
  final VoidCallback onClearFilters;
  final Function(int? categoryId, int? brandId) onFiltersApplied;

  const HomeProductToolbar({
    super.key,
    required this.state,
    required this.onSortChanged,
    required this.onCategorySelected,
    required this.onBrandSelected,
    required this.onClearFilters,
    required this.onFiltersApplied,
  });

  String _sortLabel(ProductSortOption option) {
    switch (option) {
      case ProductSortOption.newest:
        return 'Newest First';
      case ProductSortOption.priceLowToHigh:
        return 'Price: Low to High';
      case ProductSortOption.priceHighToLow:
        return 'Price: High to Low';
      case ProductSortOption.nameAscending:
        return 'Name: A to Z';
    }
  }

  String? get _selectedCategoryName {
    if (state.selectedCategoryId == null) return null;

    for (final category in state.categories) {
      if ((category['id'] as num).toInt() == state.selectedCategoryId) {
        return category['name'] as String?;
      }
    }
    return 'Category';
  }

  String? get _selectedBrandName {
    if (state.selectedBrandId == null) return null;

    for (final brand in state.brands) {
      if ((brand['id'] as num).toInt() == state.selectedBrandId) {
        return brand['name'] as String?;
      }
    }
    return 'Brand';
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final categoryName = _selectedCategoryName;
    final brandName = _selectedBrandName;
    final hasFilters = categoryName != null || brandName != null;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 12),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: colorScheme.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: colorScheme.outlineVariant.withValues(alpha: 0.5),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Products',
                    style: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                ),
                Text(
                  '${state.products.length} loaded',
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: colorScheme.onSurfaceVariant),
                ),
              ],
            ),

            const SizedBox(height: 12),

            Row(
              children: [
                Expanded(
                  child: _ToolbarButton(
                    icon: Icons.tune_rounded,
                    label: 'Filter',
                    onTap: () => _showFilterSheet(context),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _ToolbarButton(
                    icon: Icons.swap_vert_rounded,
                    label: 'Sort',
                    onTap: () => _showSortSheet(context),
                  ),
                ),
              ],
            ),

            if (hasFilters) ...[
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  if (categoryName != null)
                    _ActiveFilterChip(
                      label: categoryName,
                      onRemove: () => onCategorySelected(null),
                    ),
                  if (brandName != null)
                    _ActiveFilterChip(
                      label: brandName,
                      onRemove: () => onBrandSelected(null),
                    ),
                  ActionChip(
                    label: const Text('Clear all'),
                    onPressed: onClearFilters,
                    visualDensity: VisualDensity.compact,
                    backgroundColor: colorScheme.surfaceContainerHighest,
                    side: BorderSide.none,
                    labelStyle: TextStyle(
                      color: colorScheme.onSurface,
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  void _showSortSheet(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Sort Products',
                  style: Theme.of(context).textTheme.titleLarge
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                ...ProductSortOption.values.map((option) {
                  return RadioListTile<ProductSortOption>(
                    value: option,
                    groupValue: state.sortOption,
                    title: Text(_sortLabel(option)),
                    contentPadding: EdgeInsets.zero,
                    activeColor: colorScheme.primary,
                    onChanged: (value) {
                      if (value == null) return;
                      onSortChanged(value);
                      Navigator.pop(sheetContext);
                    },
                  );
                }),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showFilterSheet(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    int? selectedCategory = state.selectedCategoryId;
    int? selectedBrand = state.selectedBrandId;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return SafeArea(
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  20,
                  20,
                  20,
                  20 + MediaQuery.viewInsetsOf(context).bottom,
                ),
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Filter Products',
                              style: Theme.of(context).textTheme.titleLarge
                                  ?.copyWith(fontWeight: FontWeight.bold),
                            ),
                          ),
                          TextButton(
                            onPressed: () {
                              setSheetState(() {
                                selectedCategory = null;
                                selectedBrand = null;
                              });
                            },
                            child: const Text('Reset'),
                          ),
                        ],
                      ),

                      const SizedBox(height: 20),

                      Text(
                        'Category',
                        style: Theme.of(context).textTheme.titleSmall
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 10),

                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          ChoiceChip(
                            label: const Text('All'),
                            selected: selectedCategory == null,
                            onSelected: (_) {
                              setSheetState(() {
                                selectedCategory = null;
                              });
                            },
                          ),
                          ...state.categories.map((category) {
                            final id = (category['id'] as num).toInt();
                            final name =
                                category['name'] as String? ?? 'Category';

                            return ChoiceChip(
                              label: Text(name),
                              selected: selectedCategory == id,
                              onSelected: (_) {
                                setSheetState(() {
                                  selectedCategory = id;
                                });
                              },
                            );
                          }),
                        ],
                      ),

                      const SizedBox(height: 20),

                      Text(
                        'Brand',
                        style: Theme.of(context).textTheme.titleSmall
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 10),

                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          ChoiceChip(
                            label: const Text('All'),
                            selected: selectedBrand == null,
                            onSelected: (_) {
                              setSheetState(() {
                                selectedBrand = null;
                              });
                            },
                          ),
                          ...state.brands.map((brand) {
                            final id = (brand['id'] as num).toInt();
                            final name = brand['name'] as String? ?? 'Brand';

                            return ChoiceChip(
                              label: Text(name),
                              selected: selectedBrand == id,
                              onSelected: (_) {
                                setSheetState(() {
                                  selectedBrand = id;
                                });
                              },
                            );
                          }),
                        ],
                      ),

                      const SizedBox(height: 24),

                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: FilledButton(
                          onPressed: () {
                            Navigator.pop(sheetContext);

                            onFiltersApplied(selectedCategory, selectedBrand);
                          },
                          child: const Text('Apply Filters'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class _ToolbarButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _ToolbarButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return SizedBox(
      height: 46,
      child: OutlinedButton.icon(
        onPressed: onTap,
        icon: Icon(icon, size: 19),
        label: Text(label),
        style: OutlinedButton.styleFrom(
          foregroundColor: colorScheme.onSurface,
          side: BorderSide(
            color: colorScheme.outlineVariant.withValues(alpha: 0.6),
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(11),
          ),
          textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
        ),
      ),
    );
  }
}

class _ActiveFilterChip extends StatelessWidget {
  final String label;
  final VoidCallback onRemove;

  const _ActiveFilterChip({required this.label, required this.onRemove});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return InputChip(
      label: Text(label),
      onDeleted: onRemove,
      deleteIcon: const Icon(Icons.close_rounded, size: 15),
      visualDensity: VisualDensity.compact,
      backgroundColor: colorScheme.surfaceContainerHighest,
      side: BorderSide.none,
      labelStyle: TextStyle(
        color: colorScheme.onSurface,
        fontSize: 12,
        fontWeight: FontWeight.w600,
      ),
    );
  }
}
