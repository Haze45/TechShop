import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/ai_assistant_response_model.dart';

class AiAssistantRemoteDataSource {
  final SupabaseClient supabase;

  AiAssistantRemoteDataSource(this.supabase);

  Future<AiAssistantResponseModel> sendMessage({
    required String message,
    required List<Map<String, String>> conversation,
    required List<String> previouslyShownProductIds,
    required List<String> recommendationFeedback,
    Map<String, dynamic>? shoppingPreferences,
    Map<String, dynamic>? confirmedPreferenceChange,
    String? selectedProductId,
  }) async {
    final requestBody = <String, dynamic>{
      'message': message,
      'conversation': conversation,
      'selected_product_id': selectedProductId,
      'previously_shown_product_ids': previouslyShownProductIds,
      'recommendation_feedback': recommendationFeedback,
    };

    if (shoppingPreferences != null) {
      requestBody['shopping_preferences'] = shoppingPreferences;
    }

    if (confirmedPreferenceChange != null) {
      requestBody['confirmed_preference_change'] = confirmedPreferenceChange;
    }

    final response = await supabase.functions.invoke(
      'techshop-ai-agent',
      body: requestBody,
    );

    final data = response.data;

    if (data is! Map) {
      throw Exception('Invalid AI assistant response.');
    }

    final responseMap = Map<String, dynamic>.from(data);

    if (responseMap['success'] != true) {
      throw Exception(
        responseMap['error']?.toString() ?? 'Unable to get a response from AI.',
      );
    }

    return AiAssistantResponseModel.fromJson(responseMap);
  }
}
