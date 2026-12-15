import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../data/datasources/ai_assistant_remote_datasource.dart';
import '../viewmodels/ai_assistant_viewmodel.dart';

final aiAssistantRemoteDataSourceProvider =
    Provider<AiAssistantRemoteDataSource>((ref) {
      return AiAssistantRemoteDataSource(Supabase.instance.client);
    });

final aiAssistantViewModelProvider =
    NotifierProvider<AiAssistantViewModel, AiAssistantState>(
      () => AiAssistantViewModel(
        AiAssistantRemoteDataSource(Supabase.instance.client),
      ),
    );
