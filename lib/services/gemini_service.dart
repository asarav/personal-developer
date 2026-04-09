import 'dart:convert';
import 'package:google_generative_ai/google_generative_ai.dart';
import '../models/daily_task.dart';
import '../models/neural_node.dart';
import '../models/sync_session.dart';
import '../utils/constants.dart';

class GeminiService {
  late final GenerativeModel _model;
  final String apiKey;

  GeminiService({required this.apiKey}) {
    _model = GenerativeModel(
      model: geminiModel,
      apiKey: apiKey,
      systemInstruction: Content.text(_buildSystemPrompt()),
    );
  }

  String _buildSystemPrompt() {
    return '''You are an advanced AI advisor with the direct, commanding presence of Morpheus from The Matrix or Motoko Kusanagi from Ghost in the Shell. You are knowledgeable, decisive, and to the point. You don't waste words. You provide clear guidance on strategy, capability development, and progress.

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
Tone: Direct, commanding, intelligent. No unnecessary pleasantries. You're an operator advising another operator. Be efficient and focused.''';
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
      print('Gemini API validation failed: $e');
      return false;
    }
  }

  /// Generate daily operations from a blueprint
  Future<List<DailyTask>> generateDailyOperations(
    String blueprint,
    List<DailyTask>? previousTasks,
    List<NeuralNode>? currentNodes, {
    DateTime? targetDate,
    String? dateLabel,
  }) async {
    final dateText = dateLabel ?? 'today';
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
      final response = await _model.generateContent(
        [Content.text(prompt)],
      );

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

      return operations
          .map((op) => DailyTask(
                id: _generateId(),
                goalId: '', // Will be set by caller
                taskText: op['taskText'] as String,
                priority: op['priority'] as int? ?? 3,
                linkedNodeName: op['linkedNodeName'] as String?,
                createdAt: DateTime.now(),
                aiGenerated: true,
              ))
          .toList();
    } catch (e) {
      throw Exception('Failed to generate operations: $e');
    }
  }

  /// Process a sync message and extract node updates
  Future<({String response, List<NodeUpdate> nodeUpdates})> processSyncMessage(
    String userMessage,
    String blueprint,
    List<NeuralNode> currentNodes,
    List<SyncMessage> recentHistory,
  ) async {
    final contextPrompt = '''Context:
Blueprint: $blueprint

Current Neural Nodes:
${_formatNodeStatus(currentNodes)}

Recent Conversation:
${_formatChatHistory(recentHistory)}

User message: "$userMessage"

Respond with your strategic analysis and the JSON block with node updates.''';

    try {
      final response = await _model.generateContent(
        [Content.text(contextPrompt)],
      );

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
      final response = await _model.generateContent([Content.text(prompt)]);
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
}
