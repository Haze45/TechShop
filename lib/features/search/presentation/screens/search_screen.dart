import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../products/presentation/providers/recent_search_provider.dart';

class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final TextEditingController _controller = TextEditingController();
  final FocusNode _focusNode = FocusNode();

  static const List<String> _popularSearches = [
    'iPhone',
    'Samsung Galaxy',
    'OnePlus',
    'Google Pixel',
    'Gaming Laptop',
    'MacBook',
    'Dell Laptop',
    'HP Laptop',
  ];

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _focusNode.requestFocus();
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _selectSuggestion(String query) {
    setState(() {
      _controller.text = query;
      _controller.selection = TextSelection.fromPosition(
        TextPosition(offset: query.length),
      );
    });

    _focusNode.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final recentSearches = ref.watch(recentSearchProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: TextField(
          controller: _controller,
          focusNode: _focusNode,
          autofocus: true,
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(
            hintText: 'Search smartphones and laptops',
            border: InputBorder.none,
            suffixIcon: _controller.text.isNotEmpty
                ? IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () {
                      setState(() => _controller.clear());
                      _focusNode.requestFocus();
                    },
                  )
                : null,
          ),
          onChanged: (_) => setState(() {}),
          onSubmitted: (query) {
            if (query.trim().isNotEmpty) {
              ref.read(recentSearchProvider.notifier).addSearch(query);
              FocusScope.of(context).unfocus();
            }
          },
        ),
        actions: [
          IconButton(
            tooltip: 'Search',
            icon: const Icon(Icons.search),
            onPressed: () {
              final query = _controller.text.trim();

              if (query.isNotEmpty) {
                ref.read(recentSearchProvider.notifier).addSearch(query);
                FocusScope.of(context).unfocus();
              }
            },
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (recentSearches.isNotEmpty) ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Recent Searches',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                TextButton(
                  onPressed: () {
                    ref.read(recentSearchProvider.notifier).clearSearches();
                  },
                  child: const Text('Clear all'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ...recentSearches.map(
              (query) => ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.history),
                title: Text(query),
                trailing: IconButton(
                  icon: const Icon(Icons.north_west, size: 18),
                  onPressed: () => _selectSuggestion(query),
                ),
                onTap: () => _selectSuggestion(query),
              ),
            ),
            const Divider(height: 28),
          ],
          Text(
            'Popular Searches',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          ..._popularSearches.map(
            (query) => ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.trending_up),
              title: Text(query),
              trailing: const Icon(Icons.north_west, size: 18),
              onTap: () => _selectSuggestion(query),
            ),
          ),
        ],
      ),
    );
  }
}
