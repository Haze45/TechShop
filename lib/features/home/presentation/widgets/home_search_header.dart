import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../comparison/presentation/providers/comparison_provider.dart';

class HomeSearchHeader extends ConsumerWidget {
  const HomeSearchHeader({
    super.key,
    required this.onTap,
    required this.topInset,
  });

  final VoidCallback onTap;
  final double topInset;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isCompareSelected = ref.watch(comparisonProvider).isNotEmpty;

    return SliverPersistentHeader(
      pinned: true,
      floating: true,
      delegate: _HomeSearchHeaderDelegate(
        onTap: onTap,
        topInset: topInset,
        isCompareSelected: isCompareSelected,
      ),
    );
  }
}

class _HomeSearchHeaderDelegate extends SliverPersistentHeaderDelegate {
  const _HomeSearchHeaderDelegate({
    required this.onTap,
    required this.topInset,
    required this.isCompareSelected,
  });

  final VoidCallback onTap;
  final double topInset;
  final bool isCompareSelected;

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

    final showCompare = shrinkOffset > 1;

    return ClipRect(
      child: Stack(
        children: [
          // Top fading edge using ShaderMask.
          Positioned.fill(
            child: ShaderMask(
              blendMode: BlendMode.dstIn,
              shaderCallback: (Rect bounds) {
                return const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.white, Colors.white, Colors.transparent],
                  stops: [0.0, 0.45, 1.0],
                ).createShader(bounds);
              },
              child: BackdropFilter(
                filter: ui.ImageFilter.blur(sigmaX: 1.5, sigmaY: 1.5),
                child: Container(
                  color: colorScheme.surface.withValues(alpha: 0.72),
                ),
              ),
            ),
          ),

          // TechShop branding row.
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
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'TechShop',
                        style: Theme.of(context).textTheme.titleLarge
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),

          // Pinned search bar and Compare icon.
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: searchAreaHeight,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Row(
                children: [
                  // Search field.
                  Expanded(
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

                  // Compare icon.
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    curve: Curves.easeInOut,
                    width: showCompare ? 44 : 0,
                    child: AnimatedOpacity(
                      duration: const Duration(milliseconds: 200),
                      opacity: showCompare ? 1 : 0,
                      child: showCompare
                          ? Padding(
                              padding: const EdgeInsets.only(left: 4),
                              child: Material(
                                color: isCompareSelected
                                    ? colorScheme.primary
                                    : Colors.transparent,
                                shape: const CircleBorder(),
                                child: InkWell(
                                  customBorder: const CircleBorder(),
                                  onTap: () {
                                    context.push('/compare');
                                  },
                                  child: SizedBox(
                                    width: 40,
                                    height: 40,
                                    child: Icon(
                                      Icons.compare_arrows_rounded,
                                      size: 25,
                                      weight: isCompareSelected ? 700 : 400,
                                      color: isCompareSelected
                                          ? colorScheme.onPrimary
                                          : colorScheme.onSurface,
                                    ),
                                  ),
                                ),
                              ),
                            )
                          : const SizedBox.shrink(),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  bool shouldRebuild(covariant _HomeSearchHeaderDelegate oldDelegate) {
    return oldDelegate.onTap != onTap ||
        oldDelegate.topInset != topInset ||
        oldDelegate.isCompareSelected != isCompareSelected;
  }
}
