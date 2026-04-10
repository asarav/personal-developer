import 'package:flutter/services.dart';
import 'package:uuid/uuid.dart';

String generateId() {
  return const Uuid().v4();
}

void playUiSound([SystemSoundType type = SystemSoundType.click]) {
  SystemSound.play(type);
}

String formatDuration(Duration duration) {
  final hours = duration.inHours;
  final minutes = duration.inMinutes.remainder(60);
  if (hours > 0) {
    return '$hours h $minutes m ago';
  }
  return '$minutes m ago';
}

String formatDate(DateTime date) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final yesterday = DateTime(now.year, now.month, now.day - 1);
  final dateOnly = DateTime(date.year, date.month, date.day);

  if (dateOnly == today) {
    return 'Today at ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
  } else if (dateOnly == yesterday) {
    return 'Yesterday at ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
  } else {
    return '${date.month}/${date.day}/${date.year}';
  }
}
