import 'dart:convert';

import 'activity.dart';
import 'models.dart';

const planRuleVersion = 'plan-rules-v1';

class PlannedActivity {
  const PlannedActivity({
    required this.activity,
    required this.reason,
    required this.completedToday,
  });

  final Activity activity;
  final String reason;
  final bool completedToday;
}

class DailyPlan {
  const DailyPlan({
    required this.childId,
    required this.localDay,
    required this.items,
    required this.allDone,
    required this.daySkipped,
    this.noEligibleReason,
    this.isPreset = false,
  });

  final String childId;
  final String localDay;
  final List<PlannedActivity> items;
  final bool allDone;
  final bool daySkipped;
  final String? noEligibleReason;
  final bool isPreset;

  bool get isEmpty => items.isEmpty;
  List<PlannedActivity> get remaining =>
      items.where((item) => !item.completedToday).toList(growable: false);
}

class PlanEngine {
  const PlanEngine();

  DailyPlan build({
    required String childId,
    required ActivityCatalog catalog,
    required AgeBand band,
    required ChildSettings settings,
    required DateTime today,
    required List<SessionRecord> recentSessions,
    required List<SessionRecord> todaySessions,
    required List<PlanSkip> skips,
    List<String>? presetActivityIds,
    List<Activity>? fallbackPool,
  }) {
    final day = localDayOf(today);
    final daySkipped = skips.any(
      (skip) =>
          skip.childId == childId &&
          skip.planDate == day &&
          skip.activityId == null,
    );
    if (daySkipped) {
      return DailyPlan(
        childId: childId,
        localDay: day,
        items: const [],
        allDone: false,
        daySkipped: true,
      );
    }

    final completedToday = todaySessions
        .where((session) => session.childId == childId && session.completed)
        .map((session) => session.activityId)
        .toSet();
    final skippedIds = skips
        .where(
          (skip) =>
              skip.childId == childId &&
              skip.planDate == day &&
              skip.activityId != null,
        )
        .map((skip) => skip.activityId!)
        .toSet();

    if (presetActivityIds != null && presetActivityIds.isNotEmpty) {
      final validIds = presetActivityIds
          .where(
            (id) => catalog.activities.any((activity) => activity.id == id),
          )
          .toList(growable: false);
      if (validIds.isNotEmpty) {
        final items = validIds
            .map(
              (id) => PlannedActivity(
                activity: catalog.byId(id),
                reason: _reasonFor(
                  catalog.byId(id),
                  catalog: catalog,
                  recentSessions: recentSessions,
                  includesSolo: true,
                ),
                completedToday: completedToday.contains(id),
              ),
            )
            .toList(growable: false);
        return DailyPlan(
          childId: childId,
          localDay: day,
          items: items,
          allDone: items.every((item) => item.completedToday),
          daySkipped: false,
          isPreset: true,
        );
      }
    }

    final eligible = _filter(
      catalog.forBand(band),
      settings: settings,
      fallbackPool: fallbackPool,
    );
    final candidates = eligible
        .where((activity) => !completedToday.contains(activity.id))
        .where((activity) => !skippedIds.contains(activity.id))
        .toList();
    if (candidates.isEmpty) {
      return DailyPlan(
        childId: childId,
        localDay: day,
        items: const [],
        allDone: false,
        daySkipped: false,
        noEligibleReason:
            '按当前年龄、时间与活动限制，今天暂时没有合适的“自己也能试”的活动。可以放宽活动的限制，或到玩法库挑一个亲子项目，和成人一起玩。',
      );
    }

    final selected = _selectBalanced(
      candidates: candidates,
      catalog: catalog,
      settings: settings,
      recentSessions: recentSessions,
      childId: childId,
      day: day,
    );
    final items = selected
        .map((activity) {
          final reason = _reasonFor(
            activity,
            catalog: catalog,
            recentSessions: recentSessions,
            includesSolo: true,
          );
          return PlannedActivity(
            activity: activity,
            reason: reason,
            completedToday: completedToday.contains(activity.id),
          );
        })
        .toList(growable: false);
    return DailyPlan(
      childId: childId,
      localDay: day,
      items: items,
      allDone: items.isNotEmpty && items.every((item) => item.completedToday),
      daySkipped: false,
    );
  }

  List<Activity> _filter(
    List<Activity> pool, {
    required ChildSettings settings,
    List<Activity>? fallbackPool,
  }) {
    final result = pool
        .where((activity) {
          if (!activity.canSolo || !activity.canWithFamily) return false;
          if (!settings.allowJump && activity.requiresJump) return false;
          if (settings.seatOnly &&
              !_mentions(activity, const ['坐姿', '坐着', '坐下'])) {
            return false;
          }
          if (settings.quietMode && !_isQuiet(activity)) return false;
          if (settings.smallSpace) {
            final area = activity.areaSquareMeters;
            if (area == null || area > 6) return false;
          }
          return true;
        })
        .toList(growable: true);
    if (result.isEmpty && fallbackPool != null) {
      // 仅用于“家长明确选择的亲子活动”，不用于每日自动计划。
      return fallbackPool
          .where((activity) => activity.canWithFamily)
          .toList(growable: false);
    }
    return result;
  }

  static bool _mentions(Activity activity, List<String> words) {
    final haystack =
        '${activity.howToPlay} ${activity.lowerStep} ${activity.progressStep} ${activity.safety}';
    return words.any(haystack.contains);
  }

  static bool _isQuiet(Activity activity) {
    final haystack =
        '${activity.soundLevel} ${activity.safety} ${activity.lowerStep}';
    return haystack.contains('安静') ||
        haystack.contains('轻声') ||
        haystack.contains('无需声音') ||
        haystack.contains('几乎无声');
  }

  List<Activity> _selectBalanced({
    required List<Activity> candidates,
    required ActivityCatalog catalog,
    required ChildSettings settings,
    required List<SessionRecord> recentSessions,
    required String childId,
    required String day,
  }) {
    final countMap = <FmsDomain, int>{
      for (final domain in FmsDomain.values) domain: 0,
    };
    for (final session in recentSessions) {
      // 计数由调用方提供近 7 天内的记录；未知领域不会影响计划。
      final domain = _domainOf(session, catalog);
      if (domain != null) countMap[domain] = (countMap[domain] ?? 0) + 1;
    }
    final ordered = [...candidates];
    ordered.sort((a, b) {
      final domainCompare = (countMap[a.primaryFms] ?? 0).compareTo(
        countMap[b.primaryFms] ?? 0,
      );
      if (domainCompare != 0) return domainCompare;
      final hashCompare = _stableHash(
        '$childId|$day|${a.id}',
      ).compareTo(_stableHash('$childId|$day|${b.id}'));
      return hashCompare != 0 ? hashCompare : a.id.compareTo(b.id);
    });

    final maxCount = settings.maxActivities;
    final selected = <Activity>[];
    var usedMinutes = 0;
    final usedDomains = <FmsDomain>{};
    while (selected.length < maxCount) {
      Activity? choice;
      for (final activity in ordered) {
        if (selected.any((item) => item.id == activity.id)) continue;
        final timeFits =
            selected.isEmpty ||
            usedMinutes + activity.estimatedMinutes <= settings.dailyMinutes;
        if (!timeFits) continue;
        if (usedDomains.contains(activity.primaryFms) &&
            ordered.any(
              (item) =>
                  !selected.any((picked) => picked.id == item.id) &&
                  !usedDomains.contains(item.primaryFms) &&
                  (selected.isEmpty ||
                      usedMinutes + item.estimatedMinutes <=
                          settings.dailyMinutes),
            )) {
          continue;
        }
        choice = activity;
        break;
      }
      if (choice == null) break;
      selected.add(choice);
      usedMinutes += choice.estimatedMinutes;
      usedDomains.add(choice.primaryFms);
    }
    if (selected.isEmpty) selected.add(ordered.first);
    return selected;
  }

  String _reasonFor(
    Activity activity, {
    required ActivityCatalog catalog,
    required List<SessionRecord> recentSessions,
    required bool includesSolo,
  }) {
    final domainCount = recentSessions
        .where((session) => _domainOf(session, catalog) == activity.primaryFms)
        .length;
    final coverage = domainCount == 0 ? '最近 7 天还没试过' : '最近 7 天较少尝试';
    final minutes = activity.estimatedMinutes;
    final modes = includesSolo && activity.canSolo ? '自己试试或和家长一起' : '和家长一起';
    return '$coverage「${activity.primaryFms.label}」· 约 $minutes 分钟 · $modes';
  }

  static int _stableHash(String value) {
    var hash = 2166136261;
    for (final rune in value.codeUnits) {
      hash ^= rune;
      hash = (hash * 16777619) & 0x7fffffff;
    }
    return hash;
  }

  static FmsDomain? _domainOf(SessionRecord session, ActivityCatalog catalog) {
    for (final activity in catalog.activities) {
      if (activity.id == session.activityId) return activity.primaryFms;
    }
    return null;
  }
}

class DailyPlanRecord {
  const DailyPlanRecord({
    required this.childId,
    required this.planDate,
    required this.ruleVersion,
    required this.activityIds,
    required this.generatedAt,
  });

  final String childId;
  final String planDate;
  final String ruleVersion;
  final List<String> activityIds;
  final DateTime generatedAt;

  String encodedIds() => jsonEncode(activityIds);

  static List<String> decodeIds(String source) =>
      (jsonDecode(source) as List<dynamic>).cast<String>();

  Map<String, Object?> toMap() => {
    'child_id': childId,
    'plan_date': planDate,
    'rule_version': ruleVersion,
    'activity_ids': encodedIds(),
    'generated_at': timeStamp(generatedAt),
  };

  factory DailyPlanRecord.fromMap(Map<String, Object?> map) => DailyPlanRecord(
    childId: map['child_id'] as String,
    planDate: map['plan_date'] as String,
    ruleVersion: map['rule_version'] as String,
    activityIds: decodeIds(map['activity_ids'] as String),
    generatedAt: DateTime.parse(map['generated_at'] as String),
  );
}
