import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../products/domain/entities/product_entity.dart';
import '../../../products/presentation/widgets/product_card.dart';
import '../../data/models/ai_assistant_response_model.dart';
import '../providers/ai_assistant_providers.dart';
import '../widgets/assistant_comparison_table.dart';

class AiAssistantScreen extends ConsumerStatefulWidget {
  final ProductEntity? initialProduct;

  const AiAssistantScreen({super.key, this.initialProduct});

  @override
  ConsumerState<AiAssistantScreen> createState() => _AiAssistantScreenState();
}

class _AiAssistantScreenState extends ConsumerState<AiAssistantScreen> {
  final TextEditingController _messageController = TextEditingController();

  final ScrollController _scrollController = ScrollController();
  bool _isInitializing = true;

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      ref
          .read(aiAssistantViewModelProvider.notifier)
          .startNewConversation(selectedProduct: widget.initialProduct);

      if (mounted) {
        setState(() {
          _isInitializing = false;
        });
      }
    });
  }

  Future<void> _sendMessage() async {
    final message = _messageController.text.trim();

    if (message.isEmpty) return;

    _messageController.clear();

    await ref.read(aiAssistantViewModelProvider.notifier).sendMessage(message);

    if (!mounted) return;

    _scrollToBottom();
  }

  Future<void> _sendRecommendationFeedback({
    required String feedback,
    required String feedbackType,
  }) async {
    final viewModel = ref.read(aiAssistantViewModelProvider.notifier);

    viewModel.addRecommendationFeedback(feedbackType);

    await viewModel.sendMessage(feedback);

    if (!mounted) return;

    _scrollToBottom();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(aiAssistantViewModelProvider);
    final colorScheme = Theme.of(context).colorScheme;

    if (_isInitializing) {
      return Scaffold(
        appBar: AppBar(
          title: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('TechShop AI'),
              Text(
                'Your personal shopping assistant',
                style: TextStyle(fontSize: 11),
              ),
            ],
          ),
        ),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('TechShop AI'),
            Text(
              'Your personal shopping assistant',
              style: TextStyle(fontSize: 11),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'New conversation',
            icon: const Icon(Icons.add_comment_outlined),
            onPressed: state.isLoading
                ? null
                : () {
                    final selectedProduct = state.selectedProduct;

                    ref
                        .read(aiAssistantViewModelProvider.notifier)
                        .startNewConversation();

                    if (selectedProduct != null) {
                      ref
                          .read(aiAssistantViewModelProvider.notifier)
                          .selectProduct(selectedProduct);
                    }
                  },
          ),
        ],
      ),
      body: Column(
        children: [
          if (state.selectedProduct != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.inventory_2_outlined,
                      color: colorScheme.onPrimaryContainer,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Asking about',
                            style: TextStyle(
                              fontSize: 11,
                              color: colorScheme.onPrimaryContainer,
                            ),
                          ),
                          Text(
                            state.selectedProduct!.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: colorScheme.onPrimaryContainer,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Remove selected product',
                      visualDensity: VisualDensity.compact,
                      onPressed: () {
                        ref
                            .read(aiAssistantViewModelProvider.notifier)
                            .removeSelectedProduct();
                      },
                      icon: Icon(
                        Icons.close,
                        color: colorScheme.onPrimaryContainer,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          Expanded(
            child: state.messages.isEmpty
                ? _buildWelcome(colorScheme)
                : ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.all(16),
                    itemCount:
                        state.messages.length + (state.isLoading ? 1 : 0),
                    itemBuilder: (context, index) {
                      if (index == state.messages.length) {
                        return const Padding(
                          padding: EdgeInsets.all(12),
                          child: Row(
                            children: [
                              SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              ),
                              SizedBox(width: 12),
                              Text('TechShop AI is thinking...'),
                            ],
                          ),
                        );
                      }

                      final message = state.messages[index];

                      return Column(
                        crossAxisAlignment: message.isUser
                            ? CrossAxisAlignment.end
                            : CrossAxisAlignment.start,
                        children: [
                          Align(
                            alignment: message.isUser
                                ? Alignment.centerRight
                                : Alignment.centerLeft,
                            child: Container(
                              constraints: BoxConstraints(
                                maxWidth:
                                    MediaQuery.sizeOf(context).width * 0.82,
                              ),
                              margin: const EdgeInsets.only(bottom: 8),
                              padding: const EdgeInsets.all(13),
                              decoration: BoxDecoration(
                                color: message.isUser
                                    ? colorScheme.primary
                                    : colorScheme.surfaceContainerHighest,
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: Text(
                                message.content,
                                style: TextStyle(
                                  color: message.isUser
                                      ? colorScheme.onPrimary
                                      : colorScheme.onSurface,
                                ),
                              ),
                            ),
                          ),

                          // Step 6.12: Budget change confirmation.
                          if (!message.isUser &&
                              index == state.messages.length - 1 &&
                              state.pendingPreferenceChange != null)
                            _buildPendingPreferenceChangeCard(
                              state.pendingPreferenceChange!,
                              state.isLoading,
                            ),

                          // Step 6.11: Display structured no-match details.
                          if (!message.isUser && message.noMatchInfo != null)
                            _buildNoMatchPanel(
                              message.noMatchInfo!,
                              state.isLoading,
                            ),

                          if (!message.isUser &&
                              message.isComparison &&
                              message.products.length >= 2)
                            AssistantComparisonTable(
                              firstProduct: message.products[0],
                              secondProduct: message.products[1],
                            )
                          else if (!message.isUser &&
                              message.products.isNotEmpty)
                            SizedBox(
                              height: 260,
                              child: ListView.separated(
                                padding: const EdgeInsets.only(bottom: 12),
                                scrollDirection: Axis.horizontal,
                                itemCount: message.products.length,
                                separatorBuilder: (_, _) =>
                                    const SizedBox(width: 10),
                                itemBuilder: (context, productIndex) {
                                  final product =
                                      message.products[productIndex];

                                  return SizedBox(
                                    width: 175,
                                    child: ProductCard(
                                      product: product,
                                      onTap: () {
                                        context.push('/product/${product.id}');
                                      },
                                    ),
                                  );
                                },
                              ),
                            ),

                          if (!message.isUser &&
                              !message.isComparison &&
                              message.products.isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(
                                left: 4,
                                bottom: 16,
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Are these recommendations suitable?',
                                    style: Theme.of(context)
                                        .textTheme
                                        .labelMedium,
                                  ),
                                  const SizedBox(height: 8),
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 8,
                                    children: [
                                      ActionChip(
                                        avatar: const Icon(
                                          Icons.currency_rupee,
                                          size: 16,
                                        ),
                                        label: const Text('Too expensive'),
                                        onPressed: state.isLoading
                                            ? null
                                            : () => _sendRecommendationFeedback(
                                                feedbackType: 'price_too_high',
                                                feedback: 'These products are too expensive. Show me cheaper alternatives while keeping my other requirements.',
                                              ),
                                      ),
                                      ActionChip(
                                        avatar: const Icon(
                                          Icons.tune,
                                          size: 16,
                                        ),
                                        label: const Text(
                                          'Specifications not suitable',
                                        ),
                                        onPressed: state.isLoading
                                            ? null
                                            : () => _sendRecommendationFeedback(
                                                feedbackType:
                                                    'specifications_unsuitable',
                                                feedback: 'The specifications are not suitable. Ask me which specifications I want to improve before searching again.',
                                              ),
                                      ),
                                      ActionChip(
                                        avatar: const Icon(
                                          Icons.category_outlined,
                                          size: 16,
                                        ),
                                        label: const Text('Wrong category'),
                                        onPressed: state.isLoading
                                            ? null
                                            : () => _sendRecommendationFeedback(
                                                feedbackType: 'wrong_category',
                                                feedback: 'These products are from the wrong category. Ask me which category I intended.',
                                              ),
                                      ),
                                      ActionChip(
                                        avatar: const Icon(
                                          Icons.refresh,
                                          size: 16,
                                        ),
                                        label: const Text(
                                          'Show different products',
                                        ),
                                        onPressed: state.isLoading
                                            ? null
                                            : () => _sendRecommendationFeedback(
                                                feedbackType:
                                                    'show_different_products',
                                                feedback: 'Show different products and avoid previously recommended products. Keep my other requirements.',
                                              ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                        ],
                      );
                    },
                  ),
          ),

          if (state.error != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                state.error!,
                style: TextStyle(color: colorScheme.error),
              ),
            ),

          _buildInput(colorScheme, state.isLoading),
        ],
      ),
    );
  }

  Widget _buildNoMatchPanel(AiNoMatchInfo info, bool isLoading) {
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 16, top: 4),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colorScheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.info_outline, color: colorScheme.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Why no products were found',
                  style: Theme.of(context).textTheme.titleSmall
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),

          if (info.reason.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(info.reason),
          ],

          if (info.activeConstraints.isNotEmpty) ...[
            const SizedBox(height: 14),
            Text(
              'Your active requirements',
              style: Theme.of(context).textTheme.labelLarge,
            ),
            const SizedBox(height: 8),
            ...info.activeConstraints.map(
              (constraint) => Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.check_circle_outline, size: 17),
                    const SizedBox(width: 8),
                    Expanded(child: Text(constraint)),
                  ],
                ),
              ),
            ),
          ],

          if (info.suggestedNextSteps.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              'Possible changes',
              style: Theme.of(context).textTheme.labelLarge,
            ),
            const SizedBox(height: 8),
            ...info.suggestedNextSteps.map(
              (suggestion) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: isLoading
                        ? null
                        : () {
                            _messageController.text =
                                'I want to consider this suggestion: '
                                '$suggestion '
                                'Please ask me to confirm the exact change '
                                'before modifying my requirements. Keep all '
                                'other requirements unchanged.';

                            _sendMessage();
                          },
                    style: OutlinedButton.styleFrom(
                      alignment: Alignment.centerLeft,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 12,
                      ),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.tune, size: 18),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(suggestion, textAlign: TextAlign.left),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],

          const SizedBox(height: 8),
          Text(
            'Your requirements will not be changed unless you confirm them.',
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: colorScheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }

  Widget _buildWelcome(ColorScheme colorScheme) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.smart_toy_outlined,
              size: 64,
              color: colorScheme.primary,
            ),
            const SizedBox(height: 18),
            Text(
              'Welcome to TechShop AI',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 8),
            const Text(
              'Tell me what you are looking for. '
              'I will help you find the right product.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children:
                  [
                    'Smartphone under ₹25,000',
                    'Laptop for programming',
                    'Wireless headphones',
                  ].map((suggestion) {
                    return ActionChip(
                      label: Text(suggestion),
                      onPressed: () {
                        _messageController.text = suggestion;
                        _sendMessage();
                      },
                    );
                  }).toList(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInput(ColorScheme colorScheme, bool isLoading) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
        child: Row(
          children: [
            Expanded(
              child: TextField(
                controller: _messageController,
                textCapitalization: TextCapitalization.sentences,
                minLines: 1,
                maxLines: 4,
                onSubmitted: (_) => _sendMessage(),
                decoration: InputDecoration(
                  hintText: 'Ask me about a product...',
                  filled: true,
                  fillColor: colorScheme.surfaceContainerHighest,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(28),
                    borderSide: BorderSide.none,
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 12,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            IconButton.filled(
              onPressed: isLoading ? null : _sendMessage,
              icon: const Icon(Icons.send_rounded),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPendingPreferenceChangeCard(
    AiPendingPreferenceChange pending,
    bool isLoading,
  ) {
    final colorScheme = Theme.of(context).colorScheme;

    String currency(num value) =>
        '₹${value.toStringAsFixed(0).replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (match) => ',')}';

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(left: 4, right: 4, bottom: 16),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colorScheme.secondaryContainer,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colorScheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.edit_note, color: colorScheme.onSecondaryContainer),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Confirm budget change',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: colorScheme.onSecondaryContainer,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 10),

          Text(
            '${pending.label}: '
            '${currency(pending.oldValue)} → '
            '${currency(pending.newValue)}',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: colorScheme.onSecondaryContainer,
              fontWeight: FontWeight.w600,
            ),
          ),

          const SizedBox(height: 6),

          Text(
            'Your other shopping requirements will remain unchanged.',
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: colorScheme.onSecondaryContainer),
          ),

          const SizedBox(height: 12),

          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton.icon(
                onPressed: isLoading
                    ? null
                    : () async {
                        await ref
                            .read(aiAssistantViewModelProvider.notifier)
                            .confirmPreferenceChange();

                        if (mounted) {
                          _scrollToBottom();
                        }
                      },
                icon: const Icon(Icons.check, size: 18),
                label: const Text('Confirm and search'),
              ),

              OutlinedButton(
                onPressed: isLoading
                    ? null
                    : () {
                        ref
                            .read(aiAssistantViewModelProvider.notifier)
                            .cancelPreferenceChange();
                      },
                child: const Text('Cancel'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
