import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/user_provider.dart';
import '../providers/service_providers.dart';
import '../utils/themes.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 1000),
      vsync: this,
    );

    _fadeAnimation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeIn),
    );

    _animationController.forward();
    _initializeApp();
  }

  Future<void> _initializeApp() async {
    await Future.delayed(const Duration(seconds: 2));
    
    if (!mounted) return;

    final userNotifier = ref.read(userProfileProvider.notifier);
    await userNotifier.createProfileIfNeeded();

    if (!mounted) return;

    // Check if API key exists
    final storage = ref.read(secureStorageProvider);
    final hasApiKey = await storage.hasApiKey();

    if (!mounted) return;

    if (hasApiKey) {
      // API key exists, go to chat (primary interface)
      Navigator.of(context).pushReplacementNamed('/sync');
    } else {
      // No API key, go to auth setup
      Navigator.of(context).pushReplacementNamed('/auth');
    }
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.darkBg,
      body: Center(
        child: FadeTransition(
          opacity: _fadeAnimation,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                'INITIALIZING',
                style: const TextStyle(
                  color: AppColors.terminalGreen,
                  fontSize: 20,
                  fontFamily: 'JetBrainsMono',
                  fontWeight: FontWeight.bold,
                  letterSpacing: 2.0,
                ),
              ),
              SizedBox(height: 12),
              Text(
                'NEURAL LINK...',
                style: TextStyle(
                  color: AppColors.terminalGreen,
                  fontSize: 28,
                  fontFamily: 'JetBrainsMono',
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.5,
                ),
              ),
              SizedBox(height: 40),
              SizedBox(
                width: 40,
                height: 40,
                child: CircularProgressIndicator(
                  valueColor:
                      AlwaysStoppedAnimation<Color>(AppColors.inceptionBlue),
                  strokeWidth: 2,
                ),
              ),
              SizedBox(height: 20),
              Text(
                'Initializing Architect protocols...',
                style: TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 12,
                  fontFamily: 'JetBrainsMono',
                  fontStyle: FontStyle.italic,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
