import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/daily_task.dart';
import '../providers/blueprint_provider.dart';
import '../providers/tasks_provider.dart';
import '../providers/service_providers.dart';
import '../utils/helpers.dart';
import '../utils/themes.dart';
import '../widgets/neural_link_background.dart';

class BlueprintSetupScreen extends ConsumerStatefulWidget {
  const BlueprintSetupScreen({super.key});

  @override
  ConsumerState<BlueprintSetupScreen> createState() =>
      _BlueprintSetupScreenState();
}

class _BlueprintSetupScreenState extends ConsumerState<BlueprintSetupScreen> {
  final _goalNameController = TextEditingController();
  final _goalDescController = TextEditingController();
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void dispose() {
    _goalNameController.dispose();
    _goalDescController.dispose();
    super.dispose();
  }

  Future<void> _addGoal() async {
    final name = _goalNameController.text.trim();
    final desc = _goalDescController.text.trim();

    if (name.isEmpty || desc.isEmpty) {
      setState(() {
        _errorMessage = 'Both fields are required';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final blueprintNotifier = ref.read(blueprintProvider.notifier);
      await blueprintNotifier.addGoal(name, desc);

      _goalNameController.clear();
      _goalDescController.clear();

      setState(() {
        _isLoading = false;
      });

      if (!mounted) return;
      playUiSound();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Goal added successfully'),
          backgroundColor: AppColors.terminalGreen,
        ),
      );
    } catch (e) {
      setState(() {
        _errorMessage = 'Error adding goal: $e';
        _isLoading = false;
      });
    }
  }

  Future<void> _generateDailyOps() async {
    final goalsAsync = ref.read(blueprintProvider);
    final goals = goalsAsync.maybeWhen(
      data: (g) => g,
      orElse: () => <dynamic>[],
    );

    if (goals.isEmpty) {
      setState(() {
        _errorMessage = 'Add at least one goal first';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      // Wait for Gemini service to be available
      final geminiServiceFuture = ref.read(geminiServiceProvider.future);
      final gemini = await geminiServiceFuture;

      // Determine target date based on time of day
      final now = DateTime.now();
      final isLateInDay = now.hour >= 18; // After 6 PM
      final targetDate = isLateInDay ? now.add(const Duration(days: 1)) : now;
      final dateLabel = isLateInDay ? 'tomorrow' : 'today';

      final blueprintNotifier = ref.read(blueprintProvider.notifier);
      final blueprintSummary = await blueprintNotifier.getBlueprintSummary();

      final operations = await gemini.generateDailyOperations(
        blueprintSummary,
        null,
        null,
        targetDate: targetDate,
        dateLabel: dateLabel,
      );

      final tasksNotifier = ref.read(todayTasksProvider.notifier);
      final goalsTyped = goals;
      final firstGoal = goalsTyped.first;

      // Clear any existing pending tasks for today before adding new ones
      final existingTasksAsync = ref.read(todayTasksProvider);
      final existingTasks = existingTasksAsync.maybeWhen(
        data: (t) => t.where((task) => task.status == TaskStatus.pending).toList(),
        orElse: () => <DailyTask>[],
      );

      for (final task in existingTasks) {
        await tasksNotifier.skipTask(task.id);
      }

      for (final op in operations) {
        final taskWithGoal = op.copyWith(goalId: firstGoal.id);
        await tasksNotifier.addTask(
          firstGoal.id,
          taskWithGoal.taskText,
          priority: taskWithGoal.priority,
          linkedNodeName: taskWithGoal.linkedNodeName,
        );
      }

      setState(() {
        _isLoading = false;
      });

      if (!mounted) return;

      playUiSound();
      Navigator.of(context).pushReplacementNamed('/dashboard');
    } catch (e) {
      setState(() {
        _errorMessage = 'Error generating daily ops: $e';
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final blueprintAsyncValue = ref.watch(blueprintProvider);

    return Scaffold(
      backgroundColor: AppColors.darkBg,
      body: NeuralLinkBackground(
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'DEFINE SYSTEM ARCHITECTURE',
                  style: TextStyle(
                    color: AppColors.inceptionBlue,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    fontFamily: 'JetBrainsMono',
                    letterSpacing: 1.2,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Establish your life goals. The Architect will optimize daily operations.',
                  style: TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 12,
                    fontFamily: 'JetBrainsMono',
                  ),
                ),
                const SizedBox(height: 24),
                TextField(
                  controller: _goalNameController,
                  decoration: const InputDecoration(
                    labelText: 'Goal Name',
                    hintText: 'e.g., Master Systems Design',
                  ),
                  style: const TextStyle(color: AppColors.textLight),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _goalDescController,
                  decoration: const InputDecoration(
                    labelText: 'Description',
                    hintText: 'Why is this goal important?',
                  ),
                  maxLines: 3,
                  style: const TextStyle(color: AppColors.textLight),
                ),
                if (_errorMessage != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 12.0),
                    child: SelectableText(
                      _errorMessage!,
                      style: const TextStyle(
                        color: Color(0xFFFF0000),
                        fontSize: 12,
                        fontFamily: 'JetBrainsMono',
                      ),
                    ),
                  ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: _isLoading ? null : _addGoal,
                  child: _isLoading
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('ADD GOAL'),
                ),
                const SizedBox(height: 32),
                blueprintAsyncValue.when(
                  data: (goals) {
                    if (goals.isEmpty) {
                      return const SizedBox.shrink();
                    }
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Text(
                          'ACTIVE BLUEPRINTS',
                          style: TextStyle(
                            color: AppColors.terminalGreen,
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            fontFamily: 'JetBrainsMono',
                            letterSpacing: 1.0,
                          ),
                        ),
                        const SizedBox(height: 12),
                        ...goals.map((goal) => Padding(
                          padding: const EdgeInsets.only(bottom: 8.0),
                          child: Container(
                            decoration: BoxDecoration(
                              border:
                                  Border.all(color: AppColors.inceptionBlue),
                              borderRadius: BorderRadius.circular(4),
                              color: AppColors.darkBlue,
                            ),
                            padding: const EdgeInsets.all(12.0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  goal.name,
                                  style: const TextStyle(
                                    color: AppColors.inceptionBlue,
                                    fontWeight: FontWeight.bold,
                                    fontFamily: 'JetBrainsMono',
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  goal.description,
                                  style: const TextStyle(
                                    color: AppColors.textMuted,
                                    fontSize: 12,
                                    fontFamily: 'JetBrainsMono',
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )),
                        const SizedBox(height: 24),
                        ElevatedButton.icon(
                          onPressed: _isLoading ? null : _generateDailyOps,
                          icon: const Icon(Icons.play_arrow),
                          label: const Text('INITIALIZE DAILY OPS'),
                        ),
                      ],
                    );
                  },
                  loading: () => const Center(
                    child: CircularProgressIndicator(
                      valueColor:
                          AlwaysStoppedAnimation<Color>(AppColors.inceptionBlue),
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
      ),
    );
  }
}
