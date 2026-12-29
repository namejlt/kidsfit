import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../core/app_theme.dart';
import '../domain/models.dart';
import '../domain/report_builder.dart';
import 'app_controller.dart';
import 'widgets/common.dart';

class ReportScreen extends StatefulWidget {
  const ReportScreen({super.key, required this.controller});

  final AppController controller;

  @override
  State<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends State<ReportScreen> {
  int _rangeDays = 7;

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    final summary = controller.report(rangeDays: _rangeDays);
    final settings = controller.settings;
    final outdoors = controller.outdoorLogs.toList(growable: false)
      ..sort((a, b) {
        final byDay = b.occurredOn.compareTo(a.occurredOn);
        return byDay != 0 ? byDay : b.createdAt.compareTo(a.createdAt);
      });
    final completed =
        controller.sessions
            .where((item) => item.completed)
            .toList(growable: false)
          ..sort((a, b) {
            final aTime = a.endedAt ?? a.startedAt;
            final bTime = b.endedAt ?? b.startedAt;
            return bTime.compareTo(aTime);
          });

    return Scaffold(
      backgroundColor: kCream,
      appBar: AppBar(title: const Text('成长小报告')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 4, 18, 108),
        children: [
          Text(
            '只看自己的变化，不和其他孩子比较。',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: kGreen,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: ChoiceChip(
                  label: const Text('最近 7 天'),
                  selected: _rangeDays == 7,
                  onSelected: (_) => setState(() => _rangeDays = 7),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ChoiceChip(
                  label: const Text('最近 28 天'),
                  selected: _rangeDays == 28,
                  onSelected: (_) => setState(() => _rangeDays = 28),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.insights_rounded, color: kGreen),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '${_prettyDay(summary.startDay)} 至 ${_prettyDay(summary.endDay)}',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                _MetricsGrid(summary: summary),
                if (summary.completedSessions == 0) ...[
                  const SizedBox(height: 12),
                  const Text('这段时间还没有完成的练习记录。玩过、完成过，才会出现在趋势里。'),
                ],
              ],
            ),
          ),
          const SizedBox(height: 22),
          const SectionTitle('每天动一动'),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('每日完成分钟', style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 4),
                Text(
                  '柱子的高低只代表当天完成的分钟数，不是运动能力分数。',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 14),
                _DailyBars(summary: summary),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Container(
                      width: 11,
                      height: 11,
                      decoration: BoxDecoration(
                        color: kGreen,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text('完成分钟', style: Theme.of(context).textTheme.bodySmall),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          const SectionTitle('陪他玩的方式'),
          AppCard(
            child: Column(
              children: [
                _SplitBar(
                  leftLabel: '自己动手',
                  rightLabel: '和家长一起',
                  leftValue: summary.soloSessions,
                  rightValue: summary.withFamilySessions,
                ),
                const SizedBox(height: 12),
                const Text('记录的是练习时的陪伴方式，不代表孩子更喜欢哪一种，也不是独立性测评。'),
              ],
            ),
          ),
          const SizedBox(height: 22),
          const SectionTitle('协调性练习接触面'),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _DomainBars(summary: summary),
                const SizedBox(height: 12),
                Text(
                  '这 $_rangeDays 天完成了 ${summary.completedSessions} 项练习，接触了 '
                  '${summary.coveredDomains}/3 类协调练习。只表示玩过的次数，不能判断动作质量、发育水平或运动天赋。',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          const SectionTitle('玩完之后的心情'),
          AppCard(child: _MoodWrap(summary: summary)),
          const SizedBox(height: 22),
          SectionTitle(
            '户外时间记录',
            trailing: TextButton.icon(
              onPressed: () => _openOutdoorSheet(context),
              icon: const Icon(Icons.add_rounded),
              label: const Text('记一笔'),
            ),
          ),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    TagPill(
                      '已记录 ${summary.outdoorMinutes} 分钟',
                      icon: Icons.wb_sunny_outlined,
                      color: kPeach,
                    ),
                    TagPill(
                      '有记录 ${summary.outdoorLoggedDays} 天',
                      icon: Icons.calendar_today_outlined,
                      color: kMint,
                    ),
                    if (settings?.outdoorGoalMinutes != null)
                      TagPill(
                        '达成 ${summary.outdoorGoalDays} 天',
                        icon: Icons.flag_outlined,
                        color: kBlueSoft,
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  '这里只记录你主动记下的户外时间。户外活动是护眼生活方式的一部分，不能替代眼科检查，也不是视力或近视防控效果评分。',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                if (outdoors.isNotEmpty) ...[
                  const Divider(height: 26),
                  ...outdoors
                      .take(8)
                      .map(
                        (log) => _OutdoorRow(
                          log: log,
                          onDelete: () => _deleteOutdoor(context, log),
                        ),
                      ),
                ] else ...[
                  const SizedBox(height: 14),
                  Text(
                    '还没有户外记录。放学后、周末或上学路上，都可以记一下。',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 22),
          const SectionTitle('最近的完成记录'),
          if (completed.isEmpty)
            const EmptyHint(
              icon: Icons.directions_run_rounded,
              title: '还没有完成记录',
              message: '在“今日”里完成一个小练习，这里就会出现它。中途不想继续也没关系。',
            )
          else
            ...completed.take(5).map((session) {
              final activity = controller.catalog.activities
                  .where((item) => item.id == session.activityId)
                  .firstOrNull;
              final seconds = session.durationSeconds;
              final duration = seconds < 60
                  ? '$seconds 秒'
                  : '${(seconds / 60).round()} 分钟';
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: AppCard(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 13,
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.check_circle_rounded, color: kGreen),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              activity?.title ?? '练习',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            Text(
                              '${_prettyDay(session.localDay)} · $duration'
                              '${session.mood == null ? '' : ' · 心情：${session.mood!.label}'}'
                              '${session.withFamily ? ' · 家长陪玩' : ''}',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFFF4F1EA),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Text(
              '重要说明：本报告只展示家长记录的习惯、活动接触和心情，不是体检、发育筛查、视力检查或医疗建议。'
              '如果对孩子的大运动、协调、视力或听力有担心，请咨询儿科、儿童保健科或眼科等专业医务人员；'
              '如有视物模糊、眼痛、头痛、频繁眯眼等情况，请及时就医。',
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _openOutdoorSheet(BuildContext context) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _OutdoorLogSheet(controller: widget.controller),
    );
  }

  Future<void> _deleteOutdoor(BuildContext context, OutdoorLog log) async {
    final sure = await askConfirm(
      context,
      title: '删除这条户外记录？',
      message:
          '${_prettyDay(log.occurredOn)} · ${log.scene} · ${log.minutes} 分钟。删除后不会出现在趋势和导出里。',
      confirmLabel: '删除',
      destructive: true,
    );
    if (!sure || !context.mounted) return;
    try {
      await widget.controller.deleteOutdoorLog(log.id);
    } catch (error) {
      if (context.mounted) {
        showMessage(
          context,
          error.toString().replaceFirst('FormatException: ', ''),
        );
      }
    }
  }
}

String _prettyDay(String day) {
  final date = DateTime.tryParse(day);
  return date == null ? day : '${date.month} 月 ${date.day} 日';
}

class _MetricsGrid extends StatelessWidget {
  const _MetricsGrid({required this.summary});

  final ReportSummary summary;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _Metric(
                value: '${summary.completedSessions}',
                unit: '项',
                label: '完成的小练习',
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _Metric(
                value: '${summary.totalMinutes}',
                unit: '分钟',
                label: '累计完成时间',
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _Metric(
                value: '${summary.activeDays}',
                unit: '天',
                label: '有完成记录的天数',
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _Metric(
                value: '${summary.currentStreakDays}',
                unit: '天',
                label: '连续有记录（不设目标）',
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric({required this.value, required this.unit, required this.label});

  final String value;
  final String unit;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: kCream,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: value,
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                TextSpan(
                  text: ' $unit',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          const SizedBox(height: 4),
          Text(label, style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
    );
  }
}

class _DailyBars extends StatelessWidget {
  const _DailyBars({required this.summary});

  final ReportSummary summary;

  @override
  Widget build(BuildContext context) {
    final highest = summary.daily.fold<int>(
      0,
      (best, item) => math.max(best, item.minutes),
    );
    final denominator = math.max(1, highest);
    final narrow = summary.daily.length > 7;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: summary.daily
            .map((item) {
              final barHeight = item.minutes == 0
                  ? 4.0
                  : 8.0 + 92.0 * (item.minutes / denominator);
              final date = DateTime.tryParse(item.day);
              final label = narrow
                  ? (date == null
                        ? item.day.substring(math.max(0, item.day.length - 2))
                        : '${date.month}/${date.day}')
                  : (date == null ? item.day : '${date.month}/${date.day}');
              return Tooltip(
                message:
                    '${item.day}：完成 ${item.completed} 项，${item.minutes} 分钟',
                child: SizedBox(
                  width: narrow ? 35 : 44,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Text(
                        item.minutes == 0 ? '' : '${item.minutes}',
                        style: const TextStyle(
                          fontSize: 10,
                          color: kGreen,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Container(
                        key: ValueKey('daily-bar-${item.day}'),
                        height: barHeight,
                        width: narrow ? 17 : 22,
                        decoration: BoxDecoration(
                          color: item.minutes == 0
                              ? const Color(0xFFE5DED1)
                              : kGreen,
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        label,
                        style: const TextStyle(
                          fontSize: 10,
                          color: Color(0xFF65756E),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            })
            .toList(growable: false),
      ),
    );
  }
}

class _SplitBar extends StatelessWidget {
  const _SplitBar({
    required this.leftLabel,
    required this.rightLabel,
    required this.leftValue,
    required this.rightValue,
  });

  final String leftLabel;
  final String rightLabel;
  final int leftValue;
  final int rightValue;

  @override
  Widget build(BuildContext context) {
    final total = leftValue + rightValue;
    final leftFlex = total == 0 ? 1 : math.max(1, leftValue * 100 ~/ total);
    final rightFlex = total == 0 ? 1 : math.max(1, 100 - leftFlex);
    return Column(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: SizedBox(
            height: 16,
            child: Row(
              children: [
                Expanded(
                  flex: leftFlex,
                  child: Container(color: kGreen),
                ),
                const SizedBox(width: 2),
                Expanded(
                  flex: rightFlex,
                  child: Container(color: kOrange),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            _Dot(color: kGreen, label: '$leftLabel $leftValue 项'),
            const Spacer(),
            _Dot(color: kOrange, label: '$rightLabel $rightValue 项'),
          ],
        ),
      ],
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(label, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}

class _DomainBars extends StatelessWidget {
  const _DomainBars({required this.summary});

  final ReportSummary summary;

  @override
  Widget build(BuildContext context) {
    final highest = math.max(
      1,
      summary.domainCounts.values.fold<int>(0, math.max),
    );
    return Column(
      children: FmsDomain.values
          .map((domain) {
            final count = summary.domainCounts[domain] ?? 0;
            final color = switch (domain) {
              FmsDomain.movement => kGreen,
              FmsDomain.stability => kSky,
              FmsDomain.control => kOrange,
            };
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Row(
                children: [
                  SizedBox(
                    width: 45,
                    child: Text(
                      domain.label,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(9),
                      child: SizedBox(
                        height: 16,
                        child: LayoutBuilder(
                          builder: (context, constraints) => Align(
                            alignment: Alignment.centerLeft,
                            child: Container(
                              width: math.max(
                                0,
                                constraints.maxWidth * count / highest,
                              ),
                              decoration: BoxDecoration(
                                color: count == 0
                                    ? const Color(0xFFEDE7DC)
                                    : color,
                                borderRadius: BorderRadius.circular(9),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 44,
                    child: Text(
                      '$count 次',
                      textAlign: TextAlign.right,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                ],
              ),
            );
          })
          .toList(growable: false),
    );
  }
}

class _MoodWrap extends StatelessWidget {
  const _MoodWrap({required this.summary});

  final ReportSummary summary;

  @override
  Widget build(BuildContext context) {
    final entries = Mood.values
        .where((mood) => (summary.moodCounts[mood] ?? 0) > 0)
        .toList(growable: false);
    if (entries.isEmpty) {
      return Text(
        '完成练习后可以选一个当下的心情。这里不做“好心情”或“坏心情”的评判，也不会因为选“今天不想再玩”而扣分。',
        style: Theme.of(context).textTheme.bodyMedium,
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: entries
              .map(
                (mood) => TagPill(
                  '${mood.label} ${summary.moodCounts[mood] ?? 0} 次',
                  icon: mood == Mood.happy
                      ? Icons.sentiment_satisfied_alt_rounded
                      : mood == Mood.neutral
                      ? Icons.sentiment_neutral_rounded
                      : Icons.sentiment_dissatisfied_rounded,
                  color: mood == Mood.happy
                      ? kMint
                      : mood == Mood.neutral
                      ? kBlueSoft
                      : kPeach,
                ),
              )
              .toList(growable: false),
        ),
        const SizedBox(height: 10),
        Text(
          '心情只代表孩子当时怎么选，不是情绪或用心的测量；“先不选”不计入。',
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }
}

class _OutdoorRow extends StatelessWidget {
  const _OutdoorRow({required this.log, required this.onDelete});

  final OutdoorLog log;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          const Icon(Icons.wb_sunny_outlined, size: 19, color: kOrange),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${_prettyDay(log.occurredOn)} · ${log.scene} · ${log.minutes} 分钟',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                if (log.note.isNotEmpty)
                  Text(log.note, style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
          ),
          IconButton(
            key: ValueKey('delete-outdoor-${log.id}'),
            onPressed: onDelete,
            tooltip: '删除这条户外记录',
            icon: const Icon(
              Icons.delete_outline_rounded,
              size: 20,
              color: Color(0xFF65756E),
            ),
          ),
        ],
      ),
    );
  }
}

class _OutdoorLogSheet extends StatefulWidget {
  const _OutdoorLogSheet({required this.controller});

  final AppController controller;

  @override
  State<_OutdoorLogSheet> createState() => _OutdoorLogSheetState();
}

class _OutdoorLogSheetState extends State<_OutdoorLogSheet> {
  static const scenes = ['小区', '公园', '上学路上', '户外运动', '其他'];

  late DateTime _date;
  String _scene = '小区';
  final _minutes = TextEditingController(text: '30');
  final _other = TextEditingController();
  final _note = TextEditingController();
  String? _error;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final now = widget.controller.now;
    _date = DateTime(now.year, now.month, now.day);
  }

  @override
  void dispose() {
    _minutes.dispose();
    _other.dispose();
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('记一笔户外时间', style: Theme.of(context).textTheme.headlineMedium),
            const SizedBox(height: 6),
            Text(
              '只记真实发生的户外时间，不必为了达成目标而补记。涂防晒、避开工地或车流，比凑分钟数更重要。',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              key: const ValueKey('outdoor-date'),
              onPressed: _saving ? null : _pickDate,
              icon: const Icon(Icons.calendar_today_outlined),
              label: Text('日期：${_date.year} 年 ${_date.month} 月 ${_date.day} 日'),
            ),
            const SizedBox(height: 14),
            TextField(
              key: const ValueKey('outdoor-minutes'),
              controller: _minutes,
              enabled: !_saving,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: '户外时间（分钟）',
                suffixText: '分钟',
                helperText: '1–300 分钟；分散的课间和上下学路上可以分开记。',
              ),
            ),
            const SizedBox(height: 14),
            Text('在哪里？', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: scenes
                  .map(
                    (scene) => ChoiceChip(
                      label: Text(scene),
                      selected: _scene == scene,
                      onSelected: _saving
                          ? null
                          : (_) => setState(() => _scene = scene),
                    ),
                  )
                  .toList(growable: false),
            ),
            if (_scene == '其他') ...[
              const SizedBox(height: 10),
              TextField(
                controller: _other,
                enabled: !_saving,
                maxLength: 30,
                decoration: const InputDecoration(
                  labelText: '写一下场景',
                  hintText: '比如：骑行绿道',
                ),
              ),
            ],
            const SizedBox(height: 12),
            TextField(
              controller: _note,
              enabled: !_saving,
              maxLength: 80,
              decoration: const InputDecoration(
                labelText: '想记的小事（可不填）',
                hintText: '比如：和小伙伴踢球，心情很好',
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 4),
              Text(
                _error!,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.error,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                key: const ValueKey('outdoor-save'),
                onPressed: _saving ? null : _save,
                icon: const Icon(Icons.check_rounded),
                label: Text(_saving ? '正在保存…' : '保存这条记录'),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              '提示：这里只做户外时间日志。不能替代户外活动安全看护、防晒或眼科检查。',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickDate() async {
    final today = widget.controller.now;
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(today.year - 2, 1, 1),
      lastDate: DateTime(today.year, today.month, today.day),
      helpText: '选择户外活动日期',
    );
    if (picked != null && mounted) {
      setState(() => _date = DateTime(picked.year, picked.month, picked.day));
    }
  }

  Future<void> _save() async {
    final minutes = int.tryParse(_minutes.text.trim());
    if (minutes == null || minutes < 1 || minutes > 300) {
      setState(() => _error = '请填写 1–300 分钟。');
      return;
    }
    final scene = _scene == '其他' ? _other.text.trim() : _scene;
    if (scene.isEmpty) {
      setState(() => _error = '请写一下在哪里活动。');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.controller.addOutdoorLog(
        occurredOn: localDayOf(_date),
        minutes: minutes,
        scene: scene,
        note: _note.text,
      );
      if (mounted) Navigator.of(context).pop();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = error.toString().replaceFirst('FormatException: ', '');
      });
    }
  }
}
