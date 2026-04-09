// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'sync_session.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

SyncMessage _$SyncMessageFromJson(Map<String, dynamic> json) => SyncMessage(
  role: json['role'] as String,
  content: json['content'] as String,
  timestamp: DateTime.parse(json['timestamp'] as String),
);

Map<String, dynamic> _$SyncMessageToJson(SyncMessage instance) =>
    <String, dynamic>{
      'role': instance.role,
      'content': instance.content,
      'timestamp': instance.timestamp.toIso8601String(),
    };

NodeUpdate _$NodeUpdateFromJson(Map<String, dynamic> json) => NodeUpdate(
  nodeName: json['nodeName'] as String,
  xpGain: (json['xpGain'] as num).toInt(),
  levelUp: json['levelUp'] as bool,
  narrativeFragment: json['narrativeFragment'] as String,
);

Map<String, dynamic> _$NodeUpdateToJson(NodeUpdate instance) =>
    <String, dynamic>{
      'nodeName': instance.nodeName,
      'xpGain': instance.xpGain,
      'levelUp': instance.levelUp,
      'narrativeFragment': instance.narrativeFragment,
    };

SyncSession _$SyncSessionFromJson(Map<String, dynamic> json) => SyncSession(
  id: json['id'] as String,
  createdAt: DateTime.parse(json['createdAt'] as String),
  messages:
      (json['messages'] as List<dynamic>?)
          ?.map((e) => SyncMessage.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const [],
  nodeUpdates:
      (json['nodeUpdates'] as List<dynamic>?)
          ?.map((e) => NodeUpdate.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const [],
  summary: json['summary'] as String?,
);

Map<String, dynamic> _$SyncSessionToJson(SyncSession instance) =>
    <String, dynamic>{
      'id': instance.id,
      'createdAt': instance.createdAt.toIso8601String(),
      'messages': instance.messages,
      'nodeUpdates': instance.nodeUpdates,
      'summary': instance.summary,
    };
