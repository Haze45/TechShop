import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../../comparison/presentation/widgets/comparison_button.dart';

class HomeSearchHeader extends StatelessWidget {
  const HomeSearchHeader({
    super.key,
    required this.onTap,
    required this.topInset,
  });

  final VoidCallback onTap;
  final double topInset;

  @override
  Widget build(BuildContext context) {
    return SliverPersistentHeader(
      pinned: true,
      floating: true,
      delegate: _HomeSearchHeaderDelegate(onTap: onTap, topInset: topInset),
    );
  }
}

class _HomeSearchHeaderDelegate extends SliverPersistentHeaderDelegate {
  _HomeSearchHeaderDelegate({required this.onTap, required this.topInset});

  final VoidCallback onTap;
  final double topInset;

  static const double toolbarHeight = 56;
  static const double searchAreaHeight = 72;

  @override
  double get minExtent => topInset + searchAreaHeight;

  @override
  double get maxExtent => topInset + toolbarHeight + searchAreaHeight;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    final colorScheme = Theme.of(context).colorScheme;

    final progress = Curves.easeInOutCubic.transform(
      (shrinkOffset / toolbarHeight).clamp(0.0, 1.0),
    );

    return ClipRect(
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 8, sigmaY: 8),
        child: Container(
          color: colorScheme.surface.withValues(alpha: 0.40),
          child: Stack(
            children: [
              // TechShop branding and Compare button.
              Positioned(
                top: topInset,
                left: 0,
                right: 0,
                height: toolbarHeight,
                child: IgnorePointer(
                  ignoring: progress > 0.95,
                  child: Opacity(
                    opacity: 1.0 - progress,
                    child: Transform.translate(
                      offset: Offset(0, -toolbarHeight * progress),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Row(
                          children: [
                            Text(
                              'TechShop',
                              style: Theme.of(context).textTheme.titleLarge
                                  ?.copyWith(fontWeight: FontWeight.bold),
                            ),
                            const Spacer(),
                            ComparisonButton(),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),

              // Pinned search field.
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: searchAreaHeight,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(30),
                    child: Material(
                      color: colorScheme.surface.withValues(alpha: 0.94),
                      child: InkWell(
                        onTap: onTap,
                        borderRadius: BorderRadius.circular(30),
                        child: Container(
                          height: 56,
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(30),
                            border: Border.all(
                              color: colorScheme.outlineVariant.withValues(
                                alpha: 0.65,
                              ),
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.search,
                                size: 25,
                                color: colorScheme.onSurface,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  'Search smartphones and laptops',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 15,
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ),
                              Icon(
                                Icons.mic_none_rounded,
                                size: 23,
                                color: colorScheme.onSurface,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  bool shouldRebuild(covariant _HomeSearchHeaderDelegate oldDelegate) {
    return oldDelegate.onTap != onTap || oldDelegate.topInset != topInset;
  }
}
