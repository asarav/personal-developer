// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'daily_task.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

DailyTask _$DailyTaskFromJson(Map<String, dynamic> json) => DailyTask(
  id: json['id'] as String,
  goalId: json['goalId'] as String,
  taskText: json['taskText'] as String,
  status: json['status'] == null
      ? TaskStatus.pending
      : _statusFromJson(json['status'] as String),
  createdAt: DateTime.parse(json['createdAt'] as String),
  completedAt: json['completedAt'] == null
      ? null
      : DateTime.parse(json['completedAt'] as String),
  aiGenerated: json['aiGenerated'] as bool? ?? true,
  priority: (json['priority'] as num?)?.toInt() ?? 3,
  linkedNodeName: json['linkedNodeName'] as String?,
);

Map<String, dynamic> _$DailyTaskToJson(DailyTask instance) => <String, dynamic>{
  'id': instance.id,
  'goalId': instance.goalId,
  'taskText': instance.taskText,
  'status': _statusToJson(instance.status),
  'createdAt': instance.createdAt.toIso8601String(),
  'completedAt': instance.completedAt?.toIso8601String(),
  'aiGenerated': instance.aiGenerated,
  'priority': instance.priority,
  'linkedNodeName': instance.linkedNodeName,
};
