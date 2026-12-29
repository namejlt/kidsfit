import 'dart:convert';

enum AgeBand {
  age3to5('3-5', '3–5 岁'),
  age6to8('6-8', '6–8 岁'),
  age9to12('9-12', '9–12 岁');

  const AgeBand(this.id, this.label);
  final String id;
  final String label;

  static AgeBand fromId(String id) =>
      AgeBand.values.firstWhere((value) => value.id == id);
}

enum FmsDomain {
  movement('移动', '移动'),
  stability('稳定', '稳定'),
  control('操控', '操控');

  const FmsDomain(this.id, this.label);
  final String id;
  final String label;

  static FmsDomain fromId(String id) =>
      FmsDomain.values.firstWhere((value) => value.id == id);
}

enum SessionLevel {
  lower('lower', '降低一步'),
  base('base', '原版'),
  challenge('challenge', '挑战一步');

  const SessionLevel(this.id, this.label);
  final String id;
  final String label;

  static SessionLevel fromId(String id) =>
      SessionLevel.values.firstWhere((value) => value.id == id);
}

enum CueMode {
  listen('listen', '听口令'),
  demo('demo', '看示范');

  const CueMode(this.id, this.label);
  final String id;
  final String label;

  static CueMode fromId(String id) =>
      CueMode.values.firstWhere((value) => value.id == id);
}

enum Mood {
  happy('happy', '开心'),
  neutral('neutral', '一般'),
  notToday('not_today', '今天不想再玩'),
  skipped('skipped', '先不选');

  const Mood(this.id, this.label);
  final String id;
  final String label;

  static Mood? tryFromId(String? id) {
    if (id == null) return null;
    return Mood.values.where((value) => value.id == id).firstOrNull;
  }
}

String localDayOf(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-'
    '${date.month.toString().padLeft(2, '0')}-'
    '${date.day.toString().padLeft(2, '0')}';

DateTime? tryParseDate(Object? value) =>
    value is String ? DateTime.tryParse(value) : null;

String timeStamp(DateTime date) => date.toIso8601String();

int? ageInMonths({
  required int birthYear,
  required int birthMonth,
  required DateTime today,
}) {
  final months = (today.year - birthYear) * 12 + (today.month - birthMonth);
  return months < 0 ? null : months;
}

/// 3–5 岁为满 36 个月至未满 72 个月，边界按完整月份判断，不做四舍五入。
AgeBand? ageBandFor({
  required int birthYear,
  required int birthMonth,
  required DateTime today,
}) {
  final months = ageInMonths(
    birthYear: birthYear,
    birthMonth: birthMonth,
    today: today,
  );
  if (months == null) return null;
  if (months >= 36 && months < 72) return AgeBand.age3to5;
  if (months >= 72 && months < 108) return AgeBand.age6to8;
  if (months >= 108 && months < 156) return AgeBand.age9to12;
  return null;
}

String ageDisplay({
  required int birthYear,
  required int birthMonth,
  required DateTime today,
}) {
  final months = ageInMonths(
    birthYear: birthYear,
    birthMonth: birthMonth,
    today: today,
  );
  if (months == null) return '月份尚未到达';
  return '${months ~/ 12} 岁 ${months % 12} 个月';
}

class ChildProfile {
  const ChildProfile({
    required this.id,
    required this.nickname,
    required this.avatar,
    required this.birthYear,
    required this.birthMonth,
    required this.createdAt,
  });

  final String id;
  final String nickname;
  final String avatar;
  final int birthYear;
  final int birthMonth;
  final DateTime createdAt;

  AgeBand? ageBand(DateTime today) =>
      ageBandFor(birthYear: birthYear, birthMonth: birthMonth, today: today);

  bool isSupportedAge(DateTime today) => ageBand(today) != null;

  ChildProfile copyWith({
    String? nickname,
    String? avatar,
    int? birthYear,
    int? birthMonth,
  }) => ChildProfile(
    id: id,
    nickname: nickname ?? this.nickname,
    avatar: avatar ?? this.avatar,
    birthYear: birthYear ?? this.birthYear,
    birthMonth: birthMonth ?? this.birthMonth,
    createdAt: createdAt,
  );

  Map<String, Object?> toMap() => {
    'id': id,
    'nickname': nickname,
    'avatar': avatar,
    'birth_year': birthYear,
    'birth_month': birthMonth,
    'created_at': timeStamp(createdAt),
  };

  factory ChildProfile.fromMap(Map<String, Object?> map) => ChildProfile(
    id: map['id'] as String,
    nickname: map['nickname'] as String,
    avatar: map['avatar'] as String,
    birthYear: map['birth_year'] as int,
    birthMonth: map['birth_month'] as int,
    createdAt: DateTime.parse(map['created_at'] as String),
  );
}

class ChildSettings {
  const ChildSettings({
    required this.dailyMinutes,
    required this.maxActivities,
    required this.allowJump,
    required this.seatOnly,
    required this.needsSupport,
    required this.quietMode,
    required this.smallSpace,
    required this.restEnabled,
    required this.restEveryMinutes,
    required this.outdoorGoalMinutes,
    required this.insightsEnabled,
  });

  factory ChildSettings.defaults(AgeBand band) {
    final defaults = switch (band) {
      AgeBand.age3to5 => (minutes: 8, activities: 2),
      AgeBand.age6to8 => (minutes: 15, activities: 2),
      AgeBand.age9to12 => (minutes: 20, activities: 3),
    };
    return ChildSettings(
      dailyMinutes: defaults.minutes,
      maxActivities: defaults.activities,
      allowJump: true,
      seatOnly: false,
      needsSupport: false,
      quietMode: false,
      smallSpace: false,
      restEnabled: true,
      restEveryMinutes: 20,
      outdoorGoalMinutes: null,
      insightsEnabled: true,
    );
  }

  final int dailyMinutes;
  final int maxActivities;
  final bool allowJump;
  final bool seatOnly;
  final bool needsSupport;
  final bool quietMode;
  final bool smallSpace;
  final bool restEnabled;
  final int? restEveryMinutes;
  final int? outdoorGoalMinutes;
  final bool insightsEnabled;

  ChildSettings normalized() => copyWith(
    dailyMinutes: dailyMinutes.clamp(5, 30),
    maxActivities: maxActivities.clamp(1, 3),
    restEveryMinutes: restEveryMinutes == null
        ? null
        : restEveryMinutes == 10 ||
              restEveryMinutes == 20 ||
              restEveryMinutes == 30
        ? restEveryMinutes
        : 20,
    outdoorGoalMinutes: outdoorGoalMinutes?.clamp(0, 120),
  );

  ChildSettings copyWith({
    int? dailyMinutes,
    int? maxActivities,
    bool? allowJump,
    bool? seatOnly,
    bool? needsSupport,
    bool? quietMode,
    bool? smallSpace,
    bool? restEnabled,
    int? restEveryMinutes,
    bool clearRestInterval = false,
    int? outdoorGoalMinutes,
    bool clearOutdoorGoal = false,
    bool? insightsEnabled,
  }) => ChildSettings(
    dailyMinutes: dailyMinutes ?? this.dailyMinutes,
    maxActivities: maxActivities ?? this.maxActivities,
    allowJump: allowJump ?? this.allowJump,
    seatOnly: seatOnly ?? this.seatOnly,
    needsSupport: needsSupport ?? this.needsSupport,
    quietMode: quietMode ?? this.quietMode,
    smallSpace: smallSpace ?? this.smallSpace,
    restEnabled: restEnabled ?? this.restEnabled,
    restEveryMinutes: clearRestInterval
        ? null
        : restEveryMinutes ?? this.restEveryMinutes,
    outdoorGoalMinutes: clearOutdoorGoal
        ? null
        : outdoorGoalMinutes ?? this.outdoorGoalMinutes,
    insightsEnabled: insightsEnabled ?? this.insightsEnabled,
  );

  Map<String, Object?> toMap(String childId) => {
    'child_id': childId,
    'daily_minutes': dailyMinutes,
    'max_activities': maxActivities,
    'allow_jump': allowJump ? 1 : 0,
    'seat_only': seatOnly ? 1 : 0,
    'needs_support': needsSupport ? 1 : 0,
    'quiet_mode': quietMode ? 1 : 0,
    'small_space': smallSpace ? 1 : 0,
    'rest_enabled': restEnabled ? 1 : 0,
    'rest_every_minutes': restEveryMinutes,
    'outdoor_goal_minutes': outdoorGoalMinutes,
    'insights_enabled': insightsEnabled ? 1 : 0,
  };

  factory ChildSettings.fromMap(Map<String, Object?> map) => ChildSettings(
    dailyMinutes: map['daily_minutes'] as int,
    maxActivities: map['max_activities'] as int,
    allowJump: (map['allow_jump'] as int) == 1,
    seatOnly: (map['seat_only'] as int) == 1,
    needsSupport: (map['needs_support'] as int) == 1,
    quietMode: (map['quiet_mode'] as int) == 1,
    smallSpace: (map['small_space'] as int) == 1,
    restEnabled: (map['rest_enabled'] as int) == 1,
    restEveryMinutes: map['rest_every_minutes'] as int?,
    outdoorGoalMinutes: map['outdoor_goal_minutes'] as int?,
    insightsEnabled: (map['insights_enabled'] as int) == 1,
  );
}

class ConsentRecord {
  const ConsentRecord({
    this.id,
    required this.childId,
    required this.version,
    required this.acceptedAt,
    this.withdrawnAt,
  });

  final int? id;
  final String childId;
  final String version;
  final DateTime acceptedAt;
  final DateTime? withdrawnAt;

  Map<String, Object?> toMap() => {
    if (id != null) 'id': id,
    'child_id': childId,
    'version': version,
    'accepted_at': timeStamp(acceptedAt),
    'withdrawn_at': withdrawnAt == null ? null : timeStamp(withdrawnAt!),
  };

  factory ConsentRecord.fromMap(Map<String, Object?> map) => ConsentRecord(
    id: map['id'] as int?,
    childId: map['child_id'] as String,
    version: map['version'] as String,
    acceptedAt: DateTime.parse(map['accepted_at'] as String),
    withdrawnAt: tryParseDate(map['withdrawn_at']),
  );
}

class SessionRecord {
  const SessionRecord({
    required this.id,
    required this.childId,
    required this.activityId,
    required this.startedAt,
    this.endedAt,
    required this.localDay,
    this.durationSeconds = 0,
    this.level = SessionLevel.base,
    this.cueMode = CueMode.listen,
    this.withFamily = false,
    this.selectedByChild = false,
    this.completed = false,
    this.mood,
    this.stepIndex = 0,
    this.paused = false,
  });

  final String id;
  final String childId;
  final String activityId;
  final DateTime startedAt;
  final DateTime? endedAt;
  final String localDay;
  final int durationSeconds;
  final SessionLevel level;
  final CueMode cueMode;
  final bool withFamily;
  final bool selectedByChild;
  final bool completed;
  final Mood? mood;
  final int stepIndex;
  final bool paused;

  bool get isActive => endedAt == null;

  SessionRecord copyWith({
    DateTime? endedAt,
    int? durationSeconds,
    bool? completed,
    Mood? mood,
    int? stepIndex,
    bool? paused,
  }) => SessionRecord(
    id: id,
    childId: childId,
    activityId: activityId,
    startedAt: startedAt,
    endedAt: endedAt ?? this.endedAt,
    localDay: localDay,
    durationSeconds: durationSeconds ?? this.durationSeconds,
    level: level,
    cueMode: cueMode,
    withFamily: withFamily,
    selectedByChild: selectedByChild,
    completed: completed ?? this.completed,
    mood: mood ?? this.mood,
    stepIndex: stepIndex ?? this.stepIndex,
    paused: paused ?? this.paused,
  );

  Map<String, Object?> toMap() => {
    'id': id,
    'child_id': childId,
    'activity_id': activityId,
    'started_at': timeStamp(startedAt),
    'ended_at': endedAt == null ? null : timeStamp(endedAt!),
    'local_day': localDay,
    'duration_seconds': durationSeconds,
    'level': level.id,
    'cue_mode': cueMode.id,
    'with_family': withFamily ? 1 : 0,
    'selected_by_child': selectedByChild ? 1 : 0,
    'completed': completed ? 1 : 0,
    'mood': mood?.id,
    'step_index': stepIndex,
    'paused': paused ? 1 : 0,
  };

  factory SessionRecord.fromMap(Map<String, Object?> map) => SessionRecord(
    id: map['id'] as String,
    childId: map['child_id'] as String,
    activityId: map['activity_id'] as String,
    startedAt: DateTime.parse(map['started_at'] as String),
    endedAt: tryParseDate(map['ended_at']),
    localDay: map['local_day'] as String,
    durationSeconds: map['duration_seconds'] as int? ?? 0,
    level: SessionLevel.fromId(map['level'] as String),
    cueMode: CueMode.fromId(map['cue_mode'] as String),
    withFamily: (map['with_family'] as int) == 1,
    selectedByChild: (map['selected_by_child'] as int) == 1,
    completed: (map['completed'] as int) == 1,
    mood: Mood.tryFromId(map['mood'] as String?),
    stepIndex: map['step_index'] as int? ?? 0,
    paused: (map['paused'] as int) == 1,
  );
}

class PlanSkip {
  const PlanSkip({
    this.id,
    required this.childId,
    required this.planDate,
    this.activityId,
    required this.createdAt,
  });

  final int? id;
  final String childId;
  final String planDate;
  final String? activityId;
  final DateTime createdAt;

  Map<String, Object?> toMap() => {
    if (id != null) 'id': id,
    'child_id': childId,
    'plan_date': planDate,
    'activity_id': activityId,
    'created_at': timeStamp(createdAt),
  };

  factory PlanSkip.fromMap(Map<String, Object?> map) => PlanSkip(
    id: map['id'] as int?,
    childId: map['child_id'] as String,
    planDate: map['plan_date'] as String,
    activityId: map['activity_id'] as String?,
    createdAt: DateTime.parse(map['created_at'] as String),
  );
}

class OutdoorLog {
  const OutdoorLog({
    required this.id,
    required this.childId,
    required this.occurredOn,
    required this.minutes,
    required this.scene,
    this.note = '',
    required this.createdAt,
  });

  final String id;
  final String childId;
  final String occurredOn;
  final int minutes;
  final String scene;
  final String note;
  final DateTime createdAt;

  Map<String, Object?> toMap() => {
    'id': id,
    'child_id': childId,
    'occurred_on': occurredOn,
    'minutes': minutes,
    'scene': scene,
    'note': note,
    'created_at': timeStamp(createdAt),
  };

  factory OutdoorLog.fromMap(Map<String, Object?> map) => OutdoorLog(
    id: map['id'] as String,
    childId: map['child_id'] as String,
    occurredOn: map['occurred_on'] as String,
    minutes: map['minutes'] as int,
    scene: map['scene'] as String,
    note: map['note'] as String? ?? '',
    createdAt: DateTime.parse(map['created_at'] as String),
  );
}

class VisitRecord {
  const VisitRecord({
    required this.id,
    required this.childId,
    required this.visitDate,
    this.institution = '',
    this.clinician = '',
    required this.sourceType,
    required this.summary,
    this.reviewed = false,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String childId;
  final String visitDate;
  final String institution;
  final String clinician;
  final String sourceType;
  final String summary;
  final bool reviewed;
  final DateTime createdAt;
  final DateTime updatedAt;

  Map<String, Object?> toMap() => {
    'id': id,
    'child_id': childId,
    'visit_date': visitDate,
    'institution': institution,
    'clinician': clinician,
    'source_type': sourceType,
    'summary': summary,
    'reviewed': reviewed ? 1 : 0,
    'created_at': timeStamp(createdAt),
    'updated_at': timeStamp(updatedAt),
  };

  factory VisitRecord.fromMap(Map<String, Object?> map) => VisitRecord(
    id: map['id'] as String,
    childId: map['child_id'] as String,
    visitDate: map['visit_date'] as String,
    institution: map['institution'] as String? ?? '',
    clinician: map['clinician'] as String? ?? '',
    sourceType: map['source_type'] as String,
    summary: map['summary'] as String,
    reviewed: (map['reviewed'] as int) == 1,
    createdAt: DateTime.parse(map['created_at'] as String),
    updatedAt: DateTime.parse(map['updated_at'] as String),
  );
}

class VisitAttachment {
  const VisitAttachment({
    required this.id,
    required this.visitId,
    required this.fileName,
    required this.originalName,
    required this.sha256,
    required this.createdAt,
  });

  final String id;
  final String visitId;
  final String fileName;
  final String originalName;
  final String sha256;
  final DateTime createdAt;

  Map<String, Object?> toMap() => {
    'id': id,
    'visit_id': visitId,
    'file_name': fileName,
    'original_name': originalName,
    'sha256': sha256,
    'created_at': timeStamp(createdAt),
  };

  factory VisitAttachment.fromMap(Map<String, Object?> map) => VisitAttachment(
    id: map['id'] as String,
    visitId: map['visit_id'] as String,
    fileName: map['file_name'] as String,
    originalName: map['original_name'] as String,
    sha256: map['sha256'] as String,
    createdAt: DateTime.parse(map['created_at'] as String),
  );
}

String encodeJson(Object? value) => jsonEncode(value);
