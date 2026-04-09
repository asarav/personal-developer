// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'neural_node.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

NeuralNode _$NeuralNodeFromJson(Map<String, dynamic> json) => NeuralNode(
  id: json['id'] as String,
  name: json['name'] as String,
  level: (json['level'] as num?)?.toInt() ?? 1,
  xp: (json['xp'] as num?)?.toInt() ?? 0,
  xpRequired: (json['xpRequired'] as num?)?.toInt() ?? 100,
  lastUpdate: DateTime.parse(json['lastUpdate'] as String),
  lastNarrativeFragment: json['lastNarrativeFragment'] as String?,
  narrativeHistory:
      (json['narrativeHistory'] as List<dynamic>?)
          ?.map((e) => e as String)
          .toList() ??
      const [],
);

Map<String, dynamic> _$NeuralNodeToJson(NeuralNode instance) =>
    <String, dynamic>{
      'id': instance.id,
      'name': instance.name,
      'level': instance.level,
      'xp': instance.xp,
      'xpRequired': instance.xpRequired,
      'lastUpdate': instance.lastUpdate.toIso8601String(),
      'lastNarrativeFragment': instance.lastNarrativeFragment,
      'narrativeHistory': instance.narrativeHistory,
    };
