import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/sync_provider.dart';
import '../utils/themes.dart';
import '../utils/helpers.dart';
import '../widgets/neural_link_background.dart';

class SyncHistoryScreen extends ConsumerWidget {
  const SyncHistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final historyAsync = ref.watch(syncHistoryProvider);

    return Scaffold(
      backgroundColor: AppColors.darkBg,
      appBar: AppBar(
        backgroundColor: AppColors.darkBg,
        elevation: 0,
        title: const Text(
          'SYNC ARCHIVE',
          style: TextStyle(
            color: AppColors.inceptionBlue,
            fontFamily: 'JetBrainsMono',
            letterSpacing: 1.0,
          ),
        ),
      ),
      body: NeuralLinkBackground(
        child: historyAsync.when(
          data: (sessions) {
            if (sessions.isEmpty) {
              return const Center(
                child: Text(
                  'No sync sessions recorded',
                  style: TextStyle(
                    color: AppColors.textMuted,
                    fontFamily: 'JetBrainsMono',
                  ),
                ),
              );
            }
            return ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: sessions.length,
              itemBuilder: (context, index) {
                final session = sessions[index];
                return Padding(
                  padding: const EdgeInsets.only(bottom: 16.0),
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
                        Text(
                          'Session: ${formatDate(session.createdAt)}',
                          style: const TextStyle(
                            color: AppColors.inceptionBlue,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            fontFamily: 'JetBrainsMono',
                          ),
                        ),
                        if (session.nodeUpdates.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 8.0),
                            child: Text(
                              'Updates: ${session.nodeUpdates.length} nodes',
                              style: const TextStyle(
                                color: AppColors.terminalGreen,
                                fontSize: 11,
                                fontFamily: 'JetBrainsMono',
                              ),
                            ),
                          ),
                        const Divider(color: AppColors.darkGrey),
                        ...session.messages.take(3).map(
                          (msg) => Padding(
                            padding: const EdgeInsets.only(bottom: 6.0),
                            child: Text(
                              '${msg.role}: ${msg.content.substring(0, (msg.content.length > 80 ? 80 : msg.content.length))}${msg.content.length > 80 ? '...' : ''}',
                              style: TextStyle(
                                color: msg.role == 'user'
                                    ? AppColors.inceptionBlue
                                    : AppColors.textMuted,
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
              },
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
