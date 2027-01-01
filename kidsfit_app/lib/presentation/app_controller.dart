import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../data/local_store.dart';
import '../domain/activity.dart';
import '../domain/models.dart';
import '../domain/plan_engine.dart';
import '../domain/report_builder.dart';
import '../services/family_backup.dart';
import '../services/local_archive.dart';
import '../services/parent_pin.dart';
import '../services/sound_service.dart';

const consentVersion = 'kidsfit-consent-v1';

class AppController extends ChangeNotifier {
  AppController({
    required this.store,
    required this.archive,
    required this.catalog,
    DateTime Function()? clock,
    PlanEngine? planEngine,
    ReportBuilder? reportBuilder,
    SoundService? sounds,
  }) : _clock = clock ?? DateTime.now,
       _planEngine = planEngine ?? const PlanEngine(),
       _reportBuilder = reportBuilder ?? const ReportBuilder(),
       _sounds = sounds ?? const PlatformSoundService(),
       _backup = FamilyBackupCodec(archive);

  final KidsFitStore store;
  final ArchiveService archive;
  final ActivityCatalog catalog;
  final DateTime Function() _clock;
  final PlanEngine _planEngine;
  final ReportBuilder _reportBuilder;
  final FamilyBackupCodec _backup;
  final SoundService _sounds;

  static const _pinKey = 'parent_pin_v1';
  static const _pinGuardKey = 'parent_pin_guard_v1';
  static const _activeChildKey = 'active_child_id';
  static const _soundKey = 'sound_enabled_v1';

  bool _ready = false;
  String? bootstrapError;
  ChildProfile? _child;
  ChildSettings? _settings;
  ConsentRecord? _consent;
  DailyPlan? _plan;
  SessionRecord? _activeSession;
  List<SessionRecord> _sessions = const [];
  List<OutdoorLog> _outdoorLogs = const [];
  List<VisitRecord> _visits = const [];
  Map<String, List<VisitAttachment>> _attachments = const {};
  List<ChildProfile> _children = const [];
  bool _needsOnboarding = false;
  bool _parentPinConfigured = false;
  bool _parentUnlocked = false;
  int _idCounter = 0;
  bool _soundEnabled = true;

  bool get ready => _ready;
  bool get needsOnboarding => _needsOnboarding;
  ChildProfile? get child => _child;
  List<ChildProfile> get children => _children;
  bool get hasParentPin => _parentPinConfigured;
  bool get parentUnlocked => _parentUnlocked;
  ChildSettings? get settings => _settings;
  ConsentRecord? get consent => _consent;
  bool get hasActiveConsent => _consent != null;
  DailyPlan? get plan => _plan;
  SessionRecord? get activeSession => _activeSession;
  List<SessionRecord> get sessions => _sessions;
  List<OutdoorLog> get outdoorLogs => _outdoorLogs;
  List<VisitRecord> get visits => _visits;
  Map<String, List<VisitAttachment>> get attachments => _attachments;
  bool get soundEnabled => _soundEnabled;
  DateTime get now => _clock();
  // 注入时钟可让流程测试在同一时刻连续创建记录；序号后缀保证本地主键不碰撞。
  String _newId(String prefix, DateTime at) =>
      '$prefix-${at.microsecondsSinceEpoch}-${_idCounter++}';
  AgeBand? get band => _child?.ageBand(now);

  static Future<AppController> bootstrap() async {
    final store = await KidsFitStore.open();
    final archive = await ArchiveService.create();
    final raw = await rootBundle.loadString('assets/content/activities.json');
    final controller = AppController(
      store: store,
      archive: archive,
      catalog: ActivityCatalog.fromJsonString(raw),
    );
    await controller.initialize();
    return controller;
  }

  Future<void> initialize() async {
    try {
      _soundEnabled = await store.readMeta(_soundKey) != 'false';
      final children = await store.children();
      _children = children;
      _parentPinConfigured = await store.readMeta(_pinKey) != null;
      _parentUnlocked = false;
      if (children.isEmpty) {
        if (_parentPinConfigured) {
          await store.deleteMeta(_pinKey);
          await store.deleteMeta(_pinGuardKey);
          _parentPinConfigured = false;
        }
        await store.deleteMeta(_activeChildKey);
        _needsOnboarding = true;
        _ready = true;
        notifyListeners();
        return;
      }
      final activeId = await store.readMeta(_activeChildKey);
      _child =
          children.where((item) => item.id == activeId).firstOrNull ??
          children.first;
      _needsOnboarding = false;
      await _reload();
      _ready = true;
      notifyListeners();
    } catch (error) {
      bootstrapError = '本地数据初始化失败：$error';
      _ready = true;
      notifyListeners();
    }
  }

  void _requireParent() {
    if (!_parentUnlocked) {
      throw const FormatException('请先由家长解锁家长页。');
    }
  }

  Future<void> setSoundEnabled(bool enabled) async {
    if (_soundEnabled == enabled) return;
    await store.writeMeta(_soundKey, enabled ? 'true' : 'false');
    _soundEnabled = enabled;
    notifyListeners();
  }

  /// Plays a short cue when enabled. Sound failures are always non-fatal.
  Future<bool> playSound(SoundCue cue) async {
    if (!_soundEnabled) return false;
    try {
      return await _sounds.play(cue);
    } catch (_) {
      return false;
    }
  }

  Future<void> _clearParentPin() async {
    await store.deleteMeta(_pinKey);
    await store.deleteMeta(_pinGuardKey);
    _parentPinConfigured = false;
  }

  void _resetCurrentChild() {
    _child = null;
    _settings = null;
    _consent = null;
    _plan = null;
    _activeSession = null;
    _sessions = const [];
    _outdoorLogs = const [];
    _visits = const [];
    _attachments = const {};
  }

  Future<String?> setUpParentPin(String pin) async {
    if (_parentPinConfigured && !_parentUnlocked) return '请先解锁家长页后再修改 PIN。';
    final message = ParentPin.validationMessage(pin);
    if (message != null) return message;
    await store.writeMeta(_pinKey, ParentPin.create(pin).encode());
    await store.writeMeta(_pinGuardKey, const ParentPinGuard().encode());
    _parentPinConfigured = true;
    _parentUnlocked = true;
    notifyListeners();
    return null;
  }

  Future<PinCheck> verifyParentPin(String pin) async {
    final encoded = await store.readMeta(_pinKey);
    final record = encoded == null ? null : ParentPin.tryDecode(encoded);
    if (record == null) return PinCheck.unavailable();
    final current = now;
    final guard = ParentPinGuard.tryDecode(await store.readMeta(_pinGuardKey));
    if (guard.isLocked(current)) {
      return PinCheck.locked(guard.remainingSeconds(current));
    }
    if (record.verifies(pin)) {
      await store.writeMeta(_pinGuardKey, const ParentPinGuard().encode());
      _parentUnlocked = true;
      notifyListeners();
      return PinCheck.ok();
    }
    final failed = guard.failedAttempts + 1;
    if (failed >= ParentPin.maxAttempts) {
      await store.writeMeta(
        _pinGuardKey,
        ParentPinGuard(
          lockedUntil: current.add(ParentPin.lockDuration),
        ).encode(),
      );
      return PinCheck.locked(ParentPin.lockDuration.inSeconds);
    }
    await store.writeMeta(
      _pinGuardKey,
      ParentPinGuard(failedAttempts: failed).encode(),
    );
    return PinCheck.wrong(ParentPin.maxAttempts - failed);
  }

  void lockParent({bool notify = true}) {
    _parentUnlocked = false;
    if (notify) notifyListeners();
  }

  Future<void> _reload({bool regeneratePlan = false}) async {
    final child = _child;
    if (child == null) return;
    _settings =
        await store.settingsFor(child.id) ??
        ChildSettings.defaults(band ?? AgeBand.age9to12);
    _consent = await store.activeConsent(child.id);
    _sessions = await store.sessionsFor(child.id);
    _outdoorLogs = await store.outdoorLogsFor(child.id);
    _visits = await store.visitsFor(child.id);
    _activeSession = await store.activeSessionFor(child.id);
    final attachments = <String, List<VisitAttachment>>{};
    for (final visit in _visits) {
      attachments[visit.id] = await store.attachmentsForVisit(visit.id);
    }
    _attachments = attachments;
    await _loadPlan(regenerate: regeneratePlan);
  }

  Future<void> _loadPlan({bool regenerate = false}) async {
    final child = _child;
    final settings = _settings;
    final band = this.band;
    if (child == null || settings == null || band == null) {
      _plan = null;
      return;
    }
    final today = now;
    final day = localDayOf(today);
    final skips = await store.planSkipsFor(child.id, day);
    if (regenerate) await store.clearPlanForDate(child.id, day);
    final saved = await store.dailyPlanFor(child.id, day);
    final sessions = await store.sessionsFor(child.id);
    final recentCutoff = localDayOf(today.subtract(const Duration(days: 6)));
    final recent = sessions
        .where(
          (session) =>
              session.completed &&
              session.localDay.compareTo(recentCutoff) >= 0 &&
              session.localDay.compareTo(day) <= 0,
        )
        .toList(growable: false);
    final todaySessions = sessions
        .where((session) => session.localDay == day)
        .toList(growable: false);
    DailyPlan plan;
    if (saved != null) {
      plan = _planEngine.build(
        childId: child.id,
        catalog: catalog,
        band: band,
        settings: settings,
        today: today,
        recentSessions: recent,
        todaySessions: todaySessions,
        skips: skips,
        presetActivityIds: saved.activityIds,
      );
      if (plan.isPreset || plan.daySkipped) {
        _plan = plan;
        return;
      }
    }
    plan = _planEngine.build(
      childId: child.id,
      catalog: catalog,
      band: band,
      settings: settings,
      today: today,
      recentSessions: recent,
      todaySessions: todaySessions,
      skips: skips,
    );
    if (!plan.daySkipped && plan.items.isNotEmpty) {
      await store.saveDailyPlan(
        DailyPlanRecord(
          childId: child.id,
          planDate: day,
          ruleVersion: planRuleVersion,
          activityIds: plan.items
              .map((item) => item.activity.id)
              .toList(growable: false),
          generatedAt: today,
        ),
      );
    }
    _plan = plan;
  }

  Future<void> refresh({bool regeneratePlan = false}) async {
    try {
      await _reload(regeneratePlan: regeneratePlan);
      notifyListeners();
    } catch (error) {
      bootstrapError = '刷新失败：$error';
      notifyListeners();
      rethrow;
    }
  }

  Future<String?> createChild({
    required String nickname,
    required int birthYear,
    required int birthMonth,
    required bool consentAccepted,
    String? parentPin,
  }) async {
    final trimmed = nickname.trim();
    if (trimmed.isEmpty || trimmed.length > 12) return '请填写 1–12 个字的昵称。';
    if (!consentAccepted) return '需要监护人阅读并同意知情说明后才能建立档案。';
    if (_children.isNotEmpty) _requireParent();
    final today = now;
    final band = ageBandFor(
      birthYear: birthYear,
      birthMonth: birthMonth,
      today: today,
    );
    if (band == null) return '当前版本支持已满 3 周岁且未满 13 周岁的儿童。';
    final needsPin = !_parentPinConfigured;
    if (needsPin) {
      final pinMessage = ParentPin.validationMessage(parentPin ?? '');
      if (pinMessage != null) return pinMessage;
    }
    final id = _newId('child', today);
    final profile = ChildProfile(
      id: id,
      nickname: trimmed,
      avatar: 'sun',
      birthYear: birthYear,
      birthMonth: birthMonth,
      createdAt: today,
    );
    if (needsPin) {
      // Store the gate before the child row: if writing the PIN fails, no
      // half-created profile is left behind. If the child insert fails, the
      // catch block removes the newly written PIN.
      await store.writeMeta(_pinKey, ParentPin.create(parentPin!).encode());
      await store.writeMeta(_pinGuardKey, const ParentPinGuard().encode());
      _parentPinConfigured = true;
    }
    try {
      await store.createChildWithConsent(
        profile,
        ChildSettings.defaults(band),
        ConsentRecord(childId: id, version: consentVersion, acceptedAt: today),
      );
    } catch (_) {
      if (needsPin) await _clearParentPin();
      rethrow;
    }
    _child = profile;
    _children = await store.children();
    await store.writeMeta(_activeChildKey, id);
    _parentUnlocked = true;
    _needsOnboarding = false;
    await _reload();
    notifyListeners();
    return null;
  }

  Future<String?> switchChild(String childId) async {
    _requireParent();
    final target = _children.where((item) => item.id == childId).firstOrNull;
    if (target == null) return '找不到这个儿童档案。';
    _child = target;
    await store.writeMeta(_activeChildKey, target.id);
    await _reload();
    notifyListeners();
    return null;
  }

  Future<String?> updateChildProfile({
    required String childId,
    required String nickname,
    required int birthYear,
    required int birthMonth,
  }) async {
    _requireParent();
    final trimmed = nickname.trim();
    if (trimmed.isEmpty || trimmed.length > 12) return '请填写 1–12 个字的昵称。';
    final band = ageBandFor(
      birthYear: birthYear,
      birthMonth: birthMonth,
      today: now,
    );
    if (band == null) return '当前版本支持已满 3 周岁且未满 13 周岁的儿童。';
    final target = _children.where((item) => item.id == childId).firstOrNull;
    if (target == null) return '找不到这个儿童档案。';
    final updated = target.copyWith(
      nickname: trimmed,
      birthYear: birthYear,
      birthMonth: birthMonth,
    );
    await store.saveChild(
      updated,
      await store.settingsFor(target.id) ?? ChildSettings.defaults(band),
    );
    _children = await store.children();
    _child = updated;
    await _reload(regeneratePlan: true);
    notifyListeners();
    return null;
  }

  Future<void> acceptConsent() async {
    final child = _child;
    // 已有有效同意时不重复记一条；撤回后再次同意才会新增一条审计记录。
    if (child == null || hasActiveConsent) return;
    _consent = await store.addConsent(
      ConsentRecord(
        childId: child.id,
        version: consentVersion,
        acceptedAt: now,
      ),
    );
    notifyListeners();
  }

  Future<void> withdrawConsent() async {
    final current = _consent;
    if (current?.id == null) return;
    await store.withdrawConsent(current!.id!, now);
    _consent = await store.activeConsent(current.childId);
    notifyListeners();
  }

  void _requireConsent() {
    if (!hasActiveConsent) {
      throw const FormatException('监护人已撤回当前同意；请先重新阅读并同意后再记录。');
    }
  }

  Future<void> updateSettings(ChildSettings next) async {
    _requireParent();
    final child = _child;
    if (child == null) return;
    final normalized = next.normalized();
    await store.saveSettings(child.id, normalized);
    _settings = normalized;
    await store.clearPlanForDate(child.id, localDayOf(now));
    await refresh(regeneratePlan: false);
  }

  Future<void> skipActivity(Activity activity) async {
    final child = _child;
    if (child == null) return;
    final today = now;
    final day = localDayOf(today);
    await store.addPlanSkip(
      PlanSkip(
        childId: child.id,
        planDate: day,
        activityId: activity.id,
        createdAt: today,
      ),
    );
    await store.clearPlanForDate(child.id, day);
    await refresh(regeneratePlan: false);
  }

  Future<void> skipWholeDay() async {
    final child = _child;
    if (child == null) return;
    final today = now;
    final day = localDayOf(today);
    await store.addPlanSkip(
      PlanSkip(childId: child.id, planDate: day, createdAt: today),
    );
    await store.clearPlanForDate(child.id, day);
    await refresh(regeneratePlan: false);
  }

  Future<void> undoSkipWholeDay() async {
    final child = _child;
    if (child == null) return;
    final day = localDayOf(now);
    await store.clearDaySkip(child.id, day);
    await refresh(regeneratePlan: false);
  }

  Future<SessionRecord> startActivity(
    Activity activity, {
    required SessionLevel level,
    required CueMode cueMode,
    required bool withFamily,
    bool selectedByChild = false,
  }) async {
    _requireConsent();
    final child = _child;
    final settings = _settings;
    if (child == null || settings == null) {
      throw const FormatException('档案尚未准备好。');
    }
    if (_activeSession != null) {
      throw const FormatException('还有一项未休息的练习，请先回到那项练习。');
    }
    if (withFamily && !activity.canWithFamily) {
      throw const FormatException('这项玩法需要成人协助，亲子模式可以由家长带着完成。');
    }
    if (!withFamily && !activity.canSolo) {
      throw FormatException(activity.skipReason ?? '这项玩法需要成人协助，请选择“和家长一起”。');
    }
    if (level == SessionLevel.challenge &&
        (settings.seatOnly || settings.quietMode)) {
      // 难度可以选，但安全条件限制下不自动推荐挑战；孩子仍可在没有冲突时选择。
    }
    final started = now;
    final session = SessionRecord(
      id: _newId('session', started),
      childId: child.id,
      activityId: activity.id,
      startedAt: started,
      localDay: localDayOf(started),
      level: level,
      cueMode: cueMode,
      withFamily: withFamily,
      selectedByChild: selectedByChild,
    );
    await store.abandonOtherActiveSessions(child.id);
    await store.saveSession(session);
    _activeSession = session;
    notifyListeners();
    return session;
  }

  Future<void> updateActiveProgress({
    int? durationSeconds,
    int? stepIndex,
    bool? paused,
    SessionLevel? level,
    CueMode? cueMode,
    bool persist = false,
  }) async {
    final current = _activeSession;
    if (current == null) return;
    final next = SessionRecord(
      id: current.id,
      childId: current.childId,
      activityId: current.activityId,
      startedAt: current.startedAt,
      endedAt: current.endedAt,
      localDay: current.localDay,
      durationSeconds: durationSeconds ?? current.durationSeconds,
      level: level ?? current.level,
      cueMode: cueMode ?? current.cueMode,
      withFamily: current.withFamily,
      selectedByChild: current.selectedByChild,
      completed: current.completed,
      mood: current.mood,
      stepIndex: stepIndex ?? current.stepIndex,
      paused: paused ?? current.paused,
    );
    _activeSession = next;
    if (persist) {
      await store.saveSession(next);
    }
    notifyListeners();
  }

  Future<void> persistActive() async {
    final current = _activeSession;
    if (current != null) await store.saveSession(current);
  }

  Future<void> finishActive({required bool completed, Mood? mood}) async {
    final current = _activeSession;
    if (current == null) return;
    final ended = current.copyWith(
      endedAt: now,
      completed: completed,
      mood: mood,
      paused: true,
    );
    await store.saveSession(ended);
    _activeSession = null;
    await _reload();
    notifyListeners();
  }

  Future<void> discardActive() async {
    final current = _activeSession;
    if (current == null) return;
    await store.deleteSession(current.id);
    _activeSession = null;
    await refresh(regeneratePlan: false);
  }

  Future<void> addOutdoorLog({
    required String occurredOn,
    required int minutes,
    required String scene,
    String note = '',
  }) async {
    _requireConsent();
    final child = _child;
    if (child == null) return;
    if (DateTime.tryParse(occurredOn) == null) {
      throw const FormatException('请选择户外活动日期。');
    }
    if (minutes < 1 || minutes > 300) {
      throw const FormatException('户外时间请填写 1–300 分钟。');
    }
    if (scene.trim().isEmpty) throw const FormatException('请选择或填写户外场景。');
    final created = now;
    await store.addOutdoorLog(
      OutdoorLog(
        id: _newId('outdoor', created),
        childId: child.id,
        occurredOn: occurredOn,
        minutes: minutes,
        scene: scene.trim(),
        note: note.trim(),
        createdAt: created,
      ),
    );
    await refresh();
  }

  Future<void> deleteOutdoorLog(String id) async {
    _requireConsent();
    await store.deleteOutdoorLog(id);
    await refresh();
  }

  ReportSummary report({int rangeDays = 7}) => _reportBuilder.build(
    catalog: catalog,
    childId: _child?.id ?? '',
    sessions: _sessions,
    outdoorLogs: _outdoorLogs,
    endDate: now,
    rangeDays: rangeDays,
    outdoorGoalMinutes: _settings?.outdoorGoalMinutes,
  );

  Future<void> saveVisitRecord({
    String? id,
    required String visitDate,
    required String institution,
    required String clinician,
    required String sourceType,
    required String summary,
    required bool reviewed,
  }) async {
    _requireConsent();
    final child = _child;
    if (child == null) return;
    if (DateTime.tryParse(visitDate) == null) {
      throw const FormatException('请填写正确的就诊日期（YYYY-MM-DD）。');
    }
    if (summary.trim().isEmpty) throw const FormatException('请填写本次就诊记录摘要。');
    final timestamp = now;
    await store.saveVisit(
      VisitRecord(
        id: id ?? _newId('visit', timestamp),
        childId: child.id,
        visitDate: visitDate,
        institution: institution.trim(),
        clinician: clinician.trim(),
        sourceType: sourceType.trim(),
        summary: summary.trim(),
        reviewed: reviewed,
        createdAt:
            _visits.where((visit) => visit.id == id).firstOrNull?.createdAt ??
            timestamp,
        updatedAt: timestamp,
      ),
    );
    await refresh();
  }

  Future<void> deleteVisitRecord(String id) async {
    _requireConsent();
    await archive.deleteVisitAttachments(id);
    await store.deleteVisit(id);
    await refresh();
  }

  Future<void> addVisitAttachment({
    required String visitId,
    required File source,
    required String originalName,
  }) async {
    _requireConsent();
    final child = _child;
    if (child == null) throw const FormatException('还没有可保存的儿童档案。');
    final created = now;
    final attachment = await archive.storeAttachment(
      childId: child.id,
      source: source,
      visitId: visitId,
      attachmentId: _newId('attachment', created),
      originalName: originalName,
      createdAt: created,
    );
    await store.saveAttachment(attachment);
    await refresh();
  }

  Future<void> removeVisitAttachment(VisitAttachment attachment) async {
    _requireConsent();
    await archive.deleteAttachment(attachment.visitId, attachment.fileName);
    await store.deleteAttachmentRow(attachment.id);
    await refresh();
  }

  Future<File> exportSnapshot() async {
    final child = _child;
    final settings = _settings;
    if (child == null || settings == null) {
      throw const FormatException('还没有可导出的档案。');
    }
    if (!hasActiveConsent) throw const FormatException('撤回同意后不再新增导出；你可以先重新同意。');
    final consents = await store.consentsFor(child.id);
    return archive.exportSnapshot(
      child: child,
      settings: settings,
      consents: consents,
      sessions: _sessions,
      outdoorLogs: _outdoorLogs,
      visits: _visits,
      attachmentsByVisit: _attachments,
      catalogVersion: catalog.packVersion,
      exportedAt: now,
    );
  }

  Future<File> exportFamilyBackup({String? destinationPath}) async {
    _requireParent();
    if (_children.isEmpty) throw const FormatException('还没有可导出的家庭档案。');
    if (!hasActiveConsent) {
      throw const FormatException('当前孩子已撤回同意，暂不生成新的备份；可先重新同意，或联系平台行使删除权。');
    }
    return _backup.exportFamily(
      data: await store.exportFamilyData(),
      catalogVersion: catalog.packVersion,
      exportedAt: now,
      destinationPath: destinationPath,
    );
  }

  Future<void> importFamilyBackup(File source) async {
    _requireParent();
    await _backup.restoreFamily(source, store.replaceFamilyData);
    final children = await store.children();
    _children = children;
    _child = children.first;
    await store.writeMeta(_activeChildKey, _child!.id);
    _needsOnboarding = false;
    _parentUnlocked = true;
    await _reload(regeneratePlan: true);
    notifyListeners();
  }

  Future<void> deleteAllFamilyData() async {
    _requireParent();
    await store.deleteAllChildren();
    await archive.deleteAllUserFiles();
    await _clearParentPin();
    await store.deleteMeta(_activeChildKey);
    _children = const [];
    _resetCurrentChild();
    _needsOnboarding = true;
    _parentUnlocked = false;
    notifyListeners();
  }

  Future<void> deleteCurrentChild() async {
    _requireParent();
    final child = _child;
    if (child == null) return;
    await store.deleteChild(child.id);
    await archive.deleteChildData(child.id);
    final children = await store.children();
    _children = children;
    if (children.isEmpty) {
      await _clearParentPin();
      await store.deleteMeta(_activeChildKey);
      _resetCurrentChild();
      _needsOnboarding = true;
      _parentUnlocked = false;
    } else {
      // A deletion is a parent action. Keep the gate open so the parent can
      // finish managing the family, and land on the next child.
      _child = children.first;
      await store.writeMeta(_activeChildKey, children.first.id);
      await _reload(regeneratePlan: false);
    }
    notifyListeners();
  }

  @override
  void dispose() {
    store.close();
    super.dispose();
  }
}
