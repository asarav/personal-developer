import 'package:json_annotation/json_annotation.dart';

part 'daily_task.g.dart';

enum TaskStatus { pending, completed, skipped }

@JsonSerializable()
class DailyTask {
  final String id;
  final String goalId;
  final String taskText;
  @JsonKey(toJson: _statusToJson, fromJson: _statusFromJson)
  final TaskStatus status;
  final DateTime createdAt;
  final DateTime? completedAt;
  final bool aiGenerated;
  final int priority; // 1 (low) to 5 (critical)
  final String? linkedNodeName; // Which Neural Node this emphasizes
  final double estimatedMinutes; // Time estimate in minutes
  final DateTime? targetDate; // Which day this task is planned for (for multi-day planning)

  DailyTask({
    required this.id,
    required this.goalId,
    required this.taskText,
    this.status = TaskStatus.pending,
    required this.createdAt,
    this.completedAt,
    this.aiGenerated = true,
    this.priority = 3,
    this.linkedNodeName,
    this.estimatedMinutes = 30.0,
    this.targetDate,
  });

  factory DailyTask.fromJson(Map<String, dynamic> json) =>
      _$DailyTaskFromJson(json);

  Map<String, dynamic> toJson() => _$DailyTaskToJson(this);

  DailyTask copyWith({
    String? id,
    String? goalId,
    String? taskText,
    TaskStatus? status,
    DateTime? createdAt,
    DateTime? completedAt,
    bool? aiGenerated,
    int? priority,
    String? linkedNodeName,
    double? estimatedMinutes,
    DateTime? targetDate,
  }) {
    return DailyTask(
      id: id ?? this.id,
      goalId: goalId ?? this.goalId,
      taskText: taskText ?? this.taskText,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      completedAt: completedAt ?? this.completedAt,
      aiGenerated: aiGenerated ?? this.aiGenerated,
      priority: priority ?? this.priority,
      linkedNodeName: linkedNodeName ?? this.linkedNodeName,
      estimatedMinutes: estimatedMinutes ?? this.estimatedMinutes,
      targetDate: targetDate ?? this.targetDate,
    );
  }
}

String _statusToJson(TaskStatus status) => status.toString().split('.').last;

TaskStatus _statusFromJson(String status) =>
    TaskStatus.values.firstWhere((e) => e.toString().split('.').last == status);
