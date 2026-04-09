import 'package:flutter_riverpod/flutter_riverpod.dart';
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

// Use case: Generate capability summary
final generateCapabilitySummaryUseCaseProvider = FutureProvider.family<
    String,
    ({List<NeuralNode> nodes, String blueprint})>((ref, params) async {
  final gemini = await ref.watch(geminiServiceProvider.future);

  return gemini.generateCapabilitySummary(params.nodes, params.blueprint);
});
