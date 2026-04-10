import 'dart:developer' as developer;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/neural_node.dart';
import '../providers/sync_provider.dart';
import '../providers/blueprint_provider.dart';
import '../providers/neural_nodes_provider.dart';
import '../providers/gemini_provider.dart';
import '../providers/service_providers.dart';
import '../providers/tasks_provider.dart';
import '../utils/helpers.dart';
import '../utils/themes.dart';
import '../widgets/message_bubble.dart';
import '../widgets/neural_link_background.dart';
import '../widgets/glitch_animation.dart';

class SendMessageIntent extends Intent {}
class ClearMessageIntent extends Intent {}

class SyncScreen extends ConsumerStatefulWidget {
  const SyncScreen({super.key});

  @override
  ConsumerState<SyncScreen> createState() => _SyncScreenState();
}

class _SyncScreenState extends ConsumerState<SyncScreen> {
  final _messageController = TextEditingController();
  final _scrollController = ScrollController();
  bool _isLoading = false;
  bool _showGlitch = false;
  String? _latestAiMessage;
  bool _initialized = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _ensureSessionAndGreet());
  }

  Future<void> _ensureSessionAndGreet() async {
    final currentSession = ref.read(currentSyncSessionProvider).maybeWhen(
      data: (session) => session,
      orElse: () => null,
    );

    if (currentSession == null) {
      await ref.read(currentSyncSessionProvider.notifier).ensureSessionExists();
    }

    if (!mounted) return;
    await _sendInitialGreeting();
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _sendMessage(String message) async {
    if (message.isEmpty || _isLoading) return;

    playUiSound();

    setState(() {
      _isLoading = true;
      _showGlitch = false;
      _latestAiMessage = null;
    });

    try {
      final syncNotifier = ref.read(currentSyncSessionProvider.notifier);
      
      // Get blueprint and nodes with fallback
      String blueprint = '';
      List<NeuralNode> nodes = [];
      
      final blueprintAsync = ref.read(blueprintProvider);
      blueprint = blueprintAsync.maybeWhen(
        data: (goals) => goals.map((g) => '${g.name}: ${g.description}').join('\n'),
        orElse: () => 'No goals defined yet',
      );

      final nodesAsync = ref.read(neuralNodesProvider);
      nodes = nodesAsync.maybeWhen(
        data: (n) => n,
        orElse: () => [],
      );

      // Log if context isn't fully loaded yet (will retry next time)
      if (blueprint.isEmpty || nodes.isEmpty) {
        developer.log('Warning: Incomplete context on first message send - blueprint: ${blueprint.isNotEmpty}, nodes: ${nodes.isNotEmpty}', name: 'SyncScreen');
      }

      // Check if user is asking to regenerate goals/tasks
      final lowerMessage = message.toLowerCase();
      final shouldRegenerate = lowerMessage.contains('regenerate') ||
          lowerMessage.contains('new tasks') ||
          lowerMessage.contains('refresh tasks') ||
          lowerMessage.contains('update goals') ||
          lowerMessage.contains('change goals') ||
          (lowerMessage.contains('goal') && lowerMessage.contains('new'));

      if (shouldRegenerate) {
        final tasksNotifier = ref.read(todayTasksProvider.notifier);
        await tasksNotifier.regenerateTodaysTasks(ref);
        
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Goals regenerated for today'),
              backgroundColor: Color(0xFF00FF00),
            ),
          );
        }
      }

      // Add user message to session first
      await syncNotifier.addMessage('user', message);
      _messageController.clear();

      // Get Gemini response
      final currentSession = ref.read(currentSyncSessionProvider).maybeWhen(
        data: (session) => session,
        orElse: () => null,
      );

      if (currentSession == null) {
        throw Exception('No sync session');
      }

      final result = await ref.read(processSyncMessageUseCaseProvider((
        userMessage: message,
        blueprint: blueprint,
        nodes: nodes,
        history: currentSession.messages,
      )).future);

      // Add AI response
      final aiResponse = result.response;
      setState(() {
        _latestAiMessage = aiResponse;
      });

      await syncNotifier.addMessage('assistant', aiResponse);

      // Process node updates
      if (result.nodeUpdates.isNotEmpty) {
        await syncNotifier.addNodeUpdates(result.nodeUpdates);

        // Apply node updates to database
        for (final update in result.nodeUpdates) {
          final nodesNotifier = ref.read(neuralNodesProvider.notifier);
          await nodesNotifier.addXpToNode(update.nodeName, update.xpGain);
          await nodesNotifier.updateNodeNarrative(
            update.nodeName,
            update.narrativeFragment,
          );
        }

        // Trigger glitch animation
        setState(() {
          _showGlitch = true;
        });

        Future.delayed(const Duration(milliseconds: 600), () {
          if (mounted) {
            setState(() {
              _showGlitch = false;
            });
          }
        });
      }

      _scrollToBottom();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: const Color(0xFFFF0000),
          ),
        );
      }
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _scrollToBottom() {
    Future.delayed(const Duration(milliseconds: 100), () {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _sendInitialGreeting() async {
    final syncAsync = ref.read(currentSyncSessionProvider);
    final currentSession = syncAsync.maybeWhen(
      data: (session) => session,
      orElse: () => null,
    );

    // Only send greeting if session is new (no messages yet)
    if (currentSession != null && currentSession.messages.isEmpty && !_initialized) {
      _initialized = true;
      
      final blueprintAsync = ref.watch(blueprintProvider);
      final blueprint = blueprintAsync.maybeWhen(
        data: (goals) => goals.map((g) => '${g.name}: ${g.description}').join('\n'),
        orElse: () => '',
      );

      if (blueprint.isEmpty) {
        // No goals yet
        await ref.read(currentSyncSessionProvider.notifier).addMessage(
          'assistant',
          'Systems online. No objectives defined. What do you want to accomplish?',
        );
      } else {
        final db = await ref.read(databaseProvider.future);
        final hasDailyPlan = await db.hasAiGeneratedTasksForDate(DateTime.now());
        final now = DateTime.now();
        final greeting = hasDailyPlan
            ? (now.hour < 12
                ? 'Daily plan detected. Share your top priorities and any updates for today.'
                : now.hour < 18
                    ? 'Your day plan is active. What has been completed and what remains?' 
                    : 'Evening report active. Confirm today’s progress and prepare tomorrow’s focus.')
            : (now.hour < 12
                ? 'No daily plan exists yet. What should be the top priority for today?'
                : now.hour < 18
                    ? 'No tasks were assigned yet. What should I generate for the remainder of the day?' 
                    : 'The day is wrapping up. Would you like me to plan tomorrow’s top tasks?');

        await ref.read(currentSyncSessionProvider.notifier).addMessage(
          'assistant',
          greeting,
        );
      }
      
      _scrollToBottom();
    }
  }

  @override
  Widget build(BuildContext context) {
    final syncAsync = ref.watch(currentSyncSessionProvider);

    return Scaffold(
      backgroundColor: AppColors.darkBg,
      appBar: AppBar(
        backgroundColor: AppColors.darkBg,
        elevation: 0,
        title: const Text(
          'OPERATIVE BRIEFING',
          style: TextStyle(
            color: AppColors.terminalGreen,
            fontFamily: 'JetBrainsMono',
            letterSpacing: 2.0,
          ),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.flag, color: AppColors.inceptionBlue),
            tooltip: 'Goals',
            onPressed: () => Navigator.of(context).pushNamed('/goals'),
          ),
          IconButton(
            icon: const Icon(Icons.bar_chart, color: AppColors.inceptionBlue),
            tooltip: 'Stats',
            onPressed: () => Navigator.of(context).pushNamed('/stats'),
          ),
          IconButton(
            icon: const Icon(Icons.assignment, color: AppColors.inceptionBlue),
            tooltip: 'Daily Tasks',
            onPressed: () => Navigator.of(context).pushNamed('/dashboard'),
          ),
        ],
      ),
      body: NeuralLinkBackground(
        child: Shortcuts(
          shortcuts: <LogicalKeySet, Intent>{
            LogicalKeySet(LogicalKeyboardKey.control, LogicalKeyboardKey.enter): SendMessageIntent(),
            LogicalKeySet(LogicalKeyboardKey.escape): ClearMessageIntent(),
          },
          child: Actions(
            actions: <Type, Action<Intent>>{
              SendMessageIntent: CallbackAction(onInvoke: (_) {
                _sendMessage(_messageController.text.trim());
                return null;
              }),
              ClearMessageIntent: CallbackAction(onInvoke: (_) {
                _messageController.clear();
                return null;
              }),
            },
            child: Focus(
              autofocus: true,
              child: syncAsync.when(
                data: (session) {
            if (session == null) {
              return const Center(
                child: CircularProgressIndicator(
                  valueColor:
                      AlwaysStoppedAnimation<Color>(AppColors.inceptionBlue),
                ),
              );
            }

            return Column(
              children: [
                // Chat messages
                Expanded(
                  child: ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    itemCount: session.messages.length,
                    itemBuilder: (context, index) {
                      final message = session.messages[index];
                      final isLatest =
                          index == session.messages.length - 1 &&
                              message.role == 'assistant';

                      return GlitchAnimation(
                        isTriggered: _showGlitch && isLatest,
                        child: (isLatest && _latestAiMessage != null)
                            ? Padding(
                          padding: const EdgeInsets.symmetric(
                              vertical: 8.0, horizontal: 16.0),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.start,
                            children: [
                              Container(
                                constraints: BoxConstraints(
                                  maxWidth: MediaQuery.of(context).size.width *
                                      0.75,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.darkBlue,
                                  border: Border.all(
                                    color: AppColors.terminalGreen,
                                    width: 1.5,
                                  ),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                padding: const EdgeInsets.all(12.0),
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      _latestAiMessage!,
                                      style: const TextStyle(
                                        color: AppColors.textLight,
                                        fontSize: 14,
                                        fontFamily: 'JetBrainsMono',
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Opacity(
                                      opacity: 0.6,
                                      child: Text(
                                        _formatTime(message.timestamp),
                                        style: const TextStyle(
                                          color: AppColors.textMuted,
                                          fontSize: 12,
                                          fontFamily: 'JetBrainsMono',
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        )
                            : MessageBubble(
                          message: message.content,
                          isUser: message.role == 'user',
                          timestamp: message.timestamp,
                        ),
                      );
                    },
                  ),
                ),
                // Input field
                Container(
                  padding:
                      const EdgeInsets.fromLTRB(16, 12, 16, 24),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _messageController,
                          enabled: !_isLoading,
                          decoration: InputDecoration(
                            hintText: 'Report task or ask Architect...',
                            suffixIcon: _isLoading
                                ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: Padding(
                                padding: EdgeInsets.all(12.0),
                                child:
                                    CircularProgressIndicator(
                                  strokeWidth: 2,
                                  valueColor: AlwaysStoppedAnimation<
                                      Color>(AppColors.inceptionBlue),
                                ),
                              ),
                            )
                                : null,
                          ),
                          style: const TextStyle(
                            color: AppColors.textLight,
                            fontFamily: 'JetBrainsMono',
                          ),
                          onSubmitted: (value) {
                            _sendMessage(value);
                          },
                        ),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton(
                        onPressed: _isLoading
                            ? null
                            : () {
                          _sendMessage(
                              _messageController.text.trim());
                        },
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.all(12),
                          backgroundColor: AppColors.inceptionBlue,
                        ),
                        child: const Icon(Icons.send),
                      ),
                    ],
                  ),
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
          error: (err, st) => Center(
            child: Text(
              'Error: $err',
              style: const TextStyle(color: Color(0xFFFF0000)),
            ),
          ),
        ),
      ),
    ),
  ),
),
    );
  }

  String _formatTime(DateTime time) {
    return '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
  }
}
