import 'activity.dart';
import 'models.dart';

class DailyActivity {
  const DailyActivity({
    required this.day,
    required this.completed,
    required this.minutes,
  });

  final String day;
  final int completed;
  final int minutes;
}

class ReportSummary {
  const ReportSummary({
    required this.startDay,
    required this.endDay,
    required this.days,
    required this.completedSessions,
    required this.totalMinutes,
    required this.activeDays,
    required this.currentStreakDays,
    required this.domainCounts,
    required this.moodCounts,
    required this.withFamilySessions,
    required this.soloSessions,
    required this.daily,
    required this.outdoorMinutes,
    required this.outdoorLoggedDays,
    required this.outdoorGoalDays,
  });

  final String startDay;
  final String endDay;
  final List<String> days;
  final int completedSessions;
  final int totalMinutes;
  final int activeDays;
  final int currentStreakDays;
  final Map<FmsDomain, int> domainCounts;
  final Map<Mood, int> moodCounts;
  final int withFamilySessions;
  final int soloSessions;
  final List<DailyActivity> daily;
  final int outdoorMinutes;
  final int outdoorLoggedDays;
  final int outdoorGoalDays;

  int get coveredDomains =>
      domainCounts.values.where((count) => count > 0).length;
}

class ReportBuilder {
  const ReportBuilder();

  ReportSummary build({
    required ActivityCatalog catalog,
    required String childId,
    required List<SessionRecord> sessions,
    required List<OutdoorLog> outdoorLogs,
    required DateTime endDate,
    int rangeDays = 7,
    int? outdoorGoalMinutes,
  }) {
    final end = DateTime(endDate.year, endDate.month, endDate.day);
    final days = List.generate(
      rangeDays,
      (index) =>
          localDayOf(end.subtract(Duration(days: rangeDays - 1 - index))),
    );
    final daySet = days.toSet();
    final completed = sessions
        .where(
          (session) =>
              session.childId == childId &&
              session.completed &&
              daySet.contains(session.localDay),
        )
        .toList(growable: false);
    final domainCounts = <FmsDomain, int>{
      for (final domain in FmsDomain.values) domain: 0,
    };
    final moodCounts = <Mood, int>{};
    var seconds = 0;
    for (final session in completed) {
      seconds += session.durationSeconds;
      final activity = catalog.activities
          .where((item) => item.id == session.activityId)
          .firstOrNull;
      if (activity != null) {
        domainCounts[activity.primaryFms] =
            (domainCounts[activity.primaryFms] ?? 0) + 1;
      }
      if (session.mood != null) {
        moodCounts[session.mood!] = (moodCounts[session.mood!] ?? 0) + 1;
      }
    }
    final daily = days
        .map((day) {
          final items = completed.where((session) => session.localDay == day);
          return DailyActivity(
            day: day,
            completed: items.length,
            minutes:
                (items.fold<int>(
                          0,
                          (sum, session) => sum + session.durationSeconds,
                        ) /
                        60)
                    .round(),
          );
        })
        .toList(growable: false);

    final completedDays = daily
        .where((item) => item.completed > 0)
        .map((item) => item.day)
        .toSet();
    var streak = 0;
    var cursor = end;
    if (!completedDays.contains(localDayOf(cursor))) {
      cursor = cursor.subtract(const Duration(days: 1));
    }
    while (completedDays.contains(localDayOf(cursor))) {
      streak++;
      cursor = cursor.subtract(const Duration(days: 1));
    }

    final logs = outdoorLogs
        .where(
          (log) => log.childId == childId && daySet.contains(log.occurredOn),
        )
        .toList(growable: false);
    final outdoorMinutes = logs.fold<int>(0, (sum, log) => sum + log.minutes);
    final byDay = <String, int>{};
    for (final log in logs) {
      byDay[log.occurredOn] = (byDay[log.occurredOn] ?? 0) + log.minutes;
    }
    final goalDays = outdoorGoalMinutes == null || outdoorGoalMinutes <= 0
        ? 0
        : byDay.values.where((minutes) => minutes >= outdoorGoalMinutes).length;

    return ReportSummary(
      startDay: days.first,
      endDay: days.last,
      days: days,
      completedSessions: completed.length,
      totalMinutes: (seconds / 60).round(),
      activeDays: completedDays.length,
      currentStreakDays: streak,
      domainCounts: domainCounts,
      moodCounts: moodCounts,
      withFamilySessions: completed
          .where((session) => session.withFamily)
          .length,
      soloSessions: completed.where((session) => !session.withFamily).length,
      daily: daily,
      outdoorMinutes: outdoorMinutes,
      outdoorLoggedDays: byDay.length,
      outdoorGoalDays: goalDays,
    );
  }
}
