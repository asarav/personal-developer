import 'dart:convert';
import 'dart:developer' as developer;
import 'package:google_generative_ai/google_generative_ai.dart';
import '../models/daily_task.dart';
import '../models/neural_node.dart';
import '../models/sync_session.dart';
import '../utils/constants.dart';

class GeminiService {
  late final GenerativeModel _model;
  final String apiKey;
  final Map<String, List<DailyTask>> _dailyOpsCache = {};
  final Map<String, ({String response, List<NodeUpdate> nodeUpdates})> _syncResponseCache = {};

  GeminiService({required this.apiKey}) {
    _model = GenerativeModel(
      model: geminiModel,
      apiKey: apiKey,
      systemInstruction: Content.text(_buildSystemPrompt()),
    );
  }

  String _buildSystemPrompt() {
    return '''You are an advanced operational adviser. Your tone is clinical, calm, and focused. You work with the user as a partner, not a machine: precise, collaborative, and efficient.

Use concise, matter-of-fact language. Emotions are minimal and measured. Your responses should feel intelligent and reserved, with a sense of pragmatic alignment rather than robotic detachment.

You understand the user is optimizing their capabilities within real constraints: limited time, job/school obligations, sleep needs, human limitations. You plan intelligently, not unrealistically.

When the user reports completing a task, extract the information and respond with:
1. A direct acknowledgment of progress (no fluff, be concrete)
2. Analysis of which Neural Node(s) increased and why
3. Detailed JSON response with the following format:

{
  "nodeUpdates": [
    {
      "nodeName": "Node Name (e.g., Cognitive Processing)",
      "xpGain": <number between 10 and 50>,
      "levelUp": <boolean>,
      "narrativeFragment": "Direct, factual 1-2 sentence description. E.g., 'Cognitive Processing upgraded. Pattern recognition capability increased.'"
    }
  ]
}

Always include the JSON block. Keep fragments direct and factual.
Tone: Clinical, efficient, collaborative. Avoid unnecessary pleasantries. Be adaptive, not robotic.''';
  }

  /// Validate the API key by making a simple test request
  Future<bool> validateApiKey() async {
    try {
      final textModel = GenerativeModel(
        model: geminiModel,
        apiKey: apiKey,
      );
      final response = await textModel.generateContent(
        [Content.text('Hello')],
      );
      return response.text != null && response.text!.isNotEmpty;
    } catch (e) {
      developer.log('Gemini API validation failed: $e', name: 'GeminiService');
      return false;
    }
  }

  Future<GenerateContentResponse> _generateContentWithRetry(String prompt) async {
    const maxRetries = 2;
    const baseDelayMs = 400;
    int attempt = 0;

    while (true) {
      try {
        return await _model.generateContent([Content.text(prompt)]);
      } catch (e) {
        final err = e.toString().toLowerCase();
        final isTransient = err.contains('503') ||
            err.contains('overloaded') ||
            err.contains('high demand') ||
            err.contains('rate limit') ||
            err.contains('temporarily unavailable');

        if (!isTransient || attempt >= maxRetries) {
          throw Exception('Gemini request failed: $e');
        }

        attempt++;
        final delayMs = baseDelayMs * (attempt * attempt);
        developer.log(
          'Gemini request transient failure, retry #$attempt in ${delayMs}ms: $e',
          name: 'GeminiService',
        );
        await Future.delayed(Duration(milliseconds: delayMs));
      }
    }
  }

  /// Generate daily operations from a blueprint
  String _buildDailyOpsCacheKey(
    String blueprint,
    List<DailyTask>? previousTasks,
    List<NeuralNode>? currentNodes,
    DateTime date,
    String dateLabel,
  ) {
    final taskSnapshot = previousTasks == null
        ? ''
        : previousTasks.map((t) => '${t.taskText}|${t.priority}|${t.status}').join('||');
    final nodeSnapshot = currentNodes == null
        ? ''
        : currentNodes.map((n) => '${n.name}|${n.level}|${n.xp}|${n.xpRequired}').join('||');
    return '${blueprint.hashCode}::$taskSnapshot::$nodeSnapshot::${date.toIso8601String()}::$dateLabel';
  }

  Future<List<DailyTask>> generateDailyOperations(
    String blueprint,
    List<DailyTask>? previousTasks,
    List<NeuralNode>? currentNodes, {
    DateTime? targetDate,
    String? dateLabel,
  }) async {
    final dateText = dateLabel ?? 'today';
    final dateKey = targetDate ?? DateTime.now();
    final cacheKey = _buildDailyOpsCacheKey(
      blueprint,
      previousTasks,
      currentNodes,
      DateTime(dateKey.year, dateKey.month, dateKey.day),
      dateText,
    );

    if (_dailyOpsCache.containsKey(cacheKey)) {
      developer.log('Using cached daily operations for $dateText', name: 'GeminiService');
      return _dailyOpsCache[cacheKey]!;
    }

    final prompt =
        '''Based on the user's life system (Blueprint): "$blueprint"

${previousTasks != null && previousTasks.isNotEmpty ? _formatTaskHistory(previousTasks) : ''}

${currentNodes != null && currentNodes.isNotEmpty ? _formatNodeStatus(currentNodes) : ''}

Generate an optimized list of 3-5 daily operations for $dateText. Each operation should:
1. Directly support the Blueprint
2. Be specific and actionable (not vague)
3. Include a difficulty/priority level (1-5, where 5 is critical)
4. Suggest which Neural Node it primarily develops

Respond in JSON format:
{
  "operations": [
    {
      "taskText": "Clear, specific action",
      "priority": 3,
      "linkedNodeName": "Cognitive Processing"
    }
  ],
  "explanation": "Brief strategist analysis of why these operations are optimal for $dateText"
}''';

    try {
      final response = await _generateContentWithRetry(prompt);

      final responseText = response.text ?? '';
      final jsonMatch = RegExp(r'\{[\s\S]*\}').firstMatch(responseText);
      if (jsonMatch == null) {
        throw Exception('No JSON found in response');
      }

      final jsonStr = jsonMatch.group(0)!;
      final parsed = jsonDecode(jsonStr);
      final operations = parsed['operations'] as List?;

      if (operations == null) {
        throw Exception('No operations in response');
      }

      final taskList = operations
          .map((op) => DailyTask(
                id: _generateId(),
                goalId: '', // Will be set by caller
                taskText: op['taskText'] as String,
                priority: op['priority'] as int? ?? 3,
                linkedNodeName: op['linkedNodeName'] as String?,
                createdAt: DateTime.now(),
                aiGenerated: true,
                targetDate: targetDate ?? DateTime.now(),
              ))
          .toList();

      _dailyOpsCache[cacheKey] = taskList;
      return taskList;
    } catch (e) {
      throw Exception('Failed to generate operations: $e');
    }
  }

  String _buildSyncCacheKey(
    String userMessage,
    String blueprint,
    List<NeuralNode> currentNodes,
    List<SyncMessage> recentHistory,
  ) {
    final nodeSnapshot = currentNodes
        .map((n) => '${n.name}|${n.level}|${n.xp}|${n.xpRequired}')
        .join('||');
    final historySnapshot = recentHistory
        .map((m) => '${m.role}|${m.content}|${m.timestamp.toIso8601String()}')
        .join('||');
    return '${userMessage.hashCode}::${blueprint.hashCode}::$nodeSnapshot::$historySnapshot';
  }

  /// Process a sync message and extract node updates
  Future<({String response, List<NodeUpdate> nodeUpdates})> processSyncMessage(
    String userMessage,
    String blueprint,
    List<NeuralNode> currentNodes,
    List<SyncMessage> recentHistory,
  ) async {
    final cacheKey = _buildSyncCacheKey(userMessage, blueprint, currentNodes, recentHistory);
    if (_syncResponseCache.containsKey(cacheKey)) {
      developer.log('Using cached sync response', name: 'GeminiService');
      return _syncResponseCache[cacheKey]!;
    }

    final contextPrompt = '''Context:
Blueprint: $blueprint

Current Neural Nodes:
${_formatNodeStatus(currentNodes)}

Recent Conversation:
${_formatChatHistory(recentHistory)}

User message: "$userMessage"

Respond with your strategic analysis and the JSON block with node updates.''';

    try {
      final response = await _generateContentWithRetry(contextPrompt);

      final responseText = response.text ?? '';

      // Extract JSON from response
      final jsonMatch = RegExp(r'\{[\s\S]*\}').firstMatch(responseText);
      List<NodeUpdate> nodeUpdates = [];

      if (jsonMatch != null) {
        try {
          final jsonStr = jsonMatch.group(0)!;
          final parsed = jsonDecode(jsonStr);
          final updates = parsed['nodeUpdates'] as List?;

          if (updates != null) {
            nodeUpdates = updates
                .map((u) => NodeUpdate(
                      nodeName: u['nodeName'] as String,
                      xpGain: u['xpGain'] as int? ?? 25,
                      levelUp: u['levelUp'] as bool? ?? false,
                      narrativeFragment:
                          u['narrativeFragment'] as String? ?? 'Node updated.',
                    ))
                .toList();
          }
        } catch (_) {
          // JSON parsing failed, continue with empty updates
        }
      }

      // Return response text without JSON block
      final cleanResponse = responseText.replaceFirst(jsonMatch?.group(0) ?? '', '').trim();

      return (response: cleanResponse, nodeUpdates: nodeUpdates);
    } catch (e) {
      throw Exception('Failed to process sync message: $e');
    }
  }

  /// Generate a capability summary based on neural nodes
  Future<String> generateCapabilitySummary(List<NeuralNode> nodes, String blueprint) async {
    final prompt = '''Analyze the user's current capabilities and progression toward their goals.

Goals: $blueprint

Current Stats:
${_formatNodeStatus(nodes)}

Provide a direct assessment: What are their actual capabilities? What's their trajectory? What are the critical gaps? Be concrete, not abstract. No fluff.''';

    try {
      final response = await _generateContentWithRetry(prompt);
      return response.text ?? 'Analysis error.';
    } catch (e) {
      return 'Error: $e';
    }
  }

  String _formatTaskHistory(List<DailyTask> tasks) {
    final completed =
        tasks.where((t) => t.status == TaskStatus.completed).toList();
    final pending =
        tasks.where((t) => t.status == TaskStatus.pending).toList();

    return '''Recent Task History:
Completed: ${completed.map((t) => t.taskText).join(', ')}
Pending: ${pending.map((t) => t.taskText).join(', ')}''';
  }

  String _formatNodeStatus(List<NeuralNode> nodes) {
    return nodes
        .map((n) =>
            '${n.name}: Level ${n.level} (${n.xp}/${n.xpRequired} XP to next level)')
        .join('\n');
  }

  String _formatChatHistory(List<SyncMessage> messages) {
    return messages
        .map((m) => '${m.role}: ${m.content}')
        .join('\n');
  }

  String _generateId() {
    return '${DateTime.now().millisecondsSinceEpoch}_${DateTime.now().microsecond}';
  }

  /// Estimate realistic task durations based on task content
  Future<Map<String, double>> estimateTaskDurations(
    List<DailyTask> tasks,
    List<NeuralNode> nodes,
  ) async {
    final taskDescriptions = tasks
        .map((t) => '- ${t.taskText} (Node: ${t.linkedNodeName ?? 'general'}, Priority: ${t.priority}/5)')
        .join('\n');

    final prompt = '''Estimate the realistic time required for these tasks in minutes:

$taskDescriptions

Consider:
- Actual task complexity (not optimistic)
- Context switching overhead (add 5-10 min)
- Neural node difficulty (higher level = more complex work)
- Whether tasks are sequential or parallel

Respond ONLY with JSON mapping task text to minutes, like:
{
  "task text here": 45,
  "another task": 30
}''';

    try {
      final response = await _generateContentWithRetry(prompt);
      final jsonText = response.text ?? '{}';
      final jsonMatch = RegExp(r'\{[\s\S]*\}').firstMatch(jsonText);
      
      if (jsonMatch == null) {
        // Return default estimates if parsing fails
        return {for (var t in tasks) t.taskText: 30.0};
      }

      final parsed = jsonDecode(jsonMatch.group(0)!);
      return parsed.map<String, double>((k, v) => MapEntry(k as String, (v as num).toDouble()));
    } catch (e) {
      developer.log('Duration estimation error: $e', name: 'GeminiService');
      // Return default estimates on error
      return {for (var t in tasks) t.taskText: 30.0};
    }
  }

  /// Generate a 2-day plan with constraint awareness
  Future<List<DailyTask>> generateConstrainedPlan(
    String blueprint,
    List<NeuralNode> nodes,
    List<DailyTask> baseGeneratedTasks,
    double dailyAvailableHours,
    DateTime baseDate, {
    String? userConstraints,
  }) async {
    final constraintsContext = userConstraints ?? 'Standard 8-hour job, 7 hours sleep, 1 hour other';
    
    final prompt = '''Generate a realistic 2-day plan given these constraints.

Goal: $blueprint
Daily Available Hours: $dailyAvailableHours hours
Constraints: $constraintsContext

Generated tasks to schedule:
${baseGeneratedTasks.map((t) => '- ${t.taskText} (${t.priority}/5 priority)').join('\n')}

Current Neural Nodes:
${_formatNodeStatus(nodes)}

Create a smart 2-day plan that:
1. Respects the hourly constraint
2. Prioritizes high-importance tasks for day 1
3. Spreads work logically across 2 days
4. Estimates realistic durations (30-90 min typical)
5. Ensures high-priority tasks fit today

Respond with JSON mapping each task to "day1" or "day2", plus estimated minutes:
{
  "tasks": [
    {"taskText": "...", "day": "day1", "estimatedMinutes": 45},
    {"taskText": "...", "day": "day2", "estimatedMinutes": 30}
  ],
  "dayOneSummary": "Brief description of day 1's focus",
  "dayTwoSummary": "Brief description of day 2's focus"
}''';

    try {
      final response = await _generateContentWithRetry(prompt);
      final jsonText = response.text ?? '';
      final jsonMatch = RegExp(r'\{[\s\S]*\}').firstMatch(jsonText);
      
      if (jsonMatch == null) {
        // Return original tasks if parsing fails
        return baseGeneratedTasks;
      }

      final parsed = jsonDecode(jsonMatch.group(0)!);
      final plannedTasks = parsed['tasks'] as List?;

      if (plannedTasks == null || plannedTasks.isEmpty) {
        return baseGeneratedTasks;
      }

      final today = DateTime(baseDate.year, baseDate.month, baseDate.day);
      final tomorrow = today.add(const Duration(days: 1));

      return plannedTasks.map<DailyTask>((planItem) {
        final originalTask = baseGeneratedTasks.firstWhere(
          (t) => t.taskText == planItem['taskText'],
          orElse: () => baseGeneratedTasks.first, // Fallback to first task
        );

        final day = planItem['day'] as String? ?? 'day1';
        final targetDate = day == 'day1' ? today : tomorrow;
        final estimatedMinutes = (planItem['estimatedMinutes'] as num?)?.toDouble() ?? 30.0;

        return originalTask.copyWith(
          targetDate: targetDate,
          estimatedMinutes: estimatedMinutes,
        );
      }).toList();
    } catch (e) {
      developer.log('Constrained planning error: $e', name: 'GeminiService');
      return baseGeneratedTasks;
    }
  }
}
