import 'package:flutter/material.dart';
import '../models/daily_task.dart';
import '../utils/themes.dart';

class TaskCard extends StatelessWidget {
  final DailyTask task;
  final VoidCallback? onComplete;
  final VoidCallback? onSkip;
  final VoidCallback? onTap;

  const TaskCard({
    super.key,
    required this.task,
    this.onComplete,
    this.onSkip,
    this.onTap,
  });

  Color _getPriorityColor() {
    switch (task.priority) {
      case 5:
        return const Color(0xFFFF0000);
      case 4:
        return const Color(0xFFFF6B00);
      case 3:
        return AppColors.terminalGreen;
      case 2:
        return AppColors.inceptionBlue;
      default:
        return AppColors.textMuted;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isCompleted = task.status == TaskStatus.completed;
    final isSkipped = task.status == TaskStatus.skipped;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          border: Border.all(
            color: _getPriorityColor(),
            width: 1.5,
          ),
          borderRadius: BorderRadius.circular(4),
          color: isCompleted
              ? AppColors.mutedGreen.withValues(alpha: 0.1)
              : AppColors.darkBlue,
        ),
        padding: const EdgeInsets.all(12.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    task.taskText,
                    style: TextStyle(
                      color: isCompleted
                          ? AppColors.textMuted
                          : AppColors.textLight,
                      fontSize: 14,
                      fontFamily: 'JetBrainsMono',
                      decoration: isCompleted ? TextDecoration.lineThrough : null,
                    ),
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: _getPriorityColor().withValues(alpha: 0.2),
                    border: Border.all(color: _getPriorityColor()),
                    borderRadius: BorderRadius.circular(2),
                  ),
                  child: Text(
                    'P${task.priority}',
                    style: TextStyle(
                      color: _getPriorityColor(),
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      fontFamily: 'JetBrainsMono',
                    ),
                  ),
                ),
              ],
            ),
            if (task.linkedNodeName != null)
              Padding(
                padding: const EdgeInsets.only(top: 6.0),
                child: Text(
                  '◆ ${task.linkedNodeName}',
                  style: const TextStyle(
                    color: AppColors.inceptionBlue,
                    fontSize: 11,
                    fontFamily: 'JetBrainsMono',
                  ),
                ),
              ),
            if (!isCompleted && !isSkipped)
              Padding(
                padding: const EdgeInsets.only(top: 8.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    ElevatedButton(
                      onPressed: onSkip,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.textMuted,
                        foregroundColor: AppColors.darkBg,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 6),
                      ),
                      child: const Text(
                        'Skip',
                        style: TextStyle(
                          fontSize: 11,
                          fontFamily: 'JetBrainsMono',
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton(
                      onPressed: onComplete,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.terminalGreen,
                        foregroundColor: AppColors.darkBg,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 6),
                      ),
                      child: const Text(
                        'Complete',
                        style: TextStyle(
                          fontSize: 11,
                          fontFamily: 'JetBrainsMono',
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            if (isCompleted)
              Padding(
                padding: const EdgeInsets.only(top: 6.0),
                child: Row(
                  children: const [
                    Icon(Icons.check_circle, color: AppColors.terminalGreen, size: 16),
                    SizedBox(width: 6),
                    Text(
                      'Completed',
                      style: TextStyle(
                        color: AppColors.terminalGreen,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        fontFamily: 'JetBrainsMono',
                      ),
                    ),
                  ],
                ),
              ),
            if (isSkipped)
              Padding(
                padding: const EdgeInsets.only(top: 6.0),
                child: Opacity(
                  opacity: 0.5,
                  child: Text(
                    'Skipped',
                    style: TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 11,
                      fontFamily: 'JetBrainsMono',
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
