import 'package:flutter/material.dart';

import '../../../products/presentation/viewmodels/product_state.dart';

class HomeBrandSection extends StatelessWidget {
  final ProductState state;
  final ValueChanged<int?> onBrandSelected;

  const HomeBrandSection({
    super.key,
    required this.state,
    required this.onBrandSelected,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 22, 16, 12),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'Shop by Brand',
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
              ),
              Text(
                '${state.brands.length} Brands',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: colorScheme.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),

        SizedBox(
          height: 36,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            children: [
              _BrandChip(
                label: 'All Brands',
                selected: state.selectedBrandId == null,
                onTap: () => onBrandSelected(null),
              ),

              ...state.brands.map((brand) {
                final brandId = (brand['id'] as num).toInt();
                final brandName = brand['name'] as String;

                return _BrandChip(
                  label: brandName,
                  selected: state.selectedBrandId == brandId,
                  onTap: () => onBrandSelected(brandId),
                );
              }),
            ],
          ),
        ),
      ],
    );
  }
}

class _BrandChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _BrandChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeInOut,
        child: Material(
          color: selected
              ? colorScheme.primary
              : colorScheme.surfaceContainerLow,
          shape: StadiumBorder(
            side: BorderSide(
              color: selected
                  ? colorScheme.primary
                  : colorScheme.outlineVariant.withValues(alpha: 0.55),
            ),
          ),
          child: InkWell(
            onTap: onTap,
            customBorder: const StadiumBorder(),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              child: Center(
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: selected
                        ? colorScheme.onPrimary
                        : colorScheme.onSurface,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
