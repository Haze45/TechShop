import 'package:flutter/material.dart';

class HomePagination extends StatelessWidget {
  final bool isLoadingMore;
  final VoidCallback onLoadMore;

  const HomePagination({
    super.key,
    required this.isLoadingMore,
    required this.onLoadMore,
  });

  @override
  Widget build(BuildContext context) {
    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Center(
          child: ElevatedButton(
            onPressed: isLoadingMore ? null : onLoadMore,
            child: isLoadingMore
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Load More'),
          ),
        ),
      ),
    );
  }
}
