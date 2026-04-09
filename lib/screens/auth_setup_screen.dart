import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/service_providers.dart';
import '../services/gemini_service.dart';
import '../utils/themes.dart';
import '../widgets/neural_link_background.dart';

class AuthSetupScreen extends ConsumerStatefulWidget {
  const AuthSetupScreen({super.key});

  @override
  ConsumerState<AuthSetupScreen> createState() => _AuthSetupScreenState();
}

class _AuthSetupScreenState extends ConsumerState<AuthSetupScreen> {
  final _apiKeyController = TextEditingController();
  bool _obscureText = true;
  bool _isValidating = false;
  String? _errorMessage;

  @override
  void dispose() {
    _apiKeyController.dispose();
    super.dispose();
  }

  Future<void> _validateAndSaveApiKey() async {
    final apiKey = _apiKeyController.text.trim();
    
    if (apiKey.isEmpty) {
      setState(() {
        _errorMessage = 'API key cannot be empty';
      });
      return;
    }

    // Basic validation of API key format
    if (!apiKey.startsWith('AIza')) {
      setState(() {
        _errorMessage = 'API key should start with "AIza"';
      });
      return;
    }

    if (apiKey.length < 35) {
      setState(() {
        _errorMessage = 'API key appears to be too short';
      });
      return;
    }

    setState(() {
      _isValidating = true;
      _errorMessage = null;
    });

    try {
      final gemini = GeminiService(apiKey: apiKey);
      final isValid = await gemini.validateApiKey();

      if (!isValid) {
        setState(() {
          _errorMessage = 'API key validation failed. Please ensure:\n'
              '• You copied the API key correctly from https://ai.google.dev\n'
              '• The API key starts with "AIza"\n'
              '• You have an active internet connection\n'
              '• Try regenerating the API key if issues persist';
          _isValidating = false;
        });
        return;
      }

      // Save API key to secure storage
      final storage = ref.read(secureStorageProvider);
      await storage.saveApiKey(apiKey);

      // Invalidate gemini provider to force refresh with new key
      ref.invalidate(geminiServiceProvider);

      if (!mounted) return;

      // Navigate to blueprint setup
      Navigator.of(context).pushReplacementNamed('/blueprint-setup');
    } catch (e) {
      setState(() {
        _errorMessage = 'Error validating API key: $e';
        _isValidating = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.darkBg,
      body: NeuralLinkBackground(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.vpn_key,
                  color: AppColors.inceptionBlue,
                  size: 48,
                ),
                const SizedBox(height: 24),
                const Text(
                  'ARCHITECT INITIALIZATION',
                  style: TextStyle(
                    color: AppColors.inceptionBlue,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    fontFamily: 'JetBrainsMono',
                    letterSpacing: 1.5,
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Enter your Gemini API key to establish the neural link.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 13,
                    fontFamily: 'JetBrainsMono',
                  ),
                ),
                const SizedBox(height: 32),
                TextField(
                  controller: _apiKeyController,
                  obscureText: _obscureText,
                  decoration: InputDecoration(
                    hintText: 'Paste your Gemini API key here',
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscureText ? Icons.visibility_off : Icons.visibility,
                        color: AppColors.inceptionBlue,
                      ),
                      onPressed: () {
                        setState(() {
                          _obscureText = !_obscureText;
                        });
                      },
                    ),
                  ),
                  style: const TextStyle(
                    color: AppColors.textLight,
                    fontFamily: 'JetBrainsMono',
                  ),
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
                      textAlign: TextAlign.center,
                    ),
                  ),
                const SizedBox(height: 32),
                ElevatedButton(
                  onPressed: _isValidating ? null : _validateAndSaveApiKey,
                  child: _isValidating
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                          ),
                        )
                      : const Text('ESTABLISH LINK'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
