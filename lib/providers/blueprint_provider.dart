import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:collection/collection.dart';
import '../models/goal.dart';
import '../services/database_service.dart';
import '../utils/helpers.dart';
import 'service_providers.dart';

// Blueprint (Goals) provider
final blueprintProvider = StateNotifierProvider<BlueprintNotifier, AsyncValue<List<Goal>>>((ref) {
  final dbFuture = ref.watch(databaseProvider.future);
  return BlueprintNotifier(dbFuture);
});

class BlueprintNotifier extends StateNotifier<AsyncValue<List<Goal>>> {
  final Future<DatabaseService> dbFuture;

  BlueprintNotifier(this.dbFuture) : super(const AsyncValue.loading()) {
    _loadGoals();
  }

  Future<void> _loadGoals() async {
    try {
      final db = await dbFuture;
      final goals = await db.getGoals();
      state = AsyncValue.data(goals);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> addGoal(String name, String description) async {
    try {
      state = const AsyncValue.loading();
      final db = await dbFuture;
      final goal = Goal(
        id: generateId(),
        name: name,
        description: description,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
        active: true,
      );
      await db.saveGoal(goal);
      await _loadGoals();
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> updateGoal(Goal goal) async {
    try {
      final db = await dbFuture;
      await db.saveGoal(goal);
      await _loadGoals();
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> deleteGoal(String goalId) async {
    try {
      final goalsData = state.maybeWhen(
        data: (g) => g,
        orElse: () => <Goal>[],
      );
      final goalToDelete = goalsData.firstWhereOrNull((g) => g.id == goalId);
      if (goalToDelete != null) {
        await updateGoal(goalToDelete.copyWith(active: false));
      }
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<String> getBlueprintSummary() async {
    try {
      final goalsData = state.maybeWhen(
        data: (g) => g,
        orElse: () => <Goal>[],
      );
      if (goalsData.isEmpty) return '';
      return goalsData.map((g) => '${g.name}: ${g.description}').join('\n');
    } catch (_) {
      return '';
    }
  }
}
