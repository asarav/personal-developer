import 'package:json_annotation/json_annotation.dart';

part 'user_profile.g.dart';

@JsonSerializable()
class UserProfile {
  final String id;
  final String? apiKey; // Will be stored encrypted in secure storage
  final String? blueprintSummary;
  final bool windowsAutoLaunch;
  final DateTime createdAt;
  final DateTime updatedAt;

  UserProfile({
    required this.id,
    this.apiKey,
    this.blueprintSummary,
    this.windowsAutoLaunch = false,
    required this.createdAt,
    required this.updatedAt,
  });

  factory UserProfile.fromJson(Map<String, dynamic> json) =>
      _$UserProfileFromJson(json);

  Map<String, dynamic> toJson() => _$UserProfileToJson(this);

  UserProfile copyWith({
    String? id,
    String? apiKey,
    String? blueprintSummary,
    bool? windowsAutoLaunch,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return UserProfile(
      id: id ?? this.id,
      apiKey: apiKey ?? this.apiKey,
      blueprintSummary: blueprintSummary ?? this.blueprintSummary,
      windowsAutoLaunch: windowsAutoLaunch ?? this.windowsAutoLaunch,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
