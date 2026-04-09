import 'package:json_annotation/json_annotation.dart';

part 'neural_node.g.dart';

@JsonSerializable()
class NeuralNode {
  final String id;
  final String name; // e.g., "Cognitive Processing", "Physical Durability"
  final int level;
  final int xp; // Current XP toward next level
  final int xpRequired; // XP needed for next level (e.g., 100)
  final DateTime lastUpdate;
  final String? lastNarrativeFragment; // Latest upgrade description
  final List<String> narrativeHistory; // Past upgrade descriptions

  NeuralNode({
    required this.id,
    required this.name,
    this.level = 1,
    this.xp = 0,
    this.xpRequired = 100,
    required this.lastUpdate,
    this.lastNarrativeFragment,
    this.narrativeHistory = const [],
  });

  factory NeuralNode.fromJson(Map<String, dynamic> json) =>
      _$NeuralNodeFromJson(json);

  Map<String, dynamic> toJson() => _$NeuralNodeToJson(this);

  /// Calculate progress as a percentage (0-100)
  double get progressPercent => (xp / xpRequired * 100).clamp(0, 100);

  /// Gain XP and handle level-ups
  NeuralNode gainXp(int amount) {
    int newXp = xp + amount;
    int newLevel = level;
    int newXpRequired = xpRequired;

    while (newXp >= newXpRequired) {
      newXp -= newXpRequired;
      newLevel++;
      // Exponential XP scaling: each level requires 10% more XP
      newXpRequired = (newXpRequired * 1.1).toInt();
    }

    return copyWith(
      level: newLevel,
      xp: newXp,
      xpRequired: newXpRequired,
      lastUpdate: DateTime.now(),
    );
  }

  NeuralNode copyWith({
    String? id,
    String? name,
    int? level,
    int? xp,
    int? xpRequired,
    DateTime? lastUpdate,
    String? lastNarrativeFragment,
    List<String>? narrativeHistory,
  }) {
    return NeuralNode(
      id: id ?? this.id,
      name: name ?? this.name,
      level: level ?? this.level,
      xp: xp ?? this.xp,
      xpRequired: xpRequired ?? this.xpRequired,
      lastUpdate: lastUpdate ?? this.lastUpdate,
      lastNarrativeFragment:
          lastNarrativeFragment ?? this.lastNarrativeFragment,
      narrativeHistory: narrativeHistory ?? this.narrativeHistory,
    );
  }
}
