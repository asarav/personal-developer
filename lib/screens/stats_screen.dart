import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/neural_nodes_provider.dart';
import '../providers/blueprint_provider.dart';
import '../providers/gemini_provider.dart';
import '../utils/themes.dart';
import '../widgets/neural_link_background.dart';
import '../widgets/neural_node_card.dart';

class StatsScreen extends ConsumerWidget {
  const StatsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final nodesAsync = ref.watch(neuralNodesProvider);
    final blueprintAsync = ref.watch(blueprintProvider);

    return Scaffold(
      backgroundColor: AppColors.darkBg,
      appBar: AppBar(
        backgroundColor: AppColors.darkBg,
        elevation: 0,
        title: const Text(
          'NEURAL NODE HISTORY',
          style: TextStyle(
            color: AppColors.inceptionBlue,
            fontFamily: 'JetBrainsMono',
            letterSpacing: 1.0,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.task),
            color: AppColors.inceptionBlue,
            onPressed: () {
              Navigator.of(context).pushReplacementNamed('/dashboard');
            },
          ),
        ],
      ),
      body: NeuralLinkBackground(
        child: nodesAsync.when(
          data: (nodes) {
            final blueprint = blueprintAsync.maybeWhen(
              data: (goals) => goals.map((g) => '${g.name}: ${g.description}').join('\n'),
              orElse: () => '',
            );

            // Only trigger capability summary if blueprint is loaded and not empty
            final capabilitySummaryAsync = (blueprint.isNotEmpty && blueprintAsync.maybeWhen(data: (_) => true, orElse: () => false))
                ? ref.watch(generateCapabilitySummaryUseCaseProvider((
                    nodes: nodes,
                    blueprint: blueprint,
                  )))
                : null;

            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                // Capability Summary
                if (capabilitySummaryAsync != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 24.0),
                    child: Container(
                      decoration: BoxDecoration(
                        border: Border.all(color: AppColors.terminalGreen),
                        borderRadius: BorderRadius.circular(8),
                        color: AppColors.darkBlue,
                      ),
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'CAPABILITY ANALYSIS',
                            style: TextStyle(
                              color: AppColors.terminalGreen,
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              fontFamily: 'JetBrainsMono',
                              letterSpacing: 1.0,
                            ),
                          ),
                          const SizedBox(height: 12),
                          capabilitySummaryAsync.when(
                            data: (summary) => Text(
                              summary,
                              style: const TextStyle(
                                color: AppColors.textLight,
                                fontSize: 12,
                                fontFamily: 'JetBrainsMono',
                                height: 1.4,
                              ),
                            ),
                            loading: () => const SizedBox(
                              height: 60,
                              child: Center(
                                child: CircularProgressIndicator(
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                      AppColors.inceptionBlue),
                                  strokeWidth: 2,
                                ),
                              ),
                            ),
                            error: (err, st) {
                              final errMsg = err.toString();
                              if (errMsg.contains('503') || errMsg.contains('overloaded') || errMsg.contains('high demand')) {
                                return Container(
                                  padding: const EdgeInsets.all(12.0),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF331100),
                                    border: Border.all(color: AppColors.accentOrange),
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'API temporarily overloaded',
                                        style: TextStyle(
                                          color: AppColors.accentOrange,
                                          fontSize: 12,
                                          fontFamily: 'JetBrainsMono',
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      const Text(
                                        "Google's AI model is experiencing high demand. Try again in a moment.",
                                        style: TextStyle(
                                          color: AppColors.textMuted,
                                          fontSize: 11,
                                          fontFamily: 'JetBrainsMono',
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              }
                              return Text(
                                'Analysis unavailable: $err',
                                style: const TextStyle(
                                  color: Color(0xFFFF0000),
                                  fontSize: 12,
                                  fontFamily: 'JetBrainsMono',
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                // Neural Nodes
                ...nodes.map((node) => Padding(
                  padding: const EdgeInsets.only(bottom: 16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      NeuralNodeCard(node: node),
                      if (node.narrativeHistory.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 12.0),
                          child: Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              border: Border.all(color: AppColors.inceptionBlue),
                              borderRadius: BorderRadius.circular(4),
                              color: AppColors.darkBlue,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Upgrade History',
                                  style: TextStyle(
                                    color: AppColors.terminalGreen,
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                    fontFamily: 'JetBrainsMono',
                                  ),
                                ),
                                const SizedBox(height: 8),
                                ...node.narrativeHistory
                                    .asMap()
                                    .entries
                                    .map((e) => Padding(
                                  padding: const EdgeInsets.only(bottom: 4.0),
                                  child: Text(
                                    '${e.key + 1}. ${e.value}',
                                    style: const TextStyle(
                                      color: AppColors.textMuted,
                                      fontSize: 10,
                                      fontFamily: 'JetBrainsMono',
                                      fontStyle: FontStyle.italic,
                                    ),
                                  ),
                                )),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                )),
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
            child: Text('Error: $err'),
          ),
        ),
      ),
    );
  }
}
