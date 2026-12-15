import '../../../products/data/models/product_model.dart';
import '../../../products/domain/entities/product_entity.dart';

class AiNoMatchInfo {
  final String reason;
  final List<String> activeConstraints;
  final List<String> suggestedNextSteps;

  const AiNoMatchInfo({
    required this.reason,
    required this.activeConstraints,
    required this.suggestedNextSteps,
  });

  factory AiNoMatchInfo.fromJson(Map<String, dynamic> json) {
    return AiNoMatchInfo(
      reason: json['reason']?.toString() ?? '',
      activeConstraints: (json['active_constraints'] as List? ?? [])
          .map((item) => item.toString())
          .toList(),
      suggestedNextSteps: (json['suggested_next_steps'] as List? ?? [])
          .map((item) => item.toString())
          .toList(),
    );
  }
}

class AiPendingPreferenceChange {
  final String field;
  final num oldValue;
  final num newValue;
  final String label;
  final bool confirmationRequired;

  const AiPendingPreferenceChange({
    required this.field,
    required this.oldValue,
    required this.newValue,
    required this.label,
    required this.confirmationRequired,
  });

  factory AiPendingPreferenceChange.fromJson(Map<String, dynamic> json) {
    return AiPendingPreferenceChange(
      field: json['field']?.toString() ?? '',
      oldValue: (json['old_value'] as num?) ?? 0,
      newValue: (json['new_value'] as num?) ?? 0,
      label: json['label']?.toString() ?? 'Budget',
      confirmationRequired: json['confirmation_required'] == true,
    );
  }
}

class AiAssistantResponseModel {
  final String message;
  final List<ProductEntity> products;
  final List<Map<String, String>> conversation;
  final bool isComparison;
  final List<String> shownProductIds;
  final AiNoMatchInfo? noMatchInfo;
  final Map<String, dynamic>? shoppingPreferences;
  final String? searchQuery;
  final AiPendingPreferenceChange? pendingPreferenceChange;

  const AiAssistantResponseModel({
    required this.message,
    required this.products,
    required this.conversation,
    required this.isComparison,
    required this.shownProductIds,
    this.noMatchInfo,
    this.shoppingPreferences,
    this.searchQuery,
    this.pendingPreferenceChange,
  });

  factory AiAssistantResponseModel.fromJson(Map<String, dynamic> json) {
    final productsJson = json['products'] as List? ?? [];
    final conversationJson = json['conversation'] as List? ?? [];
    final shownIdsJson = json['shown_product_ids'] as List? ?? [];
    final noMatchJson = json['no_match'];
    final preferencesJson = json['shopping_preferences'];
    final searchJson = json['search'];
    final pendingJson = json['pending_preference_change'];

    return AiAssistantResponseModel(
      message: json['message']?.toString() ?? '',

      products: productsJson
          .map(
            (item) =>
                ProductModel.fromJson(Map<String, dynamic>.from(item as Map)),
          )
          .toList(),

      conversation: conversationJson.map((item) {
        final map = Map<String, dynamic>.from(item as Map);

        return {
          'role': map['role'].toString(),
          'content': map['content'].toString(),
        };
      }).toList(),

      isComparison: json['comparison'] is Map,

      shownProductIds: shownIdsJson.whereType<String>().toList(),

      noMatchInfo: noMatchJson is Map
          ? AiNoMatchInfo.fromJson(Map<String, dynamic>.from(noMatchJson))
          : null,

      shoppingPreferences: preferencesJson is Map
          ? Map<String, dynamic>.from(preferencesJson)
          : null,

      searchQuery: searchJson is Map ? searchJson['query']?.toString() : null,

      pendingPreferenceChange: pendingJson is Map
          ? AiPendingPreferenceChange.fromJson(
              Map<String, dynamic>.from(pendingJson),
            )
          : null,
    );
  }
}
