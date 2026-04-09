import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/sync_session.dart';
import '../services/database_service.dart';
import '../utils/helpers.dart';
import 'service_providers.dart';

// Current sync session provider
final currentSyncSessionProvider =
    StateNotifierProvider<CurrentSyncSessionNotifier, AsyncValue<SyncSession?>>((ref) {
  final dbFuture = ref.watch(databaseProvider.future);
  return CurrentSyncSessionNotifier(dbFuture);
});

// Sync history provider
final syncHistoryProvider =
    StateNotifierProvider<SyncHistoryNotifier, AsyncValue<List<SyncSession>>>((ref) {
  final dbFuture = ref.watch(databaseProvider.future);
  return SyncHistoryNotifier(dbFuture);
});

class CurrentSyncSessionNotifier extends StateNotifier<AsyncValue<SyncSession?>> {
  final Future<DatabaseService> dbFuture;

  CurrentSyncSessionNotifier(this.dbFuture) : super(const AsyncValue.loading()) {
    _loadTodaySession();
  }

  Future<void> _loadTodaySession() async {
    try {
      final db = await dbFuture;
      final session = await db.getTodaysSyncSession();
      state = AsyncValue.data(session);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> createNewSession() async {
    try {
      final db = await dbFuture;
      final session = SyncSession(
        id: generateId(),
        createdAt: DateTime.now(),
      );
      await db.saveSyncSession(session);
      state = AsyncValue.data(session);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> addMessage(String role, String content) async {
    try {
      var currentSession = state.maybeWhen(
        data: (s) => s,
        orElse: () => null,
      );
      if (currentSession == null) {
        await createNewSession();
        currentSession = state.maybeWhen(
          data: (s) => s,
          orElse: () => null,
        );
      }

      if (currentSession != null) {
        final message = SyncMessage(
          role: role,
          content: content,
          timestamp: DateTime.now(),
        );
        final updatedSession = currentSession.copyWith(
          messages: [...currentSession.messages, message],
        );
        final db = await dbFuture;
        await db.saveSyncSession(updatedSession);
        state = AsyncValue.data(updatedSession);
      }
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> addNodeUpdates(List<NodeUpdate> updates) async {
    try {
      final currentSession = state.maybeWhen(
        data: (s) => s,
        orElse: () => null,
      );
      if (currentSession != null) {
        final updatedSession = currentSession.copyWith(
          nodeUpdates: [...currentSession.nodeUpdates, ...updates],
        );
        final db = await dbFuture;
        await db.saveSyncSession(updatedSession);
        state = AsyncValue.data(updatedSession);
      }
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> ensureSessionExists() async {
    try {
      final current = state.maybeWhen(
        data: (s) => s,
        orElse: () => null,
      );
      if (current == null) {
        await createNewSession();
      }
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }
}

class SyncHistoryNotifier extends StateNotifier<AsyncValue<List<SyncSession>>> {
  final Future<DatabaseService> dbFuture;

  SyncHistoryNotifier(this.dbFuture) : super(const AsyncValue.loading()) {
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    try {
      final db = await dbFuture;
      final sessions = await db.getSyncSessions();
      state = AsyncValue.data(sessions);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> refreshHistory() async {
    await _loadHistory();
  }
}
