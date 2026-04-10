import 'package:json_annotation/json_annotation.dart';

part 'user_availability.g.dart';

/// Represents user's real-world constraints and availability
@JsonSerializable()
class UserAvailability {
  /// Job/work commitment: hours per day (e.g., 8.0 for 8-hour job)
  final double jobHoursPerDay;
  
  /// Sleep requirement: hours per night (e.g., 7.0 for 7 hours)
  final double sleepHoursPerDay;
  
  /// Commute and breaks: hours per day (e.g., 1.0 for 1 hour total)
  final double otherCommitmentsHoursPerDay;
  
  /// Available hours for personal development per day
  /// Calculated as: 24 - job - sleep - otherCommitments
  double get availableHoursPerDay =>
      (24.0 - jobHoursPerDay - sleepHoursPerDay - otherCommitmentsHoursPerDay)
          .clamp(0.0, 24.0);
  
  /// Work start time (e.g., "09:00")
  final String workStartTime;
  
  /// Work end time (e.g., "17:00")
  final String workEndTime;
  
  /// Peak productivity hours (e.g., morning, afternoon, evening)
  final List<String> peakProductivityTimes; // ["morning", "afternoon"]
  
  /// Days when user can work intensively (0=Monday, 6=Sunday)
  final List<int> intenseWorkDays;

  UserAvailability({
    this.jobHoursPerDay = 8.0,
    this.sleepHoursPerDay = 7.0,
    this.otherCommitmentsHoursPerDay = 1.0,
    this.workStartTime = "09:00",
    this.workEndTime = "17:00",
    this.peakProductivityTimes = const ["morning"],
    this.intenseWorkDays = const [0, 1, 2, 3, 4], // Weekdays
  });

  factory UserAvailability.fromJson(Map<String, dynamic> json) =>
      _$UserAvailabilityFromJson(json);

  Map<String, dynamic> toJson() => _$UserAvailabilityToJson(this);

  UserAvailability copyWith({
    double? jobHoursPerDay,
    double? sleepHoursPerDay,
    double? otherCommitmentsHoursPerDay,
    String? workStartTime,
    String? workEndTime,
    List<String>? peakProductivityTimes,
    List<int>? intenseWorkDays,
  }) {
    return UserAvailability(
      jobHoursPerDay: jobHoursPerDay ?? this.jobHoursPerDay,
      sleepHoursPerDay: sleepHoursPerDay ?? this.sleepHoursPerDay,
      otherCommitmentsHoursPerDay:
          otherCommitmentsHoursPerDay ?? this.otherCommitmentsHoursPerDay,
      workStartTime: workStartTime ?? this.workStartTime,
      workEndTime: workEndTime ?? this.workEndTime,
      peakProductivityTimes:
          peakProductivityTimes ?? this.peakProductivityTimes,
      intenseWorkDays: intenseWorkDays ?? this.intenseWorkDays,
    );
  }
}
