import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:collection/collection.dart';
import '../models/daily_task.dart';
import '../models/goal.dart';
import '../services/database_service.dart';
import '../utils/helpers.dart';
import 'service_providers.dart';
import 'blueprint_provider.dart';
import 'neural_nodes_provider.dart';

// Today's tasks provider
final todayTasksProvider = StateNotifierProvider<TodayTasksNotifier, AsyncValue<List<DailyTask>>>((ref) {
  final dbFuture = ref.watch(databaseProvider.future);
  // Rebuild when blueprint changes (ensures new daily ops are loaded)
  ref.watch(blueprintProvider);
  return TodayTasksNotifier(dbFuture, ref);
});

// Selected date for task browsing
final selectedTaskDateProvider = StateProvider<DateTime>((ref) {
  final now = DateTime.now();
  return DateTime(now.year, now.month, now.day);
});

// Daily tasks provider for a specific date
final dailyTasksByDateProvider = StateNotifierProvider.family<DailyTasksNotifier, AsyncValue<List<DailyTask>>, DateTime>(
  (ref, date) {
    final dbFuture = ref.watch(databaseProvider.future);
    return DailyTasksNotifier(dbFuture, date, ref);
  },
);

// Tasks by goal provider
final tasksByGoalProvider =
    StateNotifierProvider.family<TasksByGoalNotifier, AsyncValue<List<DailyTask>>, String>(
  (ref, goalId) {
    final dbFuture = ref.watch(databaseProvider.future);
    return TasksByGoalNotifier(dbFuture, goalId);
  },
);

class TodayTasksNotifier extends StateNotifier<AsyncValue<List<DailyTask>>> {
  final Future<DatabaseService> dbFuture;
  final Ref ref;

  TodayTasksNotifier(this.dbFuture, this.ref) : super(const AsyncValue.loading()) {
    _loadTodaysTasks();
  }

  Future<void> _loadTodaysTasks() async {
    try {
      final db = await dbFuture;
      final tasks = await db.getTodaysTasks();
      state = AsyncValue.data(tasks);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> addTask(String goalId, String taskText,
      {int priority = 3, String? linkedNodeName, DateTime? targetDate}) async {
    try {
      final db = await dbFuture;
      final task = DailyTask(
        id: generateId(),
        goalId: goalId,
        taskText: taskText,
        priority: priority,
        linkedNodeName: linkedNodeName,
        createdAt: DateTime.now(),
        aiGenerated: false,
        targetDate: targetDate,
      );
      await db.saveTask(task);
      await _loadTodaysTasks();
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> completeTask(String taskId) async {
    try {
      final tasksData = state.maybeWhen(
        data: (t) => t,
        orElse: () => <DailyTask>[],
      );
      final task = tasksData.firstWhereOrNull((t) => t.id == taskId);
      if (task != null) {
        final xpGain = _calculateXpForTask(task);
        if (task.linkedNodeName != null && task.linkedNodeName!.isNotEmpty) {
          await ref.read(neuralNodesProvider.notifier).addXpToNode(task.linkedNodeName!, xpGain);
        }

        final updated = task.copyWith(
          status: TaskStatus.completed,
          completedAt: DateTime.now(),
        );
        final db = await dbFuture;
        await db.saveTask(updated);
        await _loadTodaysTasks();
      }
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> skipTask(String taskId) async {
    try {
      final tasksData = state.maybeWhen(
        data: (t) => t,
        orElse: () => <DailyTask>[],
      );
      final task = tasksData.firstWhereOrNull((t) => t.id == taskId);
      if (task != null) {
        final updated = task.copyWith(status: TaskStatus.skipped);
        final db = await dbFuture;
        await db.saveTask(updated);
        await _loadTodaysTasks();
      }
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> updateTask(DailyTask task) async {
    try {
      final db = await dbFuture;
      await db.saveTask(task);
      await _loadTodaysTasks();
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  int get completedCount {
    final tasksData = state.maybeWhen(
      data: (t) => t,
      orElse: () => <DailyTask>[],
    );
    return tasksData.where((t) => t.status == TaskStatus.completed).length;
  }

  int _calculateXpForTask(DailyTask task) {
    final baseXp = 12 + (task.priority * 4);
    final node = ref.read(neuralNodesProvider).maybeWhen(
      data: (nodes) => nodes.firstWhereOrNull((n) => n.name == task.linkedNodeName),
      orElse: () => null,
    );

    if (node == null) {
      return baseXp.clamp(8, 60);
    }

    final progress = (node.progressPercent / 100).clamp(0.0, 1.0);
    final levelFactor = (20.0 / (node.level + 10)).clamp(0.7, 1.2);
    final progressFactor = (1.1 - progress).clamp(0.5, 1.2);
    final difficultyFactor = (1.0 + (task.priority - 3) * 0.12).clamp(0.8, 1.4);
    final xp = (baseXp * levelFactor * progressFactor * difficultyFactor).round();
    return xp.clamp(8, 65);
  }

  Future<void> regenerateTodaysTasks(WidgetRef ref) async {
    try {
      // Check if AI-generated tasks already exist for today
      final db = await dbFuture;
      final hasExistingAiTasks = await db.hasAiGeneratedTasksForToday();
      
      if (hasExistingAiTasks) {
        // Tasks already generated for today, don't regenerate
        await _loadTodaysTasks();
        return;
      }

      // Get current tasks
      final tasksData = state.maybeWhen(
        data: (t) => t,
        orElse: () => <DailyTask>[],
      );

      // Mark all pending tasks as skipped
      for (final task in tasksData) {
        if (task.status == TaskStatus.pending) {
          final updated = task.copyWith(status: TaskStatus.skipped);
          await db.saveTask(updated);
        }
      }

      // Get blueprint and generate new tasks
      final blueprintNotifier = ref.read(blueprintProvider.notifier);
      final blueprintSummary = await blueprintNotifier.getBlueprintSummary();

      if (blueprintSummary.isEmpty) {
        await _loadTodaysTasks();
        return;
      }

      final goalsAsync = ref.read(blueprintProvider);
      final goals = goalsAsync.maybeWhen(
        data: (g) => g.where((goal) => goal.active).toList(),
        orElse: () => <Goal>[],
      );

      if (goals.isEmpty) {
        await _loadTodaysTasks();
        return;
      }

      // Determine target date based on time of day
      final now = DateTime.now();
      final isLateInDay = now.hour >= 18;
      final targetDate = isLateInDay ? now.add(const Duration(days: 1)) : now;
      final dateLabel = isLateInDay ? 'tomorrow' : 'today';

      final geminiAsync = ref.read(geminiServiceProvider);
      final gemini = geminiAsync.maybeWhen(
        data: (g) => g,
        orElse: () => null,
      );

      if (gemini == null) {
        await _loadTodaysTasks();
        return;
      }

      final operations = await gemini.generateDailyOperations(
        blueprintSummary,
        null,
        null,
        targetDate: targetDate,
        dateLabel: dateLabel,
      );

      // Add new tasks (max 5-7 to be realistic)
      final maxTasks = 6; 
      final tasksToAdd = operations.take(maxTasks);
      
      for (final op in tasksToAdd) {
        final taskWithGoal = op.copyWith(goalId: goals.first.id, targetDate: targetDate);
        await addTask(
          goals.first.id,
          taskWithGoal.taskText,
          priority: taskWithGoal.priority,
          linkedNodeName: taskWithGoal.linkedNodeName,
          targetDate: taskWithGoal.targetDate,
        );
      }

      await _loadTodaysTasks();
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }
}

class TasksByGoalNotifier extends StateNotifier<AsyncValue<List<DailyTask>>> {
  final Future<DatabaseService> dbFuture;
  final String goalId;

  TasksByGoalNotifier(this.dbFuture, this.goalId) : super(const AsyncValue.loading()) {
    _loadTasks();
  }

  Future<void> _loadTasks() async {
    try {
      final db = await dbFuture;
      final tasks = await db.getTasksByGoal(goalId);
      state = AsyncValue.data(tasks);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> refresh() async {
    await _loadTasks();
  }
}

class DailyTasksNotifier extends StateNotifier<AsyncValue<List<DailyTask>>> {
  final Future<DatabaseService> dbFuture;
  final DateTime date;
  final Ref ref;

  DailyTasksNotifier(this.dbFuture, this.date, this.ref) : super(const AsyncValue.loading()) {
    _loadTasksForDate();
  }

  Future<void> _loadTasksForDate() async {
    try {
      final db = await dbFuture;
      final tasks = await db.getTasksForDate(date);
      state = AsyncValue.data(tasks);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> completeTask(String taskId) async {
    try {
      final tasksData = state.maybeWhen(
        data: (t) => t,
        orElse: () => <DailyTask>[],
      );
      final task = tasksData.firstWhereOrNull((t) => t.id == taskId);
      if (task != null) {
        final xpGain = _calculateXpForTask(task);
        if (task.linkedNodeName != null && task.linkedNodeName!.isNotEmpty) {
          await ref.read(neuralNodesProvider.notifier).addXpToNode(task.linkedNodeName!, xpGain);
        }

        final updated = task.copyWith(
          status: TaskStatus.completed,
          completedAt: DateTime.now(),
        );
        final db = await dbFuture;
        await db.saveTask(updated);
        await _loadTasksForDate();
      }
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> skipTask(String taskId) async {
    try {
      final tasksData = state.maybeWhen(
        data: (t) => t,
        orElse: () => <DailyTask>[],
      );
      final task = tasksData.firstWhereOrNull((t) => t.id == taskId);
      if (task != null) {
        final updated = task.copyWith(status: TaskStatus.skipped);
        final db = await dbFuture;
        await db.saveTask(updated);
        await _loadTasksForDate();
      }
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  int _calculateXpForTask(DailyTask task) {
    final baseXp = 12 + (task.priority * 4);
    final node = ref.read(neuralNodesProvider).maybeWhen(
      data: (nodes) => nodes.firstWhereOrNull((n) => n.name == task.linkedNodeName),
      orElse: () => null,
    );

    if (node == null) {
      return baseXp.clamp(8, 60);
    }

    final progress = (node.progressPercent / 100).clamp(0.0, 1.0);
    final levelFactor = (20.0 / (node.level + 10)).clamp(0.7, 1.2);
    final progressFactor = (1.1 - progress).clamp(0.5, 1.2);
    final difficultyFactor = (1.0 + (task.priority - 3) * 0.12).clamp(0.8, 1.4);
    final xp = (baseXp * levelFactor * progressFactor * difficultyFactor).round();
    return xp.clamp(8, 65);
  }
}
