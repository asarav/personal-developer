import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/user_profile.dart';
import '../services/database_service.dart';
import '../utils/helpers.dart';
import 'service_providers.dart';

// Current user profile provider
final userProfileProvider = StateNotifierProvider<UserProfileNotifier, AsyncValue<UserProfile?>>((ref) {
  final dbFuture = ref.watch(databaseProvider.future);
  return UserProfileNotifier(dbFuture);
});

class UserProfileNotifier extends StateNotifier<AsyncValue<UserProfile?>> {
  final Future<DatabaseService> dbFuture;

  UserProfileNotifier(this.dbFuture) : super(const AsyncValue.loading()) {
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    try {
      final db = await dbFuture;
      final profile = await db.getUserProfile();
      state = AsyncValue.data(profile);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> updateProfile(UserProfile profile) async {
    try {
      state = const AsyncValue.loading();
      final db = await dbFuture;
      await db.saveUserProfile(profile);
      state = AsyncValue.data(profile);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> createProfileIfNeeded() async {
    try {
      final hasProfile = state.maybeWhen(
        data: (p) => p != null,
        orElse: () => false,
      );
      if (!hasProfile) {
        final profile = UserProfile(
          id: generateId(),
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        );
        await updateProfile(profile);
      }
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }
}
