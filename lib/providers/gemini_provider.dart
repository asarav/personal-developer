import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'dart:developer' as developer;
import '../models/daily_task.dart';
import '../models/neural_node.dart';
import '../models/sync_session.dart';
import 'service_providers.dart';

// Use case: Generate daily operations from blueprint
final generateDailyOpsUseCaseProvider = FutureProvider.family<
    List<DailyTask>,
    ({String blueprint, List<DailyTask>? previous, List<NeuralNode>? nodes})>((ref, params) async {
  final gemini = await ref.watch(geminiServiceProvider.future);

  return gemini.generateDailyOperations(
    params.blueprint,
    params.previous,
    params.nodes,
  );
});

// Use case: Process sync message and extract node updates
final processSyncMessageUseCaseProvider = FutureProvider.family<
    ({String response, List<NodeUpdate> nodeUpdates}),
    ({String userMessage, String blueprint, List<NeuralNode> nodes, List<SyncMessage> history})>((ref, params) async {
  final gemini = await ref.watch(geminiServiceProvider.future);

  return gemini.processSyncMessage(
    params.userMessage,
    params.blueprint,
    params.nodes,
    params.history,
  );
});

// Use case: Generate capability summary with retry logic
final generateCapabilitySummaryUseCaseProvider = FutureProvider.family<
    String,
    ({List<NeuralNode> nodes, String blueprint})>((ref, params) async {
  final gemini = await ref.watch(geminiServiceProvider.future);

  // Retry logic for transient failures
  int retries = 0;
  const maxRetries = 2;
  const initialDelay = Duration(milliseconds: 500);
  
  while (retries < maxRetries) {
    try {
      final result = await gemini.generateCapabilitySummary(params.nodes, params.blueprint);
      return result;
    } catch (e) {
      final errMsg = e.toString();
      final isTransient = errMsg.contains('503') || errMsg.contains('overloaded') || errMsg.contains('high demand');
      
      if (!isTransient || retries >= maxRetries - 1) {
        // Non-transient error or max retries reached
        rethrow;
      }
      
      retries++;
      // Exponential backoff: 500ms, then 1s
      final delayMs = initialDelay.inMilliseconds * (retries * retries);
      developer.log('Capability analysis failed ($errMsg), retrying in ${delayMs}ms...', name: 'GeminiProvider');
      await Future.delayed(Duration(milliseconds: delayMs));
    }
  }
  
  throw Exception('Capability analysis failed after retries');
});
