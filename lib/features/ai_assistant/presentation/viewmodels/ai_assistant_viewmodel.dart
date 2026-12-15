import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../products/domain/entities/product_entity.dart';
import '../../data/datasources/ai_assistant_remote_datasource.dart';
import '../../data/models/ai_assistant_response_model.dart';

class AiChatMessage {
  final String role;
  final String content;
  final List<ProductEntity> products;
  final bool isComparison;
  final AiNoMatchInfo? noMatchInfo;

  const AiChatMessage({
    required this.role,
    required this.content,
    this.products = const [],
    this.isComparison = false,
    this.noMatchInfo,
  });

  bool get isUser => role == 'user';
}

class AiAssistantState {
  final List<AiChatMessage> messages;
  final List<Map<String, String>> conversation;
  final List<String> previouslyShownProductIds;
  final bool isLoading;
  final String? error;
  final ProductEntity? selectedProduct;
  final List<String> recommendationFeedback;
  final Map<String, dynamic>? shoppingPreferences;
  final String? lastSearchQuery;
  final AiPendingPreferenceChange? pendingPreferenceChange;

  const AiAssistantState({
    this.messages = const [],
    this.conversation = const [],
    this.previouslyShownProductIds = const [],
    this.isLoading = false,
    this.error,
    this.selectedProduct,
    this.recommendationFeedback = const [],
    this.shoppingPreferences,
    this.lastSearchQuery,
    this.pendingPreferenceChange,
  });

  AiAssistantState copyWith({
    List<AiChatMessage>? messages,
    List<Map<String, String>>? conversation,
    List<String>? previouslyShownProductIds,
    bool? isLoading,
    String? error,
    bool clearError = false,
    ProductEntity? selectedProduct,
    bool clearSelectedProduct = false,
    List<String>? recommendationFeedback,
    Map<String, dynamic>? shoppingPreferences,
    String? lastSearchQuery,
    AiPendingPreferenceChange? pendingPreferenceChange,
    bool clearPendingPreferenceChange = false,
  }) {
    return AiAssistantState(
      messages: messages ?? this.messages,
      conversation: conversation ?? this.conversation,
      previouslyShownProductIds:
          previouslyShownProductIds ?? this.previouslyShownProductIds,
      isLoading: isLoading ?? this.isLoading,
      error: clearError ? null : error ?? this.error,
      selectedProduct: clearSelectedProduct
          ? null
          : selectedProduct ?? this.selectedProduct,
      recommendationFeedback:
          recommendationFeedback ?? this.recommendationFeedback,
      shoppingPreferences: shoppingPreferences ?? this.shoppingPreferences,
      lastSearchQuery: lastSearchQuery ?? this.lastSearchQuery,
      pendingPreferenceChange: clearPendingPreferenceChange
          ? null
          : pendingPreferenceChange ?? this.pendingPreferenceChange,
    );
  }
}

class AiAssistantViewModel extends Notifier<AiAssistantState> {
  final AiAssistantRemoteDataSource dataSource;

  AiAssistantViewModel(this.dataSource);

  @override
  AiAssistantState build() {
    return const AiAssistantState();
  }

  Future<void> sendMessage(
    String message, {
    Map<String, dynamic>? confirmedPreferenceChange,
  }) async {
    final text = message.trim();

    if (text.isEmpty || state.isLoading) return;

    final updatedMessages = [
      ...state.messages,
      AiChatMessage(role: 'user', content: text),
    ];

    state = state.copyWith(
      messages: updatedMessages,
      isLoading: true,
      clearError: true,
    );

    try {
      final response = await dataSource.sendMessage(
        message: text,
        conversation: state.conversation,
        previouslyShownProductIds: state.previouslyShownProductIds,
        recommendationFeedback: state.recommendationFeedback,
        selectedProductId: state.selectedProduct?.id,
        shoppingPreferences: state.shoppingPreferences,
        confirmedPreferenceChange: confirmedPreferenceChange,
      );

      final newProductIds = <String>{
        ...state.previouslyShownProductIds,
        ...response.shownProductIds,
        ...response.products.map((product) => product.id),
      }.toList();

      state = state.copyWith(
        messages: [
          ...updatedMessages,
          AiChatMessage(
            role: 'assistant',
            content: response.message,
            products: response.products,
            isComparison: response.isComparison,
            noMatchInfo: response.noMatchInfo,
          ),
        ],
        conversation: response.conversation,
        previouslyShownProductIds: newProductIds,
        shoppingPreferences:
            response.shoppingPreferences ?? state.shoppingPreferences,
        lastSearchQuery: response.searchQuery ?? state.lastSearchQuery,
        pendingPreferenceChange: response.pendingPreferenceChange,
        clearPendingPreferenceChange: response.pendingPreferenceChange == null,
        isLoading: false,
      );
    } catch (error) {
      state = state.copyWith(isLoading: false, error: error.toString());
    }
  }

  Future<void> confirmPreferenceChange() async {
    final pending = state.pendingPreferenceChange;
    final searchQuery = state.lastSearchQuery;

    if (pending == null || searchQuery == null || searchQuery.trim().isEmpty) {
      state = state.copyWith(
        error: 'Unable to confirm this change because the previous search context is missing.',
      );
      return;
    }

    await sendMessage(
      'Yes, confirm the proposed ${pending.label.toLowerCase()} change.',
      confirmedPreferenceChange: {
        'confirmed': true,
        'field': pending.field,
        'old_value': pending.oldValue,
        'value': pending.newValue,
        'search_query': searchQuery,
      },
    );
  }

  void cancelPreferenceChange() {
    final pending = state.pendingPreferenceChange;

    if (pending == null) return;

    const userMessage = 'No, keep my current budget.';

    const assistantMessage =
        "No problem! I'll keep your existing budget and continue "
        "using your previously accepted preferences.";

    // Update the visible chat.
    final updatedMessages = [
      ...state.messages,
      const AiChatMessage(role: 'user', content: userMessage),
      const AiChatMessage(role: 'assistant', content: assistantMessage),
    ];

    // Update the conversation history sent to the backend.
    // The backend expects "user" and "model" roles.
    final updatedConversation = [
      ...state.conversation,
      {'role': 'user', 'content': userMessage},
      {'role': 'model', 'content': assistantMessage},
    ];

    state = state.copyWith(
      messages: updatedMessages,
      conversation: updatedConversation,
      clearPendingPreferenceChange: true,
      clearError: true,
    );
  }

  void startNewConversation() {
    final selectedProduct = state.selectedProduct;

    state = AiAssistantState(selectedProduct: selectedProduct);
  }

  void selectProduct(ProductEntity product) {
    state = AiAssistantState(selectedProduct: product);
  }

  void removeSelectedProduct() {
    state = state.copyWith(clearSelectedProduct: true);
  }

  void addRecommendationFeedback(String feedback) {
    final normalizedFeedback = feedback.trim();

    if (normalizedFeedback.isEmpty) return;

    final updatedFeedback = [
      ...state.recommendationFeedback,
      normalizedFeedback,
    ];

    state = state.copyWith(recommendationFeedback: updatedFeedback);
  }
}
