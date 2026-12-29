import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../domain/models.dart';
import '../domain/plan_engine.dart';

class KidsFitStore {
  KidsFitStore._(this.db);

  final Database db;

  static Future<KidsFitStore> open({
    String? path,
    DatabaseFactory? factory,
  }) async {
    final effectiveFactory = factory ?? databaseFactory;
    final dbPath =
        path ?? p.join(await effectiveFactory.getDatabasesPath(), 'kidsfit.db');
    final db = await effectiveFactory.openDatabase(
      dbPath,
      options: OpenDatabaseOptions(
        version: 1,
        onConfigure: (database) async {
          await database.execute('PRAGMA foreign_keys = ON');
        },
        onCreate: (database, version) async => _createSchema(database),
      ),
    );
    return KidsFitStore._(db);
  }

  static Future<void> _createSchema(Database db) async {
    await db.execute('''
      CREATE TABLE children (
        id TEXT PRIMARY KEY,
        nickname TEXT NOT NULL,
        avatar TEXT NOT NULL,
        birth_year INTEGER NOT NULL,
        birth_month INTEGER NOT NULL,
        created_at TEXT NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE settings (
        child_id TEXT PRIMARY KEY REFERENCES children(id) ON DELETE CASCADE,
        daily_minutes INTEGER NOT NULL,
        max_activities INTEGER NOT NULL,
        allow_jump INTEGER NOT NULL,
        seat_only INTEGER NOT NULL,
        needs_support INTEGER NOT NULL,
        quiet_mode INTEGER NOT NULL,
        small_space INTEGER NOT NULL,
        rest_enabled INTEGER NOT NULL,
        rest_every_minutes INTEGER,
        outdoor_goal_minutes INTEGER,
        insights_enabled INTEGER NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE consents (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        child_id TEXT NOT NULL REFERENCES children(id) ON DELETE CASCADE,
        version TEXT NOT NULL,
        accepted_at TEXT NOT NULL,
        withdrawn_at TEXT
      )
    ''');
    await db.execute('''
      CREATE TABLE sessions (
        id TEXT PRIMARY KEY,
        child_id TEXT NOT NULL REFERENCES children(id) ON DELETE CASCADE,
        activity_id TEXT NOT NULL,
        started_at TEXT NOT NULL,
        ended_at TEXT,
        local_day TEXT NOT NULL,
        duration_seconds INTEGER NOT NULL,
        level TEXT NOT NULL,
        cue_mode TEXT NOT NULL,
        with_family INTEGER NOT NULL,
        selected_by_child INTEGER NOT NULL,
        completed INTEGER NOT NULL,
        mood TEXT,
        step_index INTEGER NOT NULL,
        paused INTEGER NOT NULL
      )
    ''');
    await db.execute(
      'CREATE INDEX idx_sessions_child_day ON sessions(child_id, local_day)',
    );
    await db.execute('''
      CREATE TABLE plan_skips (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        child_id TEXT NOT NULL REFERENCES children(id) ON DELETE CASCADE,
        plan_date TEXT NOT NULL,
        activity_id TEXT,
        created_at TEXT NOT NULL,
        UNIQUE(child_id, plan_date, activity_id)
      )
    ''');
    await db.execute('''
      CREATE TABLE daily_plans (
        child_id TEXT NOT NULL REFERENCES children(id) ON DELETE CASCADE,
        plan_date TEXT NOT NULL,
        rule_version TEXT NOT NULL,
        activity_ids TEXT NOT NULL,
        generated_at TEXT NOT NULL,
        PRIMARY KEY (child_id, plan_date)
      )
    ''');
    await db.execute('''
      CREATE TABLE outdoor_logs (
        id TEXT PRIMARY KEY,
        child_id TEXT NOT NULL REFERENCES children(id) ON DELETE CASCADE,
        occurred_on TEXT NOT NULL,
        minutes INTEGER NOT NULL,
        scene TEXT NOT NULL,
        note TEXT NOT NULL,
        created_at TEXT NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE visits (
        id TEXT PRIMARY KEY,
        child_id TEXT NOT NULL REFERENCES children(id) ON DELETE CASCADE,
        visit_date TEXT NOT NULL,
        institution TEXT NOT NULL,
        clinician TEXT NOT NULL,
        source_type TEXT NOT NULL,
        summary TEXT NOT NULL,
        reviewed INTEGER NOT NULL,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE visit_attachments (
        id TEXT PRIMARY KEY,
        visit_id TEXT NOT NULL REFERENCES visits(id) ON DELETE CASCADE,
        file_name TEXT NOT NULL,
        original_name TEXT NOT NULL,
        sha256 TEXT NOT NULL,
        created_at TEXT NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE meta (
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL
      )
    ''');
  }

  Future<void> close() => db.close();

  Future<String?> readMeta(String key) async {
    final rows = await db.query(
      'meta',
      columns: ['value'],
      where: 'key = ?',
      whereArgs: [key],
      limit: 1,
    );
    return rows.isEmpty ? null : rows.first['value'] as String?;
  }

  Future<void> writeMeta(String key, String value) => db.insert('meta', {
    'key': key,
    'value': value,
  }, conflictAlgorithm: ConflictAlgorithm.replace);

  Future<void> deleteMeta(String key) =>
      db.delete('meta', where: 'key = ?', whereArgs: [key]);

  Future<Map<String, Object?>> exportFamilyData() async {
    return {
      'children': await db.query('children', orderBy: 'created_at ASC'),
      'settings': await db.query('settings', orderBy: 'child_id ASC'),
      'consents': await db.query('consents', orderBy: 'id ASC'),
      'sessions': await db.query('sessions', orderBy: 'started_at ASC, id ASC'),
      'plan_skips': await db.query('plan_skips', orderBy: 'id ASC'),
      'daily_plans': await db.query(
        'daily_plans',
        orderBy: 'child_id ASC, plan_date ASC',
      ),
      'outdoor_logs': await db.query(
        'outdoor_logs',
        orderBy: 'created_at ASC, id ASC',
      ),
      'visits': await db.query('visits', orderBy: 'created_at ASC, id ASC'),
      'visit_attachments': await db.query(
        'visit_attachments',
        orderBy: 'created_at ASC, id ASC',
      ),
    };
  }

  Future<void> replaceFamilyData(Map<String, Object?> data) async {
    Future<List<Map<String, Object?>>> rowsFor(String table) async {
      final raw = data[table];
      if (raw is! List) throw FormatException('备份缺少数据表 $table。');
      final result = <Map<String, Object?>>[];
      for (final item in raw) {
        if (item is! Map) throw FormatException('备份表 $table 数据格式错误。');
        result.add(item.map((key, value) => MapEntry(key.toString(), value)));
      }
      return result;
    }

    final tables = <String>[
      'children',
      'settings',
      'consents',
      'sessions',
      'plan_skips',
      'daily_plans',
      'outdoor_logs',
      'visits',
      'visit_attachments',
    ];
    final prepared = <String, List<Map<String, Object?>>>{};
    for (final table in tables) {
      prepared[table] = await rowsFor(table);
    }
    await db.transaction((txn) async {
      // ON DELETE CASCADE clears every child-owned table; start clean before
      // inserting the backup in dependency order.
      await txn.delete('children');
      for (final table in tables) {
        for (final row in prepared[table]!) {
          await txn.insert(table, row);
        }
      }
    });
  }

  Future<void> deleteAllChildren() => db.delete('children');

  Future<List<ChildProfile>> children() async {
    final rows = await db.query('children', orderBy: 'created_at ASC');
    return rows.map(ChildProfile.fromMap).toList(growable: false);
  }

  Future<void> saveChild(ChildProfile child, ChildSettings settings) async {
    await db.transaction((txn) async {
      await txn.insert(
        'children',
        child.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      await txn.insert(
        'settings',
        settings.normalized().toMap(child.id),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    });
  }

  Future<ConsentRecord> createChildWithConsent(
    ChildProfile child,
    ChildSettings settings,
    ConsentRecord consent,
  ) async {
    late int consentId;
    await db.transaction((txn) async {
      await txn.insert('children', child.toMap());
      await txn.insert('settings', settings.normalized().toMap(child.id));
      consentId = await txn.insert('consents', consent.toMap());
    });
    return ConsentRecord(
      id: consentId,
      childId: consent.childId,
      version: consent.version,
      acceptedAt: consent.acceptedAt,
      withdrawnAt: consent.withdrawnAt,
    );
  }

  Future<void> saveChildProfile(ChildProfile child) => db.insert(
    'children',
    child.toMap(),
    conflictAlgorithm: ConflictAlgorithm.replace,
  );

  Future<void> deleteChild(String childId) =>
      db.delete('children', where: 'id = ?', whereArgs: [childId]);

  Future<ChildSettings?> settingsFor(String childId) async {
    final rows = await db.query(
      'settings',
      where: 'child_id = ?',
      whereArgs: [childId],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return ChildSettings.fromMap(rows.first);
  }

  Future<void> saveSettings(String childId, ChildSettings settings) async {
    await db.insert(
      'settings',
      settings.normalized().toMap(childId),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<ConsentRecord>> consentsFor(String childId) async {
    final rows = await db.query(
      'consents',
      where: 'child_id = ?',
      whereArgs: [childId],
      orderBy: 'accepted_at DESC',
    );
    return rows.map(ConsentRecord.fromMap).toList(growable: false);
  }

  Future<ConsentRecord?> activeConsent(String childId) async {
    final rows = await db.query(
      'consents',
      where: 'child_id = ? AND withdrawn_at IS NULL',
      whereArgs: [childId],
      orderBy: 'accepted_at DESC',
      limit: 1,
    );
    return rows.isEmpty ? null : ConsentRecord.fromMap(rows.first);
  }

  Future<ConsentRecord> addConsent(ConsentRecord consent) async {
    final id = await db.insert('consents', consent.toMap());
    return ConsentRecord(
      id: id,
      childId: consent.childId,
      version: consent.version,
      acceptedAt: consent.acceptedAt,
      withdrawnAt: consent.withdrawnAt,
    );
  }

  Future<void> withdrawConsent(int id, DateTime at) async {
    // 撤回记录和界面的撤回状态保留；原始会话不被删除，便于审计和申诉。
    await db.update(
      'consents',
      {'withdrawn_at': timeStamp(at)},
      where: 'id = ? AND withdrawn_at IS NULL',
      whereArgs: [id],
    );
  }

  Future<SessionRecord?> activeSessionFor(String childId) async {
    final rows = await db.query(
      'sessions',
      where: 'child_id = ? AND ended_at IS NULL',
      whereArgs: [childId],
      orderBy: 'started_at DESC',
      limit: 1,
    );
    return rows.isEmpty ? null : SessionRecord.fromMap(rows.first);
  }

  Future<void> abandonOtherActiveSessions(
    String childId, {
    String? keepId,
  }) async {
    var where = 'child_id = ? AND ended_at IS NULL';
    final args = <Object?>[timeStamp(DateTime.now())];
    args.add(childId);
    if (keepId != null) {
      where = '$where AND id != ?';
      args.add(keepId);
    }
    await db.update(
      'sessions',
      {'ended_at': args.first, 'paused': 1},
      where: where,
      whereArgs: args.sublist(1),
    );
  }

  Future<void> saveSession(SessionRecord session) => db.insert(
    'sessions',
    session.toMap(),
    conflictAlgorithm: ConflictAlgorithm.replace,
  );

  Future<void> deleteSession(String id) =>
      db.delete('sessions', where: 'id = ?', whereArgs: [id]);

  Future<List<SessionRecord>> sessionsFor(
    String childId, {
    String? localDay,
  }) async {
    final rows = await db.query(
      'sessions',
      where: localDay == null
          ? 'child_id = ?'
          : 'child_id = ? AND local_day = ?',
      whereArgs: localDay == null ? [childId] : [childId, localDay],
      orderBy: 'started_at ASC',
    );
    return rows.map(SessionRecord.fromMap).toList(growable: false);
  }

  Future<void> addPlanSkip(PlanSkip skip) => db.insert(
    'plan_skips',
    skip.toMap(),
    conflictAlgorithm: ConflictAlgorithm.ignore,
  );

  Future<List<PlanSkip>> planSkipsFor(String childId, String planDate) async {
    final rows = await db.query(
      'plan_skips',
      where: 'child_id = ? AND plan_date = ?',
      whereArgs: [childId, planDate],
      orderBy: 'created_at ASC',
    );
    return rows.map(PlanSkip.fromMap).toList(growable: false);
  }

  Future<void> clearDaySkip(String childId, String planDate) async {
    await db.delete(
      'plan_skips',
      where: 'child_id = ? AND plan_date = ? AND activity_id IS NULL',
      whereArgs: [childId, planDate],
    );
    await clearPlanForDate(childId, planDate);
  }

  Future<DailyPlanRecord?> dailyPlanFor(String childId, String planDate) async {
    final rows = await db.query(
      'daily_plans',
      where: 'child_id = ? AND plan_date = ? AND rule_version = ?',
      whereArgs: [childId, planDate, planRuleVersion],
      limit: 1,
    );
    return rows.isEmpty ? null : DailyPlanRecord.fromMap(rows.first);
  }

  Future<void> saveDailyPlan(DailyPlanRecord plan) => db.insert(
    'daily_plans',
    plan.toMap(),
    conflictAlgorithm: ConflictAlgorithm.replace,
  );

  Future<void> clearPlanForDate(String childId, String planDate) => db.delete(
    'daily_plans',
    where: 'child_id = ? AND plan_date = ?',
    whereArgs: [childId, planDate],
  );

  Future<void> clearAllPlansForChild(String childId) =>
      db.delete('daily_plans', where: 'child_id = ?', whereArgs: [childId]);

  Future<void> addOutdoorLog(OutdoorLog log) => db.insert(
    'outdoor_logs',
    log.toMap(),
    conflictAlgorithm: ConflictAlgorithm.replace,
  );

  Future<List<OutdoorLog>> outdoorLogsFor(String childId) async {
    final rows = await db.query(
      'outdoor_logs',
      where: 'child_id = ?',
      whereArgs: [childId],
      orderBy: 'occurred_on DESC, created_at DESC',
    );
    return rows.map(OutdoorLog.fromMap).toList(growable: false);
  }

  Future<void> deleteOutdoorLog(String id) =>
      db.delete('outdoor_logs', where: 'id = ?', whereArgs: [id]);

  Future<void> saveVisit(VisitRecord visit) => db.insert(
    'visits',
    visit.toMap(),
    conflictAlgorithm: ConflictAlgorithm.replace,
  );

  Future<void> deleteVisit(String id) =>
      db.delete('visits', where: 'id = ?', whereArgs: [id]);

  Future<List<VisitRecord>> visitsFor(String childId) async {
    final rows = await db.query(
      'visits',
      where: 'child_id = ?',
      whereArgs: [childId],
      orderBy: 'visit_date DESC, created_at DESC',
    );
    return rows.map(VisitRecord.fromMap).toList(growable: false);
  }

  Future<void> saveAttachment(VisitAttachment attachment) => db.insert(
    'visit_attachments',
    attachment.toMap(),
    conflictAlgorithm: ConflictAlgorithm.replace,
  );

  Future<List<VisitAttachment>> attachmentsForVisit(String visitId) async {
    final rows = await db.query(
      'visit_attachments',
      where: 'visit_id = ?',
      whereArgs: [visitId],
      orderBy: 'created_at ASC',
    );
    return rows.map(VisitAttachment.fromMap).toList(growable: false);
  }

  Future<void> deleteAttachmentRow(String id) =>
      db.delete('visit_attachments', where: 'id = ?', whereArgs: [id]);
}
