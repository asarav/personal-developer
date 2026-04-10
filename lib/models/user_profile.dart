import 'package:json_annotation/json_annotation.dart';
import 'user_availability.dart';

part 'user_profile.g.dart';

@JsonSerializable()
class UserProfile {
  final String id;
  final String? apiKey; // Will be stored encrypted in secure storage
  final String? blueprintSummary;
  final bool windowsAutoLaunch;
  final UserAvailability availability;
  final DateTime createdAt;
  final DateTime updatedAt;

  UserProfile({
    required this.id,
    this.apiKey,
    this.blueprintSummary,
    this.windowsAutoLaunch = false,
    UserAvailability? availability,
    required this.createdAt,
    required this.updatedAt,
  }) : availability = availability ?? UserAvailability();

  factory UserProfile.fromJson(Map<String, dynamic> json) =>
      _$UserProfileFromJson(json);

  Map<String, dynamic> toJson() => _$UserProfileToJson(this);

  UserProfile copyWith({
    String? id,
    String? apiKey,
    String? blueprintSummary,
    bool? windowsAutoLaunch,
    UserAvailability? availability,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return UserProfile(
      id: id ?? this.id,
      apiKey: apiKey ?? this.apiKey,
      blueprintSummary: blueprintSummary ?? this.blueprintSummary,
      windowsAutoLaunch: windowsAutoLaunch ?? this.windowsAutoLaunch,
      availability: availability ?? this.availability,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
