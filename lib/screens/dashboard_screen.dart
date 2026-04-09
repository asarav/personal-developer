import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/daily_task.dart';
import '../providers/tasks_provider.dart';
import '../providers/sync_provider.dart';
import '../utils/themes.dart';
import '../widgets/neural_link_background.dart';
import '../widgets/task_card.dart';
import 'sync_screen.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tasksAsync = ref.watch(todayTasksProvider);

    return Scaffold(
      backgroundColor: AppColors.darkBg,
      body: NeuralLinkBackground(
        child: SafeArea(
          child: CustomScrollView(
            slivers: [
              // Header
              SliverAppBar(
                backgroundColor: AppColors.darkBg,
                elevation: 0,
                pinned: true,
                title: const Text(
                  'ARCHITECT SYNC',
                  style: TextStyle(
                    color: AppColors.inceptionBlue,
                    fontFamily: 'JetBrainsMono',
                    letterSpacing: 1.0,
                  ),
                ),
                actions: [
                  IconButton(
                    icon: const Icon(Icons.info_outline),
                    color: AppColors.inceptionBlue,
                    onPressed: () {
                      Navigator.of(context).pushNamed('/stats');
                    },
                  ),
                  IconButton(
                    icon: const Icon(Icons.menu),
                    color: AppColors.inceptionBlue,
                    onPressed: () {
                      _showMenu(context, ref);
                    },
                  ),
                ],
              ),
              // Today's Operations
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 24, 16, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            "TODAY'S OPERATIONS",
                            style: TextStyle(
                              color: AppColors.terminalGreen,
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              fontFamily: 'JetBrainsMono',
                              letterSpacing: 1.0,
                            ),
                          ),
                          tasksAsync.whenData((tasks) {
                            final completed =
                                tasks.where((t) => t.status == TaskStatus.completed)
                                    .length;
                            return Text(
                              '$completed/${tasks.length}',
                              style: const TextStyle(
                                color: AppColors.inceptionBlue,
                                fontSize: 12,
                                fontFamily: 'JetBrainsMono',
                              ),
                            );
                          }).value ?? const SizedBox.shrink(),
                        ],
                      ),
                      const SizedBox(height: 12),
                      tasksAsync.when(
                        data: (tasks) {
                          if (tasks.isEmpty) {
                            return Container(
                              decoration: BoxDecoration(
                                border: Border.all(
                                    color: AppColors.inceptionBlue),
                                borderRadius: BorderRadius.circular(4),
                                color: AppColors.darkBlue,
                              ),
                              padding: const EdgeInsets.all(20),
                              child: const Text(
                                'No operations assigned. Open Sync to generate daily ops.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: AppColors.textMuted,
                                  fontFamily: 'JetBrainsMono',
                                ),
                              ),
                            );
                          }
                          return Column(
                            children: tasks
                                .map((task) => Padding(
                              padding: const EdgeInsets.only(bottom: 8.0),
                              child: TaskCard(
                                task: task,
                                onComplete: () {
                                  ref
                                      .read(todayTasksProvider.notifier)
                                      .completeTask(task.id);
                                },
                                onSkip: () {
                                  ref
                                      .read(todayTasksProvider.notifier)
                                      .skipTask(task.id);
                                },
                              ),
                            ))
                                .toList(),
                          );
                        },
                        loading: () => const SizedBox(
                          height: 100,
                          child: Center(
                            child: CircularProgressIndicator(
                              valueColor: AlwaysStoppedAnimation<Color>(
                                  AppColors.inceptionBlue),
                            ),
                          ),
                        ),
                        error: (err, st) => Text(
                          'Error: $err',
                          style: const TextStyle(color: Color(0xFFFF0000)),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              // Sync Button
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      ElevatedButton.icon(
                        onPressed: () {
                          ref
                              .read(currentSyncSessionProvider.notifier)
                              .ensureSessionExists()
                              .then((_) {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => const SyncScreen(),
                              ),
                            );
                          });
                        },
                        icon: const Icon(Icons.chat),
                        label: const Text('OPEN SYNC'),
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          backgroundColor: AppColors.inceptionBlue,
                        ),
                      ),
                      const SizedBox(height: 60),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showMenu(BuildContext context, WidgetRef ref) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.darkBlue,
      builder: (context) => Container(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.history, color: AppColors.inceptionBlue),
              title: const Text('Sync History'),
              textColor: AppColors.textLight,
              onTap: () {
                Navigator.pop(context);
                Navigator.pushNamed(context, '/sync-history');
              },
            ),
            ListTile(
              leading:
                  const Icon(Icons.settings, color: AppColors.inceptionBlue),
              title: const Text('Settings'),
              textColor: AppColors.textLight,
              onTap: () {
                Navigator.pop(context);
                Navigator.pushNamed(context, '/settings');
              },
            ),
            const Divider(color: AppColors.darkGrey),
            Padding(
              padding: const EdgeInsets.all(8.0),
              child: Text(
                'v1.0.0 | NEURAL LINK ARCHITECT',
                style: TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 11,
                  fontFamily: 'JetBrainsMono',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
