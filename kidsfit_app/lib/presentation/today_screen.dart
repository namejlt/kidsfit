import 'package:material_ui/material_ui.dart';

import '../core/app_theme.dart';
import '../domain/activity.dart';
import '../domain/models.dart';
import '../domain/plan_engine.dart';
import 'app_controller.dart';
import 'session_screen.dart';
import 'widgets/activity_visuals.dart';
import 'widgets/common.dart';
import 'widgets/sound_toggle.dart';

class TodayScreen extends StatelessWidget {
  const TodayScreen({
    super.key,
    required this.controller,
    required this.onOpenTab,
  });

  final AppController controller;
  final ValueChanged<int> onOpenTab;

  @override
  Widget build(BuildContext context) {
    final child = controller.child!;
    final settings = controller.settings!;
    final plan = controller.plan;
    final todaySessions = controller.sessions
        .where(
          (session) =>
              session.localDay == localDayOf(controller.now) &&
              session.completed,
        )
        .toList(growable: false);
    final todayMinutes =
        (todaySessions.fold<int>(
                  0,
                  (sum, session) => sum + session.durationSeconds,
                ) /
                60)
            .round();
    final plannedCount = plan?.items.length ?? 0;
    final completedPlanned =
        plan?.items.where((item) => item.completedToday).length ?? 0;
    final active = controller.activeSession;
    final activeActivity = active == null
        ? null
        : controller.catalog.byId(active.activityId);

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 32),
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '嗨，${child.nickname} 👋',
                            style: Theme.of(context).textTheme.headlineLarge,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${_todayLabel(controller.now)} · ${ageDisplay(birthYear: child.birthYear, birthMonth: child.birthMonth, today: controller.now)}',
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(color: const Color(0xFF65756E)),
                          ),
                        ],
                      ),
                    ),
                    SoundToggle(controller: controller),
                  ],
                ),
                const SizedBox(height: 16),
                _TodaySummaryCard(
                  minutes: todayMinutes,
                  dailyMinutes: settings.dailyMinutes,
                  plannedCount: plannedCount,
                  completedPlanned: completedPlanned,
                ),
                if (active != null && activeActivity != null) ...[
                  const SizedBox(height: 14),
                  _ResumeCard(
                    activity: activeActivity,
                    paused: active.paused,
                    onResume: () =>
                        _openExistingSession(context, activeActivity),
                  ),
                ],
                const SizedBox(height: 22),
                SectionTitle(
                  '今天的小约定',
                  trailing: plan == null || plan.daySkipped || plan.isEmpty
                      ? null
                      : TextButton(
                          onPressed: () => _skipDay(context),
                          child: const Text('今天先休息'),
                        ),
                ),
                if (plan == null)
                  const EmptyHint(
                    icon: Icons.eco_rounded,
                    title: '正在准备今天的玩法',
                    message: '回到“今日”会重新读取本地计划。',
                  )
                else if (plan.daySkipped)
                  EmptyHint(
                    icon: Icons.cloud_rounded,
                    title: '今天先休息，也很好',
                    message: '休息不是偷懒。想动一动的时候，再重新安排一小段就好。',
                    action: OutlinedButton(
                      onPressed: () async {
                        try {
                          await controller.undoSkipWholeDay();
                        } catch (error) {
                          if (context.mounted) showMessage(context, '$error');
                        }
                      },
                      child: const Text('想动一动，重新安排'),
                    ),
                  )
                else if (plan.items.isEmpty)
                  EmptyHint(
                    icon: Icons.toys_rounded,
                    title: '今天没有自动安排合适的玩法',
                    message: plan.noEligibleReason ?? '可以到玩法库挑一个亲子项目。',
                    action: OutlinedButton(
                      onPressed: () => onOpenTab(1),
                      child: const Text('去玩法库看看'),
                    ),
                  )
                else ...[
                  if (plan.allDone)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: AppCard(
                        color: kMint,
                        child: Row(
                          children: [
                            const Text('🎉', style: TextStyle(fontSize: 36)),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '今天的小约定完成啦！',
                                    style: Theme.of(
                                      context,
                                    ).textTheme.titleLarge,
                                  ),
                                  const SizedBox(height: 3),
                                  const Text(
                                    '不是做得完美才值得开心，愿意来试一试就很棒。想多动一会儿，也可以自己再选一个。',
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  for (final item in plan.items)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _PlanCard(
                        key: ValueKey(
                          '${item.activity.id}-${item.completedToday}',
                        ),
                        controller: controller,
                        item: item,
                        enabled:
                            active == null ||
                            active.activityId == item.activity.id,
                      ),
                    ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Text('🌿', style: TextStyle(fontSize: 22)),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '推荐只是起点。不喜欢可以换一个，不想动也可以休息；不用为了完成任务而坚持。',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 20),
                FoldCard(
                  title: '护眼与户外小提示',
                  icon: Icons.visibility_outlined,
                  color: const Color(0xFFFFF6E8),
                  children: [
                    const Text(
                      '减少近距离持续用眼，多到户外看远、让眼睛放松。想记录今天的户外时间，可以到“报告”页添一笔；App 不会给视力打分。',
                    ),
                    const SizedBox(height: 4),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton.icon(
                        onPressed: () => onOpenTab(2),
                        icon: const Icon(Icons.wb_sunny_outlined, size: 20),
                        label: const Text('去记录户外时间'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  String _todayLabel(DateTime date) {
    const weekdays = ['一', '二', '三', '四', '五', '六', '日'];
    return '${date.month} 月 ${date.day} 日 · 星期${weekdays[date.weekday - 1]}';
  }

  Future<void> _skipDay(BuildContext context) async {
    final yes = await askConfirm(
      context,
      title: '今天先休息一下？',
      message: '今天不再安排新的玩法。已经完成的练习会保留，休息不是失败，明天还可以按计划重新开始。',
      confirmLabel: '今天先休息',
    );
    if (!yes) return;
    try {
      await controller.skipWholeDay();
    } catch (error) {
      if (context.mounted) showMessage(context, '$error');
    }
  }

  Future<void> _openExistingSession(
    BuildContext context,
    Activity activity,
  ) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            SessionScreen(controller: controller, activity: activity),
      ),
    );
  }
}

class _TodaySummaryCard extends StatelessWidget {
  const _TodaySummaryCard({
    required this.minutes,
    required this.dailyMinutes,
    required this.plannedCount,
    required this.completedPlanned,
  });

  final int minutes;
  final int dailyMinutes;
  final int plannedCount;
  final int completedPlanned;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      color: kGreen,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '今天已经动了动',
            style: TextStyle(
              color: Colors.white70,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '$minutes',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 42,
                  fontWeight: FontWeight.w900,
                  height: 1,
                ),
              ),
              const SizedBox(width: 6),
              const Padding(
                padding: EdgeInsets.only(bottom: 5),
                child: Text(
                  '分钟',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const Spacer(),
              _SummaryChip(
                label: '小约定 $completedPlanned/$plannedCount',
                icon: Icons.check_circle_outline_rounded,
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: dailyMinutes <= 0
                  ? 0
                  : (minutes / dailyMinutes).clamp(0.0, 1.0),
              minHeight: 8,
              backgroundColor: Colors.white24,
              valueColor: const AlwaysStoppedAnimation(Colors.white),
            ),
          ),
          const SizedBox(height: 7),
          Text(
            '今天的参考时长：$dailyMinutes 分钟 · 动一动，也记得休息',
            style: const TextStyle(color: Colors.white70, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

class _SummaryChip extends StatelessWidget {
  const _SummaryChip({required this.label, required this.icon});

  final String label;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: Colors.white),
          const SizedBox(width: 5),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _ResumeCard extends StatelessWidget {
  const _ResumeCard({
    required this.activity,
    required this.paused,
    required this.onResume,
  });

  final Activity activity;
  final bool paused;
  final VoidCallback onResume;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      color: kPeach,
      child: Row(
        children: [
          ActivityBadge(
            iconName: activity.icon,
            domain: activity.primaryFms,
            size: 48,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '还有一项练习在等你',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                Text(
                  paused ? '已暂停，点一下接着来' : '记录还没结束，点一下接着来',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          FilledButton(
            onPressed: onResume,
            child: Text(paused ? '继续' : '回到练习'),
          ),
        ],
      ),
    );
  }
}

class _PlanCard extends StatefulWidget {
  const _PlanCard({
    super.key,
    required this.controller,
    required this.item,
    required this.enabled,
  });

  final AppController controller;
  final PlannedActivity item;
  final bool enabled;

  @override
  State<_PlanCard> createState() => _PlanCardState();
}

class _PlanCardState extends State<_PlanCard> {
  SessionLevel _level = SessionLevel.base;
  CueMode _cue = CueMode.listen;
  bool _starting = false;

  Future<void> _start(bool withFamily) async {
    if (_starting) return;
    final activity = widget.item.activity;
    if (!withFamily && !activity.canSolo) {
      showMessage(context, activity.skipReason ?? '这项玩法需要成人协助，请选“和家长一起”。');
      return;
    }
    if (widget.controller.activeSession != null) {
      showMessage(context, '先把正在进行的练习完成，或先休息一下。');
      return;
    }
    setState(() => _starting = true);
    try {
      await widget.controller.startActivity(
        activity,
        level: _level,
        cueMode: _cue,
        withFamily: withFamily,
      );
      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) =>
              SessionScreen(controller: widget.controller, activity: activity),
        ),
      );
    } catch (error) {
      if (mounted) {
        showMessage(context, '$error'.replaceFirst('FormatException: ', ''));
      }
    } finally {
      if (mounted) setState(() => _starting = false);
    }
  }

  Future<void> _tune() async {
    final result = await showModalBottomSheet<List<Object>>(
      context: context,
      builder: (sheetContext) => _TuneSheet(level: _level, cue: _cue),
    );
    if (result == null) return;
    setState(() {
      _level = result[0] as SessionLevel;
      _cue = result[1] as CueMode;
    });
  }

  Future<void> _openDetail() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SessionScreen(
          controller: widget.controller,
          activity: widget.item.activity,
          previewOnly: true,
        ),
      ),
    );
  }

  Future<void> _openOptions() async {
    final activity = widget.item.activity;
    final action = await showModalBottomSheet<_PlanAction>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      activity.title,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  IconButton(
                    tooltip: '关闭',
                    onPressed: () => Navigator.of(sheetContext).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                widget.item.reason,
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 8),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.tune_rounded),
                title: const Text('调整难度与口令'),
                subtitle: Text('${_level.label} · ${_cue.label}'),
                onTap: () => Navigator.of(sheetContext).pop(_PlanAction.tune),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.menu_book_rounded),
                title: const Text('完整玩法与安全提示'),
                onTap: () =>
                    Navigator.of(sheetContext).pop(_PlanAction.preview),
              ),
              if (activity.canSolo)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.family_restroom_rounded),
                  title: const Text('换成和家长一起'),
                  onTap: () =>
                      Navigator.of(sheetContext).pop(_PlanAction.family),
                ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.swap_horiz_rounded),
                title: const Text('今天先不玩这个'),
                onTap: () => Navigator.of(sheetContext).pop(_PlanAction.skip),
              ),
            ],
          ),
        ),
      ),
    );
    if (action == null || !mounted) return;
    switch (action) {
      case _PlanAction.tune:
        await _tune();
      case _PlanAction.preview:
        await _openDetail();
      case _PlanAction.family:
        await _start(true);
      case _PlanAction.skip:
        await _skip();
    }
  }

  Future<void> _skip() async {
    final yes = await askConfirm(
      context,
      title: '今天先不玩“${widget.item.activity.title}”？',
      message: '这个小项目会从今天的计划里换掉，你可以继续看其它推荐。换一个不代表做得不好。',
      confirmLabel: '换一个',
    );
    if (!yes) return;
    try {
      await widget.controller.skipActivity(widget.item.activity);
    } catch (error) {
      if (mounted) showMessage(context, '$error');
    }
  }

  @override
  Widget build(BuildContext context) {
    final activity = widget.item.activity;
    final done = widget.item.completedToday;
    return AppCard(
      color: done ? const Color(0xFFF7FBF7) : Colors.white,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ActivityBadge(
                iconName: activity.icon,
                domain: activity.primaryFms,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          activity.title,
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        if (done)
                          const TagPill(
                            '已完成',
                            color: kMint,
                            icon: Icons.check_rounded,
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${activity.categoryLabel} · 约 ${activity.estimatedMinutes} 分钟',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (!done) ...[
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: _starting || !widget.enabled
                        ? null
                        : () => _start(!activity.canSolo),
                    icon: const Icon(Icons.directions_run_rounded, size: 21),
                    label: Text(activity.canSolo ? '自己试试' : '和家长一起'),
                  ),
                ),
                const SizedBox(width: 8),
                OutlinedButton.icon(
                  key: ValueKey('plan-options-${activity.id}'),
                  onPressed: _starting ? null : _openOptions,
                  icon: const Icon(Icons.tune_rounded, size: 19),
                  label: const Text('详情'),
                ),
              ],
            ),
          ] else ...[
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: _openDetail,
                icon: const Icon(Icons.menu_book_rounded, size: 19),
                label: const Text('再看看玩法'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

enum _PlanAction { tune, preview, family, skip }

class _TuneSheet extends StatefulWidget {
  const _TuneSheet({required this.level, required this.cue});

  final SessionLevel level;
  final CueMode cue;

  @override
  State<_TuneSheet> createState() => _TuneSheetState();
}

class _TuneSheetState extends State<_TuneSheet> {
  late SessionLevel _level = widget.level;
  late CueMode _cue = widget.cue;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('按今天的状态来', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 4),
            const Text('不用追求最高难度。口令和示范也可以随时在练习里换。'),
            const SizedBox(height: 16),
            const Text('跟做难度', style: TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: SessionLevel.values
                  .map(
                    (level) => ChoiceChip(
                      label: Text(level.label),
                      selected: _level == level,
                      onSelected: (_) => setState(() => _level = level),
                    ),
                  )
                  .toList(growable: false),
            ),
            const SizedBox(height: 16),
            const Text(
              '听口令，还是看示范？',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: CueMode.values
                  .map(
                    (cue) => ChoiceChip(
                      label: Text(cue.label),
                      selected: _cue == cue,
                      onSelected: (_) => setState(() => _cue = cue),
                    ),
                  )
                  .toList(growable: false),
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () => Navigator.pop(context, [_level, _cue]),
                child: const Text('好了，回到计划'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
