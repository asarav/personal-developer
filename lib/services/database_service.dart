import 'dart:convert';
import 'package:sqflite/sqflite.dart' as sqflite;
import 'package:path/path.dart';
import '../models/user_profile.dart';
import '../models/goal.dart';
import '../models/daily_task.dart';
import '../models/neural_node.dart';
import '../models/sync_session.dart';

class DatabaseService {
  static final DatabaseService _instance = DatabaseService._internal();
  static late sqflite.Database _db;
  static const String _dbName = 'personal_dev.db';
  static const int _dbVersion = 2;

  DatabaseService._internal();

  factory DatabaseService() {
    return _instance;
  }

  Future<void> initializeDatabase() async {
    final dbPath = await sqflite.getDatabasesPath();
    final path = join(dbPath, _dbName);

    _db = await sqflite.openDatabase(
      path,
      version: _dbVersion,
      onCreate: _createTables,
      onUpgrade: _upgradeTables,
    );
  }

  Future<void> _createTables(sqflite.Database db, int version) async {
    // User Profile table
    await db.execute('''
      CREATE TABLE user_profile (
        id TEXT PRIMARY KEY,
        blueprint_summary TEXT,
        windows_auto_launch INTEGER DEFAULT 0,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');

    // Goals table
    await db.execute('''
      CREATE TABLE goals (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        description TEXT NOT NULL,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        active INTEGER DEFAULT 1
      )
    ''');

    // Daily Tasks table
    await db.execute('''
      CREATE TABLE daily_tasks (
        id TEXT PRIMARY KEY,
        goal_id TEXT NOT NULL,
        task_text TEXT NOT NULL,
        status TEXT DEFAULT 'pending',
        created_at TEXT NOT NULL,
        completed_at TEXT,
        ai_generated INTEGER DEFAULT 1,
        priority INTEGER DEFAULT 3,
        linked_node_name TEXT,
        estimated_minutes REAL DEFAULT 30.0,
        target_date TEXT,
        FOREIGN KEY (goal_id) REFERENCES goals(id)
      )
    ''');

    // Neural Nodes table
    await db.execute('''
      CREATE TABLE neural_nodes (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL UNIQUE,
        level INTEGER DEFAULT 1,
        xp INTEGER DEFAULT 0,
        xp_required INTEGER DEFAULT 100,
        last_update TEXT NOT NULL,
        last_narrative_fragment TEXT,
        narrative_history TEXT DEFAULT '[]'
      )
    ''');

    // Sync Sessions table
    await db.execute('''
      CREATE TABLE sync_sessions (
        id TEXT PRIMARY KEY,
        created_at TEXT NOT NULL,
        messages TEXT NOT NULL,
        node_updates TEXT NOT NULL,
        summary TEXT
      )
    ''');

    // Indexes for common queries
    await db.execute('CREATE INDEX idx_tasks_goal_id ON daily_tasks(goal_id)');
    await db.execute('CREATE INDEX idx_tasks_created_at ON daily_tasks(created_at)');
    await db.execute('CREATE INDEX idx_sync_created_at ON sync_sessions(created_at)');
  }

  Future<void> _upgradeTables(sqflite.Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute('ALTER TABLE daily_tasks ADD COLUMN target_date TEXT;');
    }
  }

  // User Profile operations
  Future<UserProfile?> getUserProfile() async {
    final maps = await _db.query('user_profile', limit: 1);
    if (maps.isEmpty) return null;
    
    final map = maps.first;
    return UserProfile(
      id: map['id'] as String,
      blueprintSummary: map['blueprint_summary'] as String?,
      windowsAutoLaunch: (map['windows_auto_launch'] as int?) == 1,
      createdAt: DateTime.parse(map['created_at'] as String),
      updatedAt: DateTime.parse(map['updated_at'] as String),
    );
  }

  Future<void> saveUserProfile(UserProfile profile) async {
    await _db.insert(
      'user_profile',
      {
        'id': profile.id,
        'blueprint_summary': profile.blueprintSummary,
        'windows_auto_launch': profile.windowsAutoLaunch ? 1 : 0,
        'created_at': profile.createdAt.toIso8601String(),
        'updated_at': profile.updatedAt.toIso8601String(),
      },
      conflictAlgorithm: sqflite.ConflictAlgorithm.replace,
    );
  }

  // Goal operations
  Future<List<Goal>> getGoals() async {
    final maps = await _db.query('goals', orderBy: 'created_at DESC');
    return maps.map((m) => Goal.fromJson({
      'id': m['id'],
      'name': m['name'],
      'description': m['description'],
      'createdAt': m['created_at'],
      'updatedAt': m['updated_at'],
      'active': (m['active'] as int?) == 1,
    })).toList();
  }

  Future<void> saveGoal(Goal goal) async {
    await _db.insert(
      'goals',
      {
        'id': goal.id,
        'name': goal.name,
        'description': goal.description,
        'created_at': goal.createdAt.toIso8601String(),
        'updated_at': goal.updatedAt.toIso8601String(),
        'active': goal.active ? 1 : 0,
      },
      conflictAlgorithm: sqflite.ConflictAlgorithm.replace,
    );
  }

  // Daily Task operations
  Future<List<DailyTask>> getTodaysTasks() async {
    final now = DateTime.now();
    return getTasksForDate(now);
  }

  Future<List<DailyTask>> getTasksForDate(DateTime date) async {
    final startOfDay = DateTime(date.year, date.month, date.day);
    final endOfDay = startOfDay.add(const Duration(days: 1));

    final maps = await _db.query(
      'daily_tasks',
      where: '''
        (target_date IS NOT NULL AND target_date >= ? AND target_date < ?)
        OR (target_date IS NULL AND created_at >= ? AND created_at < ?)
      ''',
      whereArgs: [
        startOfDay.toIso8601String(),
        endOfDay.toIso8601String(),
        startOfDay.toIso8601String(),
        endOfDay.toIso8601String(),
      ],
      orderBy: 'priority DESC, created_at ASC',
    );

    return maps.map((m) => DailyTask.fromJson({
      'id': m['id'],
      'goalId': m['goal_id'],
      'taskText': m['task_text'],
      'status': m['status'],
      'createdAt': m['created_at'],
      'completedAt': m['completed_at'],
      'aiGenerated': (m['ai_generated'] as int?) == 1,
      'priority': m['priority'],
      'linkedNodeName': m['linked_node_name'],
      'estimatedMinutes': (m['estimated_minutes'] as num?)?.toDouble() ?? 30.0,
      'targetDate': m['target_date'],
    })).toList();
  }

  Future<bool> hasAiGeneratedTasksForDate(DateTime date) async {
    final startOfDay = DateTime(date.year, date.month, date.day);
    final endOfDay = startOfDay.add(const Duration(days: 1));

    final maps = await _db.query(
      'daily_tasks',
      where: '''
        (target_date IS NOT NULL AND target_date >= ? AND target_date < ?)
        OR (target_date IS NULL AND created_at >= ? AND created_at < ?)
      ''',
      whereArgs: [
        startOfDay.toIso8601String(),
        endOfDay.toIso8601String(),
        startOfDay.toIso8601String(),
        endOfDay.toIso8601String(),
      ],
      limit: 1,
    );
    return maps.isNotEmpty;
  }

  /// Check if AI-generated tasks already exist for today
  Future<bool> hasAiGeneratedTasksForToday() async {
    return hasAiGeneratedTasksForDate(DateTime.now());
  }

  Future<List<DailyTask>> getTasksByGoal(String goalId) async {
    final maps = await _db.query(
      'daily_tasks',
      where: 'goal_id = ?',
      whereArgs: [goalId],
      orderBy: 'created_at DESC',
    );
    return maps.map((m) => DailyTask.fromJson({
      'id': m['id'],
      'goalId': m['goal_id'],
      'taskText': m['task_text'],
      'status': m['status'],
      'createdAt': m['created_at'],
      'completedAt': m['completed_at'],
      'aiGenerated': (m['ai_generated'] as int?) == 1,
      'priority': m['priority'],
      'linkedNodeName': m['linked_node_name'],
      'estimatedMinutes': (m['estimated_minutes'] as num?)?.toDouble() ?? 30.0,
      'targetDate': m['target_date'],
    })).toList();
  }

  Future<void> saveTask(DailyTask task) async {
    await _db.insert(
      'daily_tasks',
      {
        'id': task.id,
        'goal_id': task.goalId,
        'task_text': task.taskText,
        'status': task.status.toString().split('.').last,
        'created_at': task.createdAt.toIso8601String(),
        'completed_at': task.completedAt?.toIso8601String(),
        'ai_generated': task.aiGenerated ? 1 : 0,
        'priority': task.priority,
        'linked_node_name': task.linkedNodeName,
        'estimated_minutes': task.estimatedMinutes,
        'target_date': task.targetDate?.toIso8601String(),
      },
      conflictAlgorithm: sqflite.ConflictAlgorithm.replace,
    );
  }

  // Neural Node operations
  Future<List<NeuralNode>> getNeuralNodes() async {
    final maps = await _db.query('neural_nodes');
    return maps.map((m) => NeuralNode.fromJson({
      'id': m['id'],
      'name': m['name'],
      'level': m['level'],
      'xp': m['xp'],
      'xpRequired': m['xp_required'],
      'lastUpdate': m['last_update'],
      'lastNarrativeFragment': m['last_narrative_fragment'],
      'narrativeHistory': jsonDecode(m['narrative_history'] as String? ?? '[]'),
    })).toList();
  }

  Future<void> saveNeuralNode(NeuralNode node) async {
    await _db.insert(
      'neural_nodes',
      {
        'id': node.id,
        'name': node.name,
        'level': node.level,
        'xp': node.xp,
        'xp_required': node.xpRequired,
        'last_update': node.lastUpdate.toIso8601String(),
        'last_narrative_fragment': node.lastNarrativeFragment,
        'narrative_history': jsonEncode(node.narrativeHistory),
      },
      conflictAlgorithm: sqflite.ConflictAlgorithm.replace,
    );
  }

  // Sync Session operations
  Future<List<SyncSession>> getSyncSessions({int limit = 20}) async {
    final maps = await _db.query(
      'sync_sessions',
      orderBy: 'created_at DESC',
      limit: limit,
    );
    return maps.map((m) => SyncSession.fromJson({
      'id': m['id'],
      'createdAt': m['created_at'],
      'messages': jsonDecode(m['messages'] as String),
      'nodeUpdates': jsonDecode(m['node_updates'] as String),
      'summary': m['summary'],
    })).toList();
  }

  Future<SyncSession?> getTodaysSyncSession() async {
    final now = DateTime.now();
    final startOfDay = DateTime(now.year, now.month, now.day);
    final maps = await _db.query(
      'sync_sessions',
      where: 'created_at >= ?',
      whereArgs: [startOfDay.toIso8601String()],
      limit: 1,
    );
    
    if (maps.isEmpty) return null;
    final m = maps.first;
    return SyncSession.fromJson({
      'id': m['id'],
      'createdAt': m['created_at'],
      'messages': jsonDecode(m['messages'] as String),
      'nodeUpdates': jsonDecode(m['node_updates'] as String),
      'summary': m['summary'],
    });
  }

  Future<void> saveSyncSession(SyncSession session) async {
    await _db.insert(
      'sync_sessions',
      {
        'id': session.id,
        'created_at': session.createdAt.toIso8601String(),
        'messages': jsonEncode(
          session.messages.map((m) => m.toJson()).toList(),
        ),
        'node_updates': jsonEncode(
          session.nodeUpdates.map((u) => u.toJson()).toList(),
        ),
        'summary': session.summary,
      },
      conflictAlgorithm: sqflite.ConflictAlgorithm.replace,
    );
  }

  Future<void> close() async {
    await _db.close();
  }
}
