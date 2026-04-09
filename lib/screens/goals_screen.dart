import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/goal.dart';
import '../providers/blueprint_provider.dart';
import '../utils/themes.dart';
import '../widgets/neural_link_background.dart';

class GoalsScreen extends ConsumerStatefulWidget {
  const GoalsScreen({super.key});

  @override
  ConsumerState<GoalsScreen> createState() => _GoalsScreenState();
}

class _GoalsScreenState extends ConsumerState<GoalsScreen> {
  late TextEditingController _nameController;
  late TextEditingController _descController;
  Goal? _editingGoal;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController();
    _descController = TextEditingController();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descController.dispose();
    super.dispose();
  }

  void _startEdit(Goal goal) {
    setState(() {
      _editingGoal = goal;
      _nameController.text = goal.name;
      _descController.text = goal.description;
    });
  }

  void _clearEdit() {
    setState(() {
      _editingGoal = null;
      _nameController.clear();
      _descController.clear();
    });
  }

  Future<void> _saveGoal() async {
    if (_nameController.text.isEmpty || _descController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('All fields required')),
      );
      return;
    }

    final notifier = ref.read(blueprintProvider.notifier);
    
    if (_editingGoal != null) {
      // Update existing goal
      final updated = _editingGoal!.copyWith(
        name: _nameController.text,
        description: _descController.text,
        updatedAt: DateTime.now(),
      );
      await notifier.updateGoal(updated);
    } else {
      // Add new goal
      await notifier.addGoal(_nameController.text, _descController.text);
    }

    _clearEdit();
  }

  Future<void> _deleteGoal(Goal goal) async {
    await ref.read(blueprintProvider.notifier).deleteGoal(goal.id);
  }

  @override
  Widget build(BuildContext context) {
    final goalsAsync = ref.watch(blueprintProvider);

    return Scaffold(
      backgroundColor: AppColors.darkBg,
      appBar: AppBar(
        backgroundColor: AppColors.darkBg,
        elevation: 0,
        title: const Text(
          'LIFE GOALS',
          style: TextStyle(
            color: AppColors.terminalGreen,
            fontFamily: 'JetBrainsMono',
            letterSpacing: 2.0,
          ),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.inceptionBlue),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: NeuralLinkBackground(
        child: goalsAsync.when(
          data: (goals) {
            final activeGoals = goals.where((g) => g.active).toList();
            return ListView(
              padding: const EdgeInsets.all(20),
              children: [
                // Form Section
                Container(
                  decoration: BoxDecoration(
                    border: Border.all(color: AppColors.inceptionBlue),
                    borderRadius: BorderRadius.circular(8),
                    color: AppColors.darkBlue,
                  ),
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _editingGoal == null ? 'ADD NEW GOAL' : 'EDIT GOAL',
                        style: const TextStyle(
                          color: AppColors.terminalGreen,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          fontFamily: 'JetBrainsMono',
                          letterSpacing: 1.0,
                        ),
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: _nameController,
                        decoration: const InputDecoration(
                          labelText: 'Goal Name',
                          hintText: 'e.g., Master Systems Design',
                        ),
                        style: const TextStyle(color: AppColors.textLight),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _descController,
                        decoration: const InputDecoration(
                          labelText: 'Description',
                          hintText: 'Why is this important? What will this enable?',
                        ),
                        maxLines: 3,
                        style: const TextStyle(color: AppColors.textLight),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          ElevatedButton(
                            onPressed: _saveGoal,
                            child: Text(_editingGoal == null ? 'ADD GOAL' : 'UPDATE GOAL'),
                          ),
                          if (_editingGoal != null)
                            Padding(
                              padding: const EdgeInsets.only(left: 8.0),
                              child: ElevatedButton(
                                onPressed: _clearEdit,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.grey[700],
                                ),
                                child: const Text('CANCEL'),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // Goals List
                if (activeGoals.isEmpty)
                  Container(
                    padding: const EdgeInsets.symmetric(vertical: 32),
                    alignment: Alignment.center,
                    child: const Text(
                      'No active goals. Define your objectives above.',
                      style: TextStyle(
                        color: AppColors.textMuted,
                        fontFamily: 'JetBrainsMono',
                      ),
                    ),
                  )
                else
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'ACTIVE GOALS',
                        style: TextStyle(
                          color: AppColors.terminalGreen,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          fontFamily: 'JetBrainsMono',
                          letterSpacing: 1.0,
                        ),
                      ),
                      const SizedBox(height: 12),
                      ...activeGoals.map((goal) => Padding(
                        padding: const EdgeInsets.only(bottom: 12.0),
                        child: Container(
                          decoration: BoxDecoration(
                            border: Border.all(color: AppColors.inceptionBlue),
                            borderRadius: BorderRadius.circular(4),
                            color: AppColors.darkBlue,
                          ),
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Text(
                                      goal.name,
                                      style: const TextStyle(
                                        color: AppColors.terminalGreen,
                                        fontWeight: FontWeight.bold,
                                        fontFamily: 'JetBrainsMono',
                                      ),
                                    ),
                                  ),
                                  Row(
                                    children: [
                                      IconButton(
                                        icon: const Icon(Icons.edit, size: 18),
                                        color: AppColors.inceptionBlue,
                                        onPressed: () => _startEdit(goal),
                                        padding: EdgeInsets.zero,
                                        constraints: const BoxConstraints(),
                                      ),
                                      const SizedBox(width: 8),
                                      IconButton(
                                        icon: const Icon(Icons.delete, size: 18),
                                        color: const Color(0xFFFF0040),
                                        onPressed: () => _deleteGoal(goal),
                                        padding: EdgeInsets.zero,
                                        constraints: const BoxConstraints(),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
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
                    ],
                  ),
              ],
            );
          },
          loading: () => const Center(
            child: CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation<Color>(AppColors.inceptionBlue),
            ),
          ),
          error: (err, st) => Center(
            child: Text('Error: $err'),
          ),
        ),
      ),
    );
  }
}
