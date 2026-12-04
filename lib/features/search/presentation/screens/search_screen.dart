import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../products/presentation/providers/product_providers.dart';
import '../../../products/presentation/providers/recent_search_provider.dart';

class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final TextEditingController _controller = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  Timer? _debounce;
  String _debouncedQuery = '';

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
    _debounce?.cancel();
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

  void _openResults(String value) {
    final query = value.trim();

    if (query.isEmpty) return;

    ref.read(recentSearchProvider.notifier).addSearch(query);
    FocusScope.of(context).unfocus();

    context.push('/search/results?q=${Uri.encodeQueryComponent(query)}');
  }

  void _onSearchChanged(String value) {
    _debounce?.cancel();

    final query = value.trim();

    if (query.isEmpty) {
      setState(() => _debouncedQuery = '');
      return;
    }

    _debounce = Timer(const Duration(milliseconds: 350), () {
      if (!mounted) return;

      setState(() {
        _debouncedQuery = query;
      });
    });
  }

  Widget _buildSearchSuggestions() {
    if (_debouncedQuery.isEmpty) {
      return const Center(child: Text('Keep typing to search products'));
    }

    final suggestions = ref.watch(searchSuggestionsProvider(_debouncedQuery));

    return suggestions.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, stackTrace) =>
          Center(child: Text('Unable to load suggestions: $error')),
      data: (products) {
        if (products.isEmpty) {
          return const Center(child: Text('No matching products found'));
        }

        return ListView.separated(
          itemCount: products.length,
          separatorBuilder: (_, _) => const Divider(height: 1),
          itemBuilder: (context, index) {
            final product = products[index];

            return ListTile(
              leading: const Icon(Icons.search),
              title: Text(
                product.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              subtitle: Text('₹${product.price.toStringAsFixed(0)}'),
              trailing: const Icon(Icons.north_west, size: 18),
              onTap: () => _openResults(product.name),
            );
          },
        );
      },
    );
  }

  Widget _buildSearchHistory(List<String> recentSearches, ThemeData theme) {
    return ListView(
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
              onTap: () => _openResults(query),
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
            onTap: () => _openResults(query),
          ),
        ),
      ],
    );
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
          onChanged: (value) {
            setState(() {});
            _onSearchChanged(value);
          },
          onSubmitted: _openResults,
        ),
        actions: [
          IconButton(
            tooltip: 'Search',
            icon: const Icon(Icons.search),
            onPressed: () => _openResults(_controller.text),
          ),
        ],
      ),
      body: _controller.text.trim().isNotEmpty
          ? _buildSearchSuggestions()
          : _buildSearchHistory(recentSearches, theme),
    );
  }
}
