import 'package:flutter/material.dart';

import 'skeleton_box.dart';

class SkeletonHorizontalProducts extends StatelessWidget {
  final String title;
  final String? subtitle;
  final int itemCount;
  final double height;
  final double itemWidth;

  const SkeletonHorizontalProducts({
    super.key,
    required this.title,
    this.subtitle,
    this.itemCount = 3,
    this.height = 225,
    this.itemWidth = 155,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SkeletonBox(width: 170, height: 20),
              if (subtitle != null) ...[
                const SizedBox(height: 7),
                SkeletonBox(width: 210, height: 12),
              ],
            ],
          ),
        ),
        SizedBox(
          height: height,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: itemCount,
            separatorBuilder: (_, _) => const SizedBox(width: 12),
            itemBuilder: (_, _) =>
                SizedBox(
                  width: itemWidth,
                  child: Card(
                    clipBehavior: Clip.antiAlias,
                    child: Padding(
                      padding: const EdgeInsets.all(10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Expanded(
                            child: SkeletonBox(
                              width: double.infinity,
                              borderRadius: BorderRadius.all(
                                Radius.circular(8),
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          const SkeletonBox(width: 120, height: 13),
                          const SizedBox(height: 8),
                          const SkeletonBox(width: 80, height: 13),
                          const SizedBox(height: 8),
                          const SkeletonBox(width: 65, height: 16),
                        ],
                      ),
                    ),
                  ),
                ),
          ),
        ),
      ],
    );
  }
}
