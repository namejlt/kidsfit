import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../core/app_theme.dart';
import '../domain/activity.dart';
import '../domain/models.dart';
import 'app_controller.dart';
import 'widgets/activity_visuals.dart';
import 'widgets/common.dart';

class SessionScreen extends StatefulWidget {
  const SessionScreen({
    super.key,
    required this.controller,
    required this.activity,
    this.previewOnly = false,
    this.childSelected = false,
  });

  final AppController controller;
  final Activity activity;
  final bool previewOnly;
  final bool childSelected;

  @override
  State<SessionScreen> createState() => _SessionScreenState();
}

class _SessionScreenState extends State<SessionScreen>
    with WidgetsBindingObserver {
  Timer? _timer;
  DateTime? _tickStart;
  int _baseSeconds = 0;
  int _step = 0;
  bool _intro = true;
  bool _finished = false;
  bool _saving = false;
  bool _leaving = false;
  bool _allowPop = false;
  bool _lastCompleted = false;
  Mood? _lastMood;
  late SessionLevel _level;
  late CueMode _cue;

  Activity get _activity => widget.activity;
  AppController get _controller => widget.controller;

  SessionRecord? get _myActive {
    final active = _controller.activeSession;
    if (active == null || active.activityId != _activity.id) return null;
    return active;
  }

  bool get _blocksPop => _myActive != null && !_intro && !_finished;

  int get _elapsedSeconds {
    final start = _tickStart;
    if (start != null && _myActive?.paused == false) {
      final diff = DateTime.now().difference(start).inSeconds;
      return _baseSeconds + (diff < 0 ? 0 : diff);
    }
    return _baseSeconds;
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final active = _myActive;
    if (active != null) {
      _intro = false;
      _level = active.level;
      _cue = active.cueMode;
      _baseSeconds = active.durationSeconds;
      _step = _safeStep(active.stepIndex);
      if (!active.paused) _startTicker();
    } else {
      _intro = widget.previewOnly || _controller.activeSession != null;
      _level = SessionLevel.base;
      _cue = CueMode.listen;
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      final active = _myActive;
      if (active != null && !active.paused && !_finished && !_intro) {
        _pause();
      }
    }
  }

  int _safeStep(int requested) {
    if (_activity.steps.isEmpty) return 0;
    return requested.clamp(0, _activity.steps.length - 1);
  }

  void _startTicker() {
    _timer?.cancel();
    _tickStart = DateTime.now();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      final active = _myActive;
      if (active == null || active.paused || _finished || _intro) {
        _timer?.cancel();
        _timer = null;
        return;
      }
      setState(() {});
    });
  }

  Future<void> _start({required bool withFamily}) async {
    if (_saving) return;
    if (_controller.activeSession != null) {
      showMessage(context, '还有一项练习在继续。请先结束那一项，再开始新的玩法。');
      return;
    }
    if (!withFamily && !_activity.canSolo) {
      showMessage(context, _activity.skipReason ?? '这项玩法需要成人协助，请选“和家长一起”。');
      return;
    }
    setState(() => _saving = true);
    try {
      await _controller.startActivity(
        _activity,
        level: _level,
        cueMode: _cue,
        withFamily: withFamily,
        selectedByChild: widget.childSelected,
      );
      if (!mounted) return;
      setState(() {
        _intro = false;
        _finished = false;
        _step = 0;
        _baseSeconds = 0;
      });
      _startTicker();
    } catch (error) {
      if (mounted) showMessage(context, _cleanError(error));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _pause() async {
    final active = _myActive;
    if (active == null || active.paused || _finished) return;
    final elapsed = _elapsedSeconds;
    _timer?.cancel();
    _timer = null;
    _tickStart = null;
    _baseSeconds = elapsed.clamp(0, 24 * 3600);
    await _controller.updateActiveProgress(
      durationSeconds: _baseSeconds,
      stepIndex: _step,
      paused: true,
      persist: true,
    );
    if (mounted) setState(() {});
  }

  Future<void> _resume() async {
    final active = _myActive;
    if (active == null || !active.paused || _finished) return;
    _baseSeconds = active.durationSeconds;
    await _controller.updateActiveProgress(
      durationSeconds: _baseSeconds,
      stepIndex: _step,
      paused: false,
      persist: true,
    );
    if (!mounted) return;
    setState(() {});
    _startTicker();
  }

  Future<void> _leave() async {
    if (_leaving) return;
    _leaving = true;
    final active = _myActive;
    if (active != null && !_finished) {
      final elapsed = _elapsedSeconds;
      _timer?.cancel();
      _timer = null;
      _tickStart = null;
      _baseSeconds = elapsed.clamp(0, 24 * 3600);
      try {
        await _controller.updateActiveProgress(
          durationSeconds: _baseSeconds,
          stepIndex: _step,
          paused: true,
          persist: true,
        );
      } catch (_) {
        // The locally saved session is still recoverable after an unexpected error.
      }
    }
    if (!mounted) return;
    setState(() => _allowPop = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) Navigator.of(context).pop();
    });
  }

  Future<void> _changeStep(int next) async {
    if (_finished) return;
    setState(() => _step = _safeStep(next));
    final active = _myActive;
    if (active == null) return;
    try {
      await _controller.updateActiveProgress(
        durationSeconds: _elapsedSeconds,
        stepIndex: _step,
        paused: active.paused,
      );
    } catch (_) {
      // Step navigation is only a prompt change; the timer still works locally.
    }
  }

  Future<void> _updateMode({SessionLevel? level, CueMode? cue}) async {
    final active = _myActive;
    if (active == null || _finished) return;
    setState(() {
      _level = level ?? _level;
      _cue = cue ?? _cue;
    });
    await _controller.updateActiveProgress(
      durationSeconds: _elapsedSeconds,
      stepIndex: _step,
      level: level,
      cueMode: cue,
      persist: true,
    );
  }

  Future<void> _finish() async {
    final active = _myActive;
    if (active == null || _saving) return;
    final mood = await showModalBottomSheet<Mood>(
      context: context,
      isScrollControlled: true,
      builder: (_) => const _MoodSheet(),
    );
    if (mood == null || !mounted) return;
    final completed = mood == Mood.happy || mood == Mood.neutral;
    final elapsed = _elapsedSeconds.clamp(0, 24 * 3600);
    _timer?.cancel();
    _timer = null;
    _tickStart = null;
    _baseSeconds = elapsed;
    setState(() => _saving = true);
    try {
      await _controller.updateActiveProgress(
        durationSeconds: elapsed,
        stepIndex: _step,
        paused: true,
        persist: true,
      );
      await _controller.finishActive(completed: completed, mood: mood);
      if (!mounted) return;
      setState(() {
        _finished = true;
        _lastCompleted = completed;
        _lastMood = mood;
        _allowPop = true;
      });
    } catch (error) {
      if (mounted) showMessage(context, _cleanError(error));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  String _cleanError(Object error) =>
      error.toString().replaceFirst('FormatException: ', '');

  @override
  Widget build(BuildContext context) {
    final thisActive = _myActive;
    return PopScope(
      canPop: !_blocksPop || _allowPop,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _blocksPop) _leave();
      },
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            tooltip: _blocksPop ? '先暂停并返回' : '返回',
            onPressed: _blocksPop
                ? _leave
                : () => Navigator.of(context).maybePop(),
            icon: const Icon(Icons.arrow_back_rounded),
          ),
          title: Text(
            _intro
                ? '先看看玩法'
                : _finished
                ? '今天的小记录'
                : _activity.title,
          ),
          actions: [
            if (!_intro && !_finished && thisActive != null)
              Padding(
                padding: const EdgeInsets.only(right: 16),
                child: _TimerBadge(
                  seconds: _elapsedSeconds,
                  paused: thisActive.paused,
                ),
              ),
          ],
        ),
        body: SafeArea(
          top: false,
          child: _finished
              ? _FinishedView(
                  activity: _activity,
                  seconds: _baseSeconds,
                  completed: _lastCompleted,
                  mood: _lastMood,
                  onClose: () => Navigator.of(context).pop(),
                )
              : _intro
              ? _IntroView(
                  controller: _controller,
                  activity: _activity,
                  level: _level,
                  cue: _cue,
                  busy: _saving,
                  onLevel: (value) => setState(() => _level = value),
                  onCue: (value) => setState(() => _cue = value),
                  onStart: _start,
                )
              : thisActive == null
              ? _MissingSessionView(onClose: () => Navigator.of(context).pop())
              : _RunningView(
                  activity: _activity,
                  level: _level,
                  cue: _cue,
                  step: _step,
                  seconds: _elapsedSeconds,
                  paused: thisActive.paused,
                  busy: _saving,
                  onStep: _changeStep,
                  onMode: _updateMode,
                  onPause: _pause,
                  onResume: _resume,
                  onFinish: _finish,
                ),
        ),
      ),
    );
  }
}

class _IntroView extends StatelessWidget {
  const _IntroView({
    required this.controller,
    required this.activity,
    required this.level,
    required this.cue,
    required this.busy,
    required this.onLevel,
    required this.onCue,
    required this.onStart,
  });

  final AppController controller;
  final Activity activity;
  final SessionLevel level;
  final CueMode cue;
  final bool busy;
  final ValueChanged<SessionLevel> onLevel;
  final ValueChanged<CueMode> onCue;
  final Future<void> Function({required bool withFamily}) onStart;

  @override
  Widget build(BuildContext context) {
    final otherActive = controller.activeSession != null;
    final ageMismatch =
        controller.band != null && controller.band != activity.ageBand;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ActivityBadge(
                      iconName: activity.icon,
                      domain: activity.primaryFms,
                      size: 74,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            activity.title,
                            style: Theme.of(context).textTheme.headlineMedium,
                          ),
                          const SizedBox(height: 5),
                          Text(
                            '${activity.primaryCoordination} · 约 ${activity.estimatedMinutes} 分钟 · ${activity.ageBand.label}',
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              TagPill(
                                activity.primaryFms.label,
                                color: softColorFor(activity.primaryFms),
                              ),
                              TagPill(
                                activity.evidenceLabel,
                                color: const Color(0xFFF2EEF8),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                if (otherActive) ...[
                  const SizedBox(height: 14),
                  _Callout(
                    color: kPeach,
                    icon: Icons.pause_circle_outline_rounded,
                    title: '还有一项练习正在进行',
                    text: '请先回到“今日”页，点“继续”把它做完，或先把当前练习暂停。一次只记录一项，小脑袋更轻松。',
                  ),
                ],
                if (ageMismatch) ...[
                  const SizedBox(height: 14),
                  _Callout(
                    color: const Color(0xFFFFF4DC),
                    icon: Icons.info_outline_rounded,
                    title: '这是 ${activity.ageBand.label} 的玩法',
                    text:
                        '你家孩子目前是 ${controller.band!.label}。可以当成亲子小游戏试玩，但请由成人判断难度是否合适，不按大孩子的标准要求。',
                  ),
                ],
                const SizedBox(height: 14),
                AppCard(
                  color: const Color(0xFFFFFDF8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '玩之前，看看这三件事',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 12),
                      _InfoLine(
                        icon: Icons.place_outlined,
                        label: '空间',
                        value: activity.spaceLabel,
                      ),
                      _InfoLine(
                        icon: Icons.inventory_2_outlined,
                        label: '器材',
                        value: activity.equipment.isEmpty
                            ? '不需要特别器材，徒手或日常物品即可'
                            : activity.equipmentLabel,
                      ),
                      if (activity.equipmentAlternative.isNotEmpty)
                        _InfoLine(
                          icon: Icons.swap_horiz_rounded,
                          label: '安全替代',
                          value: activity.equipmentAlternative,
                        ),
                      _InfoLine(
                        icon: Icons.hearing_outlined,
                        label: '声音',
                        value: activity.soundLevel,
                      ),
                      _InfoLine(
                        icon: Icons.family_restroom_rounded,
                        label: '谁可以一起',
                        value: activity.canSolo
                            ? '孩子可以自己试试，也可以和家长一起'
                            : '需要成人协助。请选“和家长一起”，不要让孩子独自尝试',
                      ),
                    ],
                  ),
                ),
                if (_isQuietOrConflict(controller, activity)) ...[
                  const SizedBox(height: 10),
                  Text(
                    '小提示：今天的条件里设置了安静或坐着也能玩。这项玩法可能声音较大或需要起身，想换一个可回玩法库另选。',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
                const SizedBox(height: 16),
                SectionTitle('先选今天的做法'),
                const Text(
                  '没有标准难度。原版只是起点，想降低或挑战都由孩子今天的感受决定。',
                  style: TextStyle(fontSize: 13, height: 1.5),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: SessionLevel.values
                      .map(
                        (item) => ChoiceChip(
                          label: Text(item.label),
                          selected: level == item,
                          onSelected: busy ? null : (_) => onLevel(item),
                        ),
                      )
                      .toList(growable: false),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  children: CueMode.values
                      .map(
                        (item) => ChoiceChip(
                          label: Text(item.label),
                          selected: cue == item,
                          onSelected: busy ? null : (_) => onCue(item),
                        ),
                      )
                      .toList(growable: false),
                ),
                const SizedBox(height: 14),
                AppCard(
                  color: kMint,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        level.label,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        activity.instructionFor(level),
                        style: Theme.of(context).textTheme.bodyLarge,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        activity.levelTip(level),
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                SectionTitle('一步一步'),
                for (var i = 0; i < activity.steps.length; i++)
                  _StepLine(
                    number: i + 1,
                    text: activity.steps[i],
                    active: i == 0,
                  ),
                const SizedBox(height: 16),
                _Callout(
                  color: const Color(0xFFFFF4DC),
                  icon: Icons.health_and_safety_outlined,
                  title: '安全放在第一位',
                  text: '${activity.safety}\n\n${activity.stopConditions}',
                ),
                const SizedBox(height: 10),
                _Callout(
                  color: const Color(0xFFF4F1FA),
                  icon: Icons.school_outlined,
                  title: '它更侧重什么？',
                  text:
                      '${activity.designLabel}。${activity.evidenceBoundary}。\n\n这些玩法是给孩子多种动作体验的日常机会，不是医疗或康复处方，也不保证提高某种体能或视力。\n\n审核说明：${activity.reviewNote}',
                ),
                const SizedBox(height: 18),
                FilledButton.icon(
                  onPressed: busy || otherActive || !activity.canSolo
                      ? null
                      : () => onStart(withFamily: false),
                  icon: const Icon(Icons.directions_run_rounded),
                  label: Text(activity.canSolo ? '自己试试' : '需和家长一起'),
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: busy || otherActive
                      ? null
                      : () => onStart(withFamily: true),
                  icon: const Icon(Icons.family_restroom_rounded),
                  label: const Text('和家长一起'),
                ),
                const SizedBox(height: 8),
                Text(
                  '开始后计时由你决定：可以暂停、结束，也可以中途换难度或口令方式。不会按排名或打卡惩罚你。',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  bool _isQuietOrConflict(AppController controller, Activity activity) {
    final settings = controller.settings;
    if (settings == null) return false;
    if (settings.quietMode &&
        (activity.soundLevel.contains('较') ||
            activity.soundLevel.contains('大'))) {
      return true;
    }
    if (settings.seatOnly && !activity.soundLevel.contains('坐')) return true;
    return false;
  }
}

class _RunningView extends StatelessWidget {
  const _RunningView({
    required this.activity,
    required this.level,
    required this.cue,
    required this.step,
    required this.seconds,
    required this.paused,
    required this.busy,
    required this.onStep,
    required this.onMode,
    required this.onPause,
    required this.onResume,
    required this.onFinish,
  });

  final Activity activity;
  final SessionLevel level;
  final CueMode cue;
  final int step;
  final int seconds;
  final bool paused;
  final bool busy;
  final ValueChanged<int> onStep;
  final Future<void> Function({SessionLevel? level, CueMode? cue}) onMode;
  final Future<void> Function() onPause;
  final Future<void> Function() onResume;
  final Future<void> Function() onFinish;

  @override
  Widget build(BuildContext context) {
    final steps = activity.steps;
    final currentStep = steps.isEmpty
        ? activity.howToPlay
        : steps[step.clamp(0, steps.length - 1)];
    final targetSeconds = activity.estimatedMinutes * 60;
    final ratio = targetSeconds <= 0
        ? 0.0
        : (seconds / targetSeconds).clamp(0.0, 1.0);
    final reachedTarget = seconds >= targetSeconds;

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
            children: [
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 720),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (paused)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: _Callout(
                            color: kPeach,
                            icon: Icons.pause_circle_outline_rounded,
                            title: '已经暂停，慢慢来',
                            text: '计时和步骤都替你留着。休息好了，想继续的时候再按“继续”。',
                          ),
                        ),
                      AppCard(
                        color: Colors.white,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  cue == CueMode.listen
                                      ? Icons.record_voice_over_rounded
                                      : Icons.photo_library_outlined,
                                  color: kGreen,
                                  size: 22,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  cue == CueMode.listen
                                      ? '听口令 · 慢慢跟'
                                      : '看动作卡 · 慢慢跟',
                                  style: Theme.of(
                                    context,
                                  ).textTheme.titleMedium,
                                ),
                                const Spacer(),
                                Text(
                                  '${_formatTime(seconds)} / 约 ${activity.estimatedMinutes} 分钟',
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(9),
                              child: LinearProgressIndicator(
                                value: ratio,
                                minHeight: 8,
                                backgroundColor: kMint,
                                valueColor: AlwaysStoppedAnimation(
                                  reachedTarget ? kOrange : kGreen,
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              reachedTarget
                                  ? '已经到参考时长啦。做完眼前这一小步，想休息就可以休息。'
                                  : '不用盯着时间。做完一小步，就给自己一点掌声。',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      if (reachedTarget) ...[
                        const SizedBox(height: 10),
                        _Callout(
                          color: const Color(0xFFFFF4DC),
                          icon: Icons.celebration_outlined,
                          title: '到参考时长啦',
                          text: '时间只是参考，不是考试。现在结束很棒，想再试一小步也可以，但不必逞强。',
                        ),
                      ],
                      const SizedBox(height: 14),
                      if (cue == CueMode.listen)
                        AppCard(
                          color: kMint,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Text(
                                    '🔊',
                                    style: TextStyle(fontSize: 28),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    '今天的口令',
                                    style: Theme.of(
                                      context,
                                    ).textTheme.titleMedium,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Text(
                                activity.instructionFor(level),
                                style: Theme.of(
                                  context,
                                ).textTheme.titleLarge?.copyWith(height: 1.5),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                activity.levelTip(level),
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        )
                      else
                        AppCard(
                          color: const Color(0xFFFFF9EC),
                          child: Column(
                            children: [
                              Text(
                                steps.isEmpty
                                    ? '动作卡'
                                    : '第 ${step + 1} / ${steps.length} 步',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                              const SizedBox(height: 8),
                              AnimatedSwitcher(
                                duration: const Duration(milliseconds: 220),
                                child: ActivityBadge(
                                  key: ValueKey('${activity.id}-$step'),
                                  iconName: activity.icon,
                                  domain: activity.primaryFms,
                                  size: 104,
                                ),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                currentStep,
                                key: ValueKey('text-${activity.id}-$step'),
                                textAlign: TextAlign.center,
                                style: Theme.of(
                                  context,
                                ).textTheme.titleLarge?.copyWith(height: 1.5),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                '动作卡用大图标和小步骤帮孩子看懂，不是真人视频示范。家长可以先照着文字做给孩子看。',
                                textAlign: TextAlign.center,
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                              if (activity.canWithFamily) ...[
                                const SizedBox(height: 4),
                                const Text(
                                  '需要时请家长在旁边一起做，或用手势提醒。',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Color(0xFF65756E),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      const SizedBox(height: 12),
                      if (steps.isNotEmpty)
                        AppCard(
                          color: const Color(0xFFFBFDFB),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      currentStep,
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleMedium
                                          ?.copyWith(height: 1.45),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                '小步提示：${activity.lowerStep}',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                              if (step == steps.length - 1 &&
                                  steps.length > 1) ...[
                                const SizedBox(height: 4),
                                Text(
                                  '想多试一点：${activity.progressStep}',
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ],
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  if (steps.length > 1)
                                    TextButton(
                                      onPressed: paused || busy || step == 0
                                          ? null
                                          : () => onStep(step - 1),
                                      child: const Text('上一步'),
                                    ),
                                  const Spacer(),
                                  Text(
                                    '${step + 1} / ${steps.length}',
                                    style: Theme.of(
                                      context,
                                    ).textTheme.bodySmall,
                                  ),
                                  const Spacer(),
                                  if (steps.length > 1)
                                    TextButton(
                                      onPressed:
                                          paused ||
                                              busy ||
                                              step >= steps.length - 1
                                          ? null
                                          : () => onStep(step + 1),
                                      child: const Text('下一步'),
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: paused || busy
                                  ? null
                                  : () => _openModeSheet(context),
                              icon: const Icon(Icons.tune_rounded, size: 20),
                              label: Text(
                                '${level.label} · ${cue.label}',
                                overflow: TextOverflow.ellipsis,
                              ),
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size(0, 46),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                ),
                                textStyle: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      _Callout(
                        color: const Color(0xFFFFF4DC),
                        icon: Icons.health_and_safety_outlined,
                        title: '随时可以停',
                        text: activity.stopConditions,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        _BottomBar(
          paused: paused,
          busy: busy,
          onPause: onPause,
          onResume: onResume,
          onFinish: onFinish,
        ),
      ],
    );
  }

  Future<void> _openModeSheet(BuildContext context) async {
    await showModalBottomSheet<void>(
      context: context,
      builder: (_) => _ModeSheet(level: level, cue: cue, onMode: onMode),
    );
  }
}

class _ModeSheet extends StatefulWidget {
  const _ModeSheet({
    required this.level,
    required this.cue,
    required this.onMode,
  });

  final SessionLevel level;
  final CueMode cue;
  final Future<void> Function({SessionLevel? level, CueMode? cue}) onMode;

  @override
  State<_ModeSheet> createState() => _ModeSheetState();
}

class _ModeSheetState extends State<_ModeSheet> {
  late SessionLevel _level = widget.level;
  late CueMode _cue = widget.cue;
  bool _busy = false;

  Future<void> _apply() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await widget.onMode(level: _level, cue: _cue);
      if (mounted) Navigator.pop(context);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('$error')));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('随时调一调', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 4),
            const Text('换口令方式或难度不会打断计时，也不会被记成“做错”。'),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: SessionLevel.values
                  .map(
                    (item) => ChoiceChip(
                      label: Text(item.label),
                      selected: _level == item,
                      onSelected: _busy
                          ? null
                          : (_) => setState(() => _level = item),
                    ),
                  )
                  .toList(growable: false),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              children: CueMode.values
                  .map(
                    (item) => ChoiceChip(
                      label: Text(item.label),
                      selected: _cue == item,
                      onSelected: _busy
                          ? null
                          : (_) => setState(() => _cue = item),
                    ),
                  )
                  .toList(growable: false),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _busy ? null : _apply,
                child: const Text('用这个方式继续'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BottomBar extends StatelessWidget {
  const _BottomBar({
    required this.paused,
    required this.busy,
    required this.onPause,
    required this.onResume,
    required this.onFinish,
  });

  final bool paused;
  final bool busy;
  final Future<void> Function() onPause;
  final Future<void> Function() onResume;
  final Future<void> Function() onFinish;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
      decoration: BoxDecoration(
        color: Colors.white,
        border: const Border(top: BorderSide(color: Color(0xFFF0E8D9))),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, -3),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            Expanded(
              child: paused
                  ? OutlinedButton.icon(
                      onPressed: busy ? null : () => onResume(),
                      icon: const Icon(Icons.play_arrow_rounded),
                      label: const Text('继续'),
                    )
                  : OutlinedButton.icon(
                      onPressed: busy ? null : () => onPause(),
                      icon: const Icon(Icons.pause_rounded),
                      label: const Text('暂停'),
                    ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: FilledButton.icon(
                onPressed: busy ? null : () => onFinish(),
                icon: const Icon(Icons.flag_rounded),
                label: const Text('做完了'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MoodSheet extends StatelessWidget {
  const _MoodSheet();

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 6, 20, 22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('今天动完，感觉怎么样？', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 4),
            const Text('没有标准答案。开心、一般，或者今天不想再玩，都可以真实地说。'),
            const SizedBox(height: 12),
            _MoodTile(
              emoji: '😄',
              title: '玩了，感觉不错',
              subtitle: '记作完成',
              mood: Mood.happy,
            ),
            _MoodTile(
              emoji: '🙂',
              title: '有一点累，但完成了',
              subtitle: '记作完成',
              mood: Mood.neutral,
            ),
            _MoodTile(
              emoji: '🤗',
              title: '今天先不想再玩了',
              subtitle: '记作没有完成，不扣分',
              mood: Mood.notToday,
            ),
            _MoodTile(
              emoji: '🌙',
              title: '这次先到这里',
              subtitle: '记作中途停下，不扣分',
              mood: Mood.skipped,
            ),
          ],
        ),
      ),
    );
  }
}

class _MoodTile extends StatelessWidget {
  const _MoodTile({
    required this.emoji,
    required this.title,
    required this.subtitle,
    required this.mood,
  });

  final String emoji;
  final String title;
  final String subtitle;
  final Mood mood;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => Navigator.pop(context, mood),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: const Color(0xFFFFFDF8),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFFF0E8D9)),
          ),
          child: Row(
            children: [
              Text(emoji, style: const TextStyle(fontSize: 30)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: Theme.of(context).textTheme.titleMedium),
                    Text(
                      subtitle,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: Color(0xFF8A9892)),
            ],
          ),
        ),
      ),
    );
  }
}

class _FinishedView extends StatelessWidget {
  const _FinishedView({
    required this.activity,
    required this.seconds,
    required this.completed,
    required this.mood,
    required this.onClose,
  });

  final Activity activity;
  final int seconds;
  final bool completed;
  final Mood? mood;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final minutes = (seconds / 60).round();
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Column(
              children: [
                Text(
                  completed ? '🌟' : '🌙',
                  style: const TextStyle(fontSize: 76),
                ),
                const SizedBox(height: 10),
                Text(
                  completed ? '今天的这一小段完成啦' : '今天先到这里，也很好',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const SizedBox(height: 12),
                AppCard(
                  color: Colors.white,
                  child: Column(
                    children: [
                      Row(
                        children: [
                          ActivityBadge(
                            iconName: activity.icon,
                            domain: activity.primaryFms,
                            size: 50,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  activity.title,
                                  style: Theme.of(
                                    context,
                                  ).textTheme.titleMedium,
                                ),
                                Text(
                                  completed
                                      ? '记录了约 $minutes 分钟，还有你的真实感受：${mood?.label ?? '记下了'}'
                                      : '这次没有记作完成，但你愿意尝试、知道什么时候停下，本身就是重要的学习。',
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                const Text(
                  '不用和别人比，也不用每天都做到。休息一下，喝口水。下次想动的时候，再来选一个喜欢的。',
                  textAlign: TextAlign.center,
                  style: TextStyle(height: 1.6),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: onClose,
                    child: const Text('回到今日'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _MissingSessionView extends StatelessWidget {
  const _MissingSessionView({required this.onClose});

  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: EmptyHint(
          icon: Icons.history_toggle_off_rounded,
          title: '这次练习已经结束了',
          message: '记录已经保存。可以回到今日，再选一个新的玩法或休息一下。',
          action: FilledButton(onPressed: onClose, child: const Text('回到今日')),
        ),
      ),
    );
  }
}

class _TimerBadge extends StatelessWidget {
  const _TimerBadge({required this.seconds, required this.paused});

  final int seconds;
  final bool paused;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
      decoration: BoxDecoration(
        color: paused ? kPeach : kMint,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            paused ? Icons.pause_rounded : Icons.timer_outlined,
            size: 17,
            color: kInk,
          ),
          const SizedBox(width: 4),
          Text(
            paused ? '暂停 ${_formatTime(seconds)}' : _formatTime(seconds),
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: kInk,
            ),
          ),
        ],
      ),
    );
  }
}

class _Callout extends StatelessWidget {
  const _Callout({
    required this.color,
    required this.icon,
    required this.title,
    required this.text,
  });

  final Color color;
  final IconData icon;
  final String title;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 23, color: kInk),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 3),
                Text(text, style: Theme.of(context).textTheme.bodyMedium),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoLine extends StatelessWidget {
  const _InfoLine({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: kGreen),
          const SizedBox(width: 8),
          SizedBox(
            width: 76,
            child: Text(
              label,
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
          Expanded(
            child: Text(value, style: Theme.of(context).textTheme.bodyMedium),
          ),
        ],
      ),
    );
  }
}

class _StepLine extends StatelessWidget {
  const _StepLine({
    required this.number,
    required this.text,
    required this.active,
  });

  final int number;
  final String text;
  final bool active;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 26,
            height: 26,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: active ? kGreen : kMint,
              shape: BoxShape.circle,
            ),
            child: Text(
              '$number',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: active ? Colors.white : kInk,
              ),
            ),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Text(text, style: Theme.of(context).textTheme.bodyMedium),
          ),
        ],
      ),
    );
  }
}

String _formatTime(int seconds) {
  final safe = seconds < 0 ? 0 : seconds;
  final minutes = safe ~/ 60;
  final remain = safe % 60;
  return '${minutes.toString().padLeft(2, '0')}:${remain.toString().padLeft(2, '0')}';
}
