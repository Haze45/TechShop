import 'package:flutter/material.dart';

import 'skeleton_box.dart';

class SkeletonDetail extends StatelessWidget {
  const SkeletonDetail({super.key});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SkeletonBox(
            width: double.infinity,
            height: 280,
            borderRadius: BorderRadius.circular(16),
          ),
          const SizedBox(height: 22),
          SkeletonBox(
            width: 220,
            height: 22,
            borderRadius: BorderRadius.circular(6),
          ),
          const SizedBox(height: 12),
          SkeletonBox(
            width: 120,
            height: 18,
            borderRadius: BorderRadius.circular(6),
          ),
          const SizedBox(height: 18),
          SkeletonBox(
            width: 100,
            height: 26,
            borderRadius: BorderRadius.circular(6),
          ),
          const SizedBox(height: 24),
          SkeletonBox(
            width: double.infinity,
            height: 14,
            borderRadius: BorderRadius.circular(6),
          ),
          const SizedBox(height: 10),
          SkeletonBox(
            width: double.infinity,
            height: 14,
            borderRadius: BorderRadius.circular(6),
          ),
          const SizedBox(height: 10),
          SkeletonBox(
            width: 230,
            height: 14,
            borderRadius: BorderRadius.circular(6),
          ),
          const SizedBox(height: 28),
          SkeletonBox(
            width: double.infinity,
            height: 52,
            borderRadius: BorderRadius.circular(14),
          ),
        ],
      ),
    );
  }
}
