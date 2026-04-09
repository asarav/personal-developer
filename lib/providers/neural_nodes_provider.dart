import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:collection/collection.dart';
import '../models/neural_node.dart';
import '../services/database_service.dart';
import '../utils/constants.dart';
import '../utils/helpers.dart';
import 'service_providers.dart';

// Neural Nodes provider
final neuralNodesProvider =
    StateNotifierProvider<NeuralNodesNotifier, AsyncValue<List<NeuralNode>>>((ref) {
  final dbFuture = ref.watch(databaseProvider.future);
  return NeuralNodesNotifier(dbFuture);
});

class NeuralNodesNotifier extends StateNotifier<AsyncValue<List<NeuralNode>>> {
  final Future<DatabaseService> dbFuture;

  NeuralNodesNotifier(this.dbFuture) : super(const AsyncValue.loading()) {
    _loadNodes();
  }

  Future<void> _loadNodes() async {
    try {
      final db = await dbFuture;
      var nodes = await db.getNeuralNodes();

      // Initialize default nodes if empty
      if (nodes.isEmpty) {
        nodes = defaultNeuralNodes
            .map((name) => NeuralNode(
                  id: generateId(),
                  name: name,
                  lastUpdate: DateTime.now(),
                ))
            .toList();
        for (final node in nodes) {
          await db.saveNeuralNode(node);
        }
      }

      state = AsyncValue.data(nodes);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> addXpToNode(String nodeName, int xp) async {
    try {
      final nodesData = state.maybeWhen(
        data: (n) => n,
        orElse: () => <NeuralNode>[],
      );
      final node = nodesData.firstWhereOrNull((n) => n.name == nodeName);
      if (node != null) {
        final updated = node.gainXp(xp);
        final db = await dbFuture;
        await db.saveNeuralNode(updated);
        await _loadNodes();
      }
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> updateNodeNarrative(String nodeName, String narrative) async {
    try {
      final nodesData = state.maybeWhen(
        data: (n) => n,
        orElse: () => <NeuralNode>[],
      );
      final node = nodesData.firstWhereOrNull((n) => n.name == nodeName);
      if (node != null) {
        final history = [...node.narrativeHistory];
        if (node.lastNarrativeFragment != null) {
          history.add(node.lastNarrativeFragment!);
        }

        final updated = node.copyWith(
          lastNarrativeFragment: narrative,
          narrativeHistory: history,
        );

        final db = await dbFuture;
        await db.saveNeuralNode(updated);
        await _loadNodes();
      }
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  NeuralNode? getNodeByName(String name) {
    final nodesData = state.maybeWhen(
      data: (n) => n,
      orElse: () => <NeuralNode>[],
    );
    return nodesData.firstWhereOrNull((n) => n.name == name);
  }
}
