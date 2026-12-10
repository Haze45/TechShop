import 'package:flutter/material.dart';

import '../../../../core/widgets/skeleton_box.dart';

class HomeLoadingState extends StatelessWidget {
  const HomeLoadingState({super.key});

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      physics: const NeverScrollableScrollPhysics(),
      slivers: [
        // Search header placeholder
        SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              16,
              MediaQuery.viewPaddingOf(context).top + 12,
              16,
              16,
            ),
            child: const SkeletonBox(
              height: 48,
              borderRadius: BorderRadius.all(Radius.circular(24)),
            ),
          ),
        ),

        // Promotional banner placeholder
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: SkeletonBox(
              height: 165,
              width: double.infinity,
              borderRadius: BorderRadius.circular(18),
            ),
          ),
        ),

        // Categories
        SliverToBoxAdapter(
          child: _SkeletonSection(
            titleWidth: 150,
            child: SizedBox(
              height: 112,
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                scrollDirection: Axis.horizontal,
                itemCount: 4,
                separatorBuilder: (_, _) => const SizedBox(width: 12),
                itemBuilder: (_, _) => const SkeletonBox(
                  width: 105,
                  height: 105,
                  borderRadius: BorderRadius.all(Radius.circular(16)),
                ),
              ),
            ),
          ),
        ),

        // Brand filters
        SliverToBoxAdapter(
          child: _SkeletonSection(
            titleWidth: 120,
            child: SizedBox(
              height: 38,
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                scrollDirection: Axis.horizontal,
                itemCount: 5,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (_, _) => const SkeletonBox(
                  width: 82,
                  height: 36,
                  borderRadius: BorderRadius.all(Radius.circular(20)),
                ),
              ),
            ),
          ),
        ),

        // Sort control
        SliverToBoxAdapter(
          child: Align(
            alignment: Alignment.centerRight,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 12),
              child: SkeletonBox(
                width: 145,
                height: 38,
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
        ),

        // Featured products
        const SliverToBoxAdapter(
          child: _SkeletonProductSection(titleWidth: 170),
        ),

        // Recently added
        const SliverToBoxAdapter(
          child: _SkeletonProductSection(titleWidth: 145),
        ),

        // All products heading
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 24, 16, 14),
            child: Row(
              children: [
                const SkeletonBox(width: 130, height: 22),
                const Spacer(),
                SkeletonBox(
                  width: 75,
                  height: 26,
                  borderRadius: BorderRadius.circular(20),
                ),
              ],
            ),
          ),
        ),

        // Product grid
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          sliver: SliverGrid(
            delegate: SliverChildBuilderDelegate(
              (_, _) => const _SkeletonProductCard(),
              childCount: 6,
            ),
            gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 240,
              mainAxisSpacing: 14,
              crossAxisSpacing: 12,
              childAspectRatio: 0.68,
            ),
          ),
        ),

        const SliverToBoxAdapter(child: SizedBox(height: 32)),
      ],
    );
  }
}

class _SkeletonSection extends StatelessWidget {
  final double titleWidth;
  final Widget child;

  const _SkeletonSection({required this.titleWidth, required this.child});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 22, 16, 12),
          child: SkeletonBox(width: titleWidth, height: 22),
        ),
        child,
      ],
    );
  }
}

class _SkeletonProductSection extends StatelessWidget {
  final double titleWidth;

  const _SkeletonProductSection({required this.titleWidth});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 22, 16, 12),
          child: SkeletonBox(width: titleWidth, height: 22),
        ),
        SizedBox(
          height: 260,
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            scrollDirection: Axis.horizontal,
            itemCount: 3,
            separatorBuilder: (_, _) => const SizedBox(width: 10),
            itemBuilder: (_, _) =>
                const SizedBox(width: 170, child: _SkeletonProductCard()),
          ),
        ),
      ],
    );
  }
}

class _SkeletonProductCard extends StatelessWidget {
  const _SkeletonProductCard();

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Expanded(
              child: SkeletonBox(
                width: double.infinity,
                borderRadius: BorderRadius.all(Radius.circular(10)),
              ),
            ),
            const SizedBox(height: 12),
            SkeletonBox(
              width: double.infinity,
              height: 14,
              borderRadius: BorderRadius.circular(6),
            ),
            const SizedBox(height: 7),
            SkeletonBox(
              width: 95,
              height: 14,
              borderRadius: BorderRadius.circular(6),
            ),
            const SizedBox(height: 10),
            SkeletonBox(
              width: 75,
              height: 18,
              borderRadius: BorderRadius.circular(6),
            ),
          ],
        ),
      ),
    );
  }
}
