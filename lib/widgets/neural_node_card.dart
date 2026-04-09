import 'package:flutter/material.dart';
import '../models/neural_node.dart';
import '../utils/themes.dart';

class NeuralNodeCard extends StatelessWidget {
  final NeuralNode node;

  const NeuralNodeCard({
    super.key,
    required this.node,
  });

  IconData _getNodeIcon(String nodeName) {
    switch (nodeName.toLowerCase()) {
      case 'cognitive processing':
        return Icons.psychology;
      case 'physical durability':
        return Icons.fitness_center;
      case 'social engineering':
        return Icons.people;
      case 'emotional resilience':
        return Icons.healing;
      case 'pattern recognition':
        return Icons.search;
      case 'charisma':
        return Icons.star;
      case 'physical appearance':
        return Icons.face;
      default:
        return Icons.memory;
    }
  }

  @override
  Widget build(BuildContext context) {
    final icon = _getNodeIcon(node.name);

    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.inceptionBlue),
        borderRadius: BorderRadius.circular(6),
        color: AppColors.darkBlue,
      ),
      padding: const EdgeInsets.all(12.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                icon,
                color: AppColors.terminalGreen,
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  node.name.toUpperCase(),
                  style: const TextStyle(
                    color: AppColors.inceptionBlue,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    fontFamily: 'JetBrainsMono',
                    letterSpacing: 1.0,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'LVL ${node.level}',
                style: const TextStyle(
                  color: AppColors.terminalGreen,
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  fontFamily: 'JetBrainsMono',
                ),
              ),
              Text(
                '${node.xp}/${node.xpRequired} XP',
                style: const TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 11,
                  fontFamily: 'JetBrainsMono',
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          // XP bar
          ClipRRect(
            borderRadius: BorderRadius.circular(2),
            child: LinearProgressIndicator(
              value: node.progressPercent / 100,
              minHeight: 6,
              backgroundColor: AppColors.darkBg,
              valueColor:
                  const AlwaysStoppedAnimation<Color>(AppColors.inceptionBlue),
            ),
          ),
          if (node.lastNarrativeFragment != null)
            Padding(
              padding: const EdgeInsets.only(top: 8.0),
              child: Text(
                '"${node.lastNarrativeFragment}"',
                style: const TextStyle(
                  color: AppColors.inceptionBlue,
                  fontSize: 10,
                  fontStyle: FontStyle.italic,
                  fontFamily: 'JetBrainsMono',
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
        ],
      ),
    );
  }
}
