import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/database_service.dart';
import '../services/secure_storage_service.dart';
import '../services/gemini_service.dart';
import '../services/planning_service.dart';

// Database provider (singleton)
final databaseProvider = FutureProvider<DatabaseService>((ref) async {
  final db = DatabaseService();
  await db.initializeDatabase();
  return db;
});

// Secure storage provider (singleton)
final secureStorageProvider = Provider<SecureStorageService>((ref) {
  return SecureStorageService();
});

// Planning service provider (for constraint-aware task generation)
final planningServiceProvider = Provider<PlanningService>((ref) {
  return PlanningService();
});

// Gemini service provider (depends on API key)
final geminiServiceProvider = FutureProvider<GeminiService>((ref) async {
  final storage = ref.watch(secureStorageProvider);
  final apiKey = await storage.getApiKey();
  
  if (apiKey == null || apiKey.isEmpty) {
    throw Exception('No API key configured');
  }
  
  return GeminiService(apiKey: apiKey);
});
