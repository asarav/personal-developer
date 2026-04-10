// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'user_availability.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

UserAvailability _$UserAvailabilityFromJson(Map<String, dynamic> json) =>
    UserAvailability(
      jobHoursPerDay: (json['jobHoursPerDay'] as num?)?.toDouble() ?? 8.0,
      sleepHoursPerDay: (json['sleepHoursPerDay'] as num?)?.toDouble() ?? 7.0,
      otherCommitmentsHoursPerDay:
          (json['otherCommitmentsHoursPerDay'] as num?)?.toDouble() ?? 1.0,
      workStartTime: json['workStartTime'] as String? ?? "09:00",
      workEndTime: json['workEndTime'] as String? ?? "17:00",
      peakProductivityTimes: (json['peakProductivityTimes'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          const ["morning"],
      intenseWorkDays: (json['intenseWorkDays'] as List<dynamic>?)
              ?.map((e) => e as int)
              .toList() ??
          const [0, 1, 2, 3, 4],
    );

Map<String, dynamic> _$UserAvailabilityToJson(UserAvailability instance) =>
    <String, dynamic>{
      'jobHoursPerDay': instance.jobHoursPerDay,
      'sleepHoursPerDay': instance.sleepHoursPerDay,
      'otherCommitmentsHoursPerDay': instance.otherCommitmentsHoursPerDay,
      'workStartTime': instance.workStartTime,
      'workEndTime': instance.workEndTime,
      'peakProductivityTimes': instance.peakProductivityTimes,
      'intenseWorkDays': instance.intenseWorkDays,
    };
