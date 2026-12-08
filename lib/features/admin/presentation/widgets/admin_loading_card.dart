import 'package:flutter/material.dart';

import '../../../../core/widgets/skeleton_box.dart';

class AdminLoadingCard extends StatelessWidget {
  final double height;

  const AdminLoadingCard({super.key, this.height = 200});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: SizedBox(
        height: height,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SkeletonBox(width: 140, height: 18),
              const SizedBox(height: 16),
              const SkeletonBox(width: double.infinity, height: 12),
              const SizedBox(height: 10),
              const SkeletonBox(width: double.infinity, height: 12),
              const SizedBox(height: 10),
              SkeletonBox(width: height * 0.55, height: 12),
              const Spacer(),
              const SkeletonBox(width: double.infinity, height: 35),
            ],
          ),
        ),
      ),
    );
  }
}
