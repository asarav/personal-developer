import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/user_provider.dart';
import '../providers/service_providers.dart';
import '../utils/themes.dart';
import '../widgets/neural_link_background.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  bool _windowsAutoLaunch = false;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final userAsync = ref.read(userProfileProvider);
    userAsync.whenData((profile) {
      if (profile != null) {
        setState(() {
          _windowsAutoLaunch = profile.windowsAutoLaunch;
        });
      }
    });
  }

  Future<void> _toggleAutoLaunch(bool value) async {
    setState(() {
      _isLoading = true;
    });

    try {
      final userAsync = ref.read(userProfileProvider);
      userAsync.whenData((profile) {
        if (profile != null) {
          final updated = profile.copyWith(
            windowsAutoLaunch: value,
            updatedAt: DateTime.now(),
          );
          ref.read(userProfileProvider.notifier).updateProfile(updated);
          setState(() {
            _windowsAutoLaunch = value;
          });
        }
      });
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _resetApiKey() async {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.darkBlue,
        title: const Text(
          'RESET API KEY',
          style: TextStyle(
            color: AppColors.inceptionBlue,
            fontFamily: 'JetBrainsMono',
          ),
        ),
        content: const Text(
          'This will clear your API key. You will need to re-enter it on next launch.',
          style: TextStyle(
            color: AppColors.textLight,
            fontFamily: 'JetBrainsMono',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('CANCEL'),
          ),
          ElevatedButton(
            onPressed: () {
              ref.read(secureStorageProvider).deleteApiKey();
              Navigator.pop(context);
              Navigator.pushReplacementNamed(context, '/auth');
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFFF0000),
            ),
            child: const Text('RESET'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.darkBg,
      appBar: AppBar(
        backgroundColor: AppColors.darkBg,
        elevation: 0,
        title: const Text(
          'SYSTEM SETTINGS',
          style: TextStyle(
            color: AppColors.inceptionBlue,
            fontFamily: 'JetBrainsMono',
            letterSpacing: 1.0,
          ),
        ),
      ),
      body: NeuralLinkBackground(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const Text(
              'PLATFORM',
              style: TextStyle(
                color: AppColors.terminalGreen,
                fontSize: 12,
                fontWeight: FontWeight.bold,
                fontFamily: 'JetBrainsMono',
                letterSpacing: 1.0,
              ),
            ),
            const SizedBox(height: 12),
            Container(
              decoration: BoxDecoration(
                border: Border.all(color: AppColors.inceptionBlue),
                borderRadius: BorderRadius.circular(4),
                color: AppColors.darkBlue,
              ),
              padding: const EdgeInsets.all(12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Auto-Launch on Startup',
                    style: TextStyle(
                      color: AppColors.textLight,
                      fontFamily: 'JetBrainsMono',
                    ),
                  ),
                  Switch(
                    value: _windowsAutoLaunch,
                    activeThumbColor: AppColors.terminalGreen,
                    onChanged: _isLoading ? null : _toggleAutoLaunch,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),
            const Text(
              'API & SECURITY',
              style: TextStyle(
                color: AppColors.terminalGreen,
                fontSize: 12,
                fontWeight: FontWeight.bold,
                fontFamily: 'JetBrainsMono',
                letterSpacing: 1.0,
              ),
            ),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: _resetApiKey,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFFF0000),
              ),
              child: const Text('RESET API KEY'),
            ),
            const SizedBox(height: 32),
            const Text(
              'INFO',
              style: TextStyle(
                color: AppColors.terminalGreen,
                fontSize: 12,
                fontWeight: FontWeight.bold,
                fontFamily: 'JetBrainsMono',
                letterSpacing: 1.0,
              ),
            ),
            const SizedBox(height: 12),
            Container(
              decoration: BoxDecoration(
                border: Border.all(color: AppColors.inceptionBlue),
                borderRadius: BorderRadius.circular(4),
                color: AppColors.darkBlue,
              ),
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: const [
                  Text(
                    'Neural Link Architect v1.0.0',
                    style: TextStyle(
                      color: AppColors.inceptionBlue,
                      fontWeight: FontWeight.bold,
                      fontFamily: 'JetBrainsMono',
                    ),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'A Netrunner Handler & Inception Architect hybrid optimizing your life simulation.',
                    style: TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 12,
                      fontFamily: 'JetBrainsMono',
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
