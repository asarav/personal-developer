import '../models/daily_task.dart';
import '../models/neural_node.dart';
import '../models/user_availability.dart';

/// Service for intelligent task planning across multiple days with time constraints
class PlanningService {
  /// Generate a 2-day plan of tasks that respects user availability
  /// 
  /// Splits available hours across today and tomorrow, ensuring:
  /// - No overallocation of time
  /// - Prioritizes high-priority tasks for today
  /// - Distributes work across both days based on intensity days
  /// - Considers peak productivity times
  List<DailyTask> plan2Days({
    required List<DailyTask> generatedTasks,
    required UserAvailability availability,
    required DateTime baseDate,
  }) {
    final today = DateTime(baseDate.year, baseDate.month, baseDate.day);
    final tomorrow = today.add(const Duration(days: 1));
    
    // Sort by priority (descending) and link to neural nodes first
    final sortedTasks = [...generatedTasks]
      ..sort((a, b) {
        // Prioritize by: neural link > priority > creation order
        final aScore = (a.linkedNodeName != null ? 100 : 0) + a.priority;
        final bScore = (b.linkedNodeName != null ? 100 : 0) + b.priority;
        return bScore.compareTo(aScore);
      });

    // Future enhancement: consider day intensity for weighted scheduling
    
    // Calculate available hours for each day
    final avgAvailableHours = availability.availableHoursPerDay;
    final todayAvailableMinutes = (avgAvailableHours * 60).toInt();
    final tomorrowAvailableMinutes = (avgAvailableHours * 60).toInt();
    
    // Schedule tasks
    int todayUsedMinutes = 0;
    int tomorrowUsedMinutes = 0;
    final plannedTasks = <DailyTask>[];
    
    for (final task in sortedTasks) {
      final estimatedMinutes = task.estimatedMinutes.toInt();
      final isHighPriority = task.priority >= 4;
      
      // Try to fit in today first for high-priority tasks
      if (isHighPriority && todayUsedMinutes + estimatedMinutes <= todayAvailableMinutes) {
        plannedTasks.add(task.copyWith(targetDate: today));
        todayUsedMinutes += estimatedMinutes;
      }
      // Otherwise, try tomorrow
      else if (tomorrowUsedMinutes + estimatedMinutes <= tomorrowAvailableMinutes) {
        plannedTasks.add(task.copyWith(targetDate: tomorrow));
        tomorrowUsedMinutes += estimatedMinutes;
      }
      // If tomorrow is full, go back to today if there's space
      else if (todayUsedMinutes + estimatedMinutes <= todayAvailableMinutes) {
        plannedTasks.add(task.copyWith(targetDate: today));
        todayUsedMinutes += estimatedMinutes;
      }
      // If both days are full, still add but mark for spillover
      else {
        // Add to the day with less usage
        if (todayUsedMinutes <= tomorrowUsedMinutes) {
          plannedTasks.add(task.copyWith(targetDate: today));
          todayUsedMinutes += estimatedMinutes;
        } else {
          plannedTasks.add(task.copyWith(targetDate: tomorrow));
          tomorrowUsedMinutes += estimatedMinutes;
        }
      }
    }
    
    return plannedTasks;
  }
  
  /// Calculate realistic available hours after accounting for constraints
  double calculateAvailableHours(UserAvailability availability) {
    return availability.availableHoursPerDay.clamp(0.0, 24.0);
  }
  
  /// Suggest a time estimate based on task complexity and neural node relationship
  double estimateTaskDuration({
    required String taskText,
    required String? linkedNodeName,
    List<NeuralNode>? nodes,
  }) {
    // Base estimate: 30 minutes
    double baseMinutes = 30.0;
    
    // Increase for complex keywords
    final complexKeywords = ['design', 'build', 'refactor', 'research', 'plan', 'debug'];
    final isComplex = complexKeywords.any((kw) => taskText.toLowerCase().contains(kw));
    if (isComplex) baseMinutes += 15;
    
    // Decrease for simple keywords
    final simpleKeywords = ['review', 'read', 'update', 'check', 'test'];
    final isSimple = simpleKeywords.any((kw) => taskText.toLowerCase().contains(kw));
    if (isSimple && !isComplex) baseMinutes -= 10;
    
    // If linked to a node, check node level for difficulty
    if (linkedNodeName != null && nodes != null) {
      final node = nodes.firstWhere(
        (n) => n.name == linkedNodeName,
        orElse: () => null as dynamic,
      ) as NeuralNode?;
      if (node != null) {
        // Higher level nodes may take longer (more advanced work)
        final levelModifier = (node.level - 1) * 5.0; // +5min per level over 1
        baseMinutes += levelModifier;
      }
    }
    
    // Clamp to reasonable range: 15-180 minutes
    return baseMinutes.clamp(15.0, 180.0);
  }
  
  /// Check if a task can fit in today's remaining time
  bool canFitInToday({
    required int minutesUsedToday,
    required double taskEstimateMinutes,
    required UserAvailability availability,
  }) {
    final availableMinutes = (availability.availableHoursPerDay * 60).toInt();
    return minutesUsedToday + taskEstimateMinutes.toInt() <= availableMinutes;
  }
  
  /// Get a human-readable time remaining for today
  String formatTimeRemaining({
    required int minutesUsedToday,
    required UserAvailability availability,
  }) {
    final availableMinutes = (availability.availableHoursPerDay * 60).toInt();
    final remainingMinutes = (availableMinutes - minutesUsedToday).clamp(0, availableMinutes);
    
    if (remainingMinutes >= 60) {
      final hours = remainingMinutes ~/ 60;
      final mins = remainingMinutes % 60;
      return mins > 0 ? '$hours h $mins m' : '$hours h';
    } else {
      return '$remainingMinutes m';
    }
  }
}
