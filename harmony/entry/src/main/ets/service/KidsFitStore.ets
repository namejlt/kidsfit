import { common } from '@kit.AbilityKit';
import { preferences } from '@kit.ArkData';
import { util } from '@kit.ArkTS';
import { todayKey, durationMinutes } from '../common/DateUtils';
import {
  Activity,
  ActivityCatalog,
  AppSettings,
  AppSnapshot,
  createEmptySnapshot,
  createPlanState,
  CueModeIds,
  defaultMinutesForBand,
  defaultSettings,
  FinishResult,
  isCompletedMood,
  isSupportedAgeBand,
  isSupportedCue,
  isSupportedLevel,
  isSupportedMood,
  PlanItem,
  PlanState,
  resultOf,
  SessionLevelIds,
  SessionRecord,
  StorageKeys,
  StoreOptions,
  StoreResult,
  TrainingSession
} from '../model/Models';
import { buildDailyPlan } from './Planner';

const PREFERENCES_NAME: string = 'kidsfit_preferences';
const MAX_SESSIONS: number = 120;
const MAX_NICKNAME_LENGTH: number = 12;

export class KidsFitStore {
  private pref: preferences.Preferences | null = null;
  private initialized: boolean = false;
  private initializing: Promise<void> | null = null;
  private activities: Activity[] = [];
  private catalogVersion: string = '';
  private catalogReviewStatus: string = '';
  private catalogNote: string = '';
  private settings: AppSettings = defaultSettings();
  private sessions: SessionRecord[] = [];
  private active: TrainingSession | null = null;
  private planState: PlanState = createPlanState('');

  async init(context: common.UIAbilityContext): Promise<void> {
    if (this.initialized) {
      return;
    }
    if (this.initializing === null) {
      this.initializing = this.loadState(context);
    }
    try {
      await this.initializing;
      this.initialized = true;
    } catch (error) {
      // A failed first load must not stay cached forever; the page shows a retry action.
      this.initializing = null;
      throw error as Error;
    }
  }

  isInitialized(): boolean {
    return this.initialized;
  }

  getSettings(): AppSettings {
    return this.settings;
  }

  findActivity(activityId: string): Activity | null {
    for (let index: number = 0; index < this.activities.length; index++) {
      if (this.activities[index].id === activityId) {
        return this.activities[index];
      }
    }
    return null;
  }

  getSnapshot(): AppSnapshot {
    this.rolloverIfNeeded();
    const snapshot: AppSnapshot = createEmptySnapshot();
    const today: string = todayKey();
    const currentBand: string = this.settings.ageBand;
    const completedIds: string[] = [];
    let todaySeconds: number = 0;

    for (let index: number = 0; index < this.sessions.length; index++) {
      const record: SessionRecord = this.sessions[index];
      if (record.dateKey === today && record.completed) {
        todaySeconds += record.elapsedSeconds;
        if (record.ageBand === currentBand && !this.includesId(completedIds, record.activityId)) {
          completedIds.push(record.activityId);
        }
      }
    }

    snapshot.settings = {
      nickname: this.settings.nickname,
      ageBand: this.settings.ageBand,
      dailyMinutes: this.settings.dailyMinutes,
      soundEnabled: this.settings.soundEnabled
    };
    snapshot.activities = this.activities;
    snapshot.planItems = buildDailyPlan(
      this.activities,
      currentBand,
      today,
      this.planState.excludedIds,
      completedIds
    );
    snapshot.todayMinutes = durationMinutes(todaySeconds);
    snapshot.targetMinutes = this.settings.dailyMinutes;
    snapshot.planSkippedToday = this.planState.skippedDay;
    snapshot.active = this.active;
    snapshot.catalogVersion = this.catalogVersion;
    snapshot.catalogReviewStatus = this.catalogReviewStatus;
    snapshot.catalogNote = this.catalogNote;
    return snapshot;
  }

  async startSession(activityId: string, options: StoreOptions): Promise<StoreResult> {
    this.rolloverIfNeeded();
    const activity: Activity | null = this.findActivity(activityId);
    if (activity === null) {
      return resultOf(false, '没有找到这个玩法，再选一个吧');
    }
    if (this.active !== null) {
      if (this.active.activityId === activity.id) {
        return resultOf(true, '这项练习还在等你');
      }
      return resultOf(false, '先把正在练的那项完成，再开始新的约定哦');
    }
    if (!options.withFamily && !activity.canSolo) {
      return resultOf(false, '这个玩法需要和家长一起哦');
    }
    if (options.withFamily && !activity.canWithFamily) {
      return resultOf(false, '这个玩法更适合自己试试');
    }

    const now: number = Date.now();
    const level: string = isSupportedLevel(options.level) ? options.level : SessionLevelIds.BASE;
    const cueMode: string = isSupportedCue(options.cueMode) ? options.cueMode : CueModeIds.LISTEN;
    this.active = {
      id: 'session-' + now.toString(),
      activityId: activity.id,
      activityTitle: activity.title,
      ageBand: activity.ageBand,
      plannedMinutes: activity.estimatedMinutes,
      dateKey: todayKey(),
      startedAt: now,
      updatedAt: now,
      elapsedSeconds: 0,
      level: level,
      cueMode: cueMode,
      withFamily: options.withFamily,
      stepIndex: 0,
      paused: false
    };
    await this.persistActive();
    return resultOf(true, '开始啦，按自己的节奏来');
  }

  async saveActiveProgress(elapsedSeconds: number, stepIndex: number): Promise<void> {
    if (this.active === null) {
      return;
    }
    this.active.elapsedSeconds = Math.max(0, Math.floor(elapsedSeconds));
    this.active.stepIndex = this.clampStep(this.active.activityId, stepIndex);
    this.active.updatedAt = Date.now();
    await this.persistActive();
  }

  async pauseActive(elapsedSeconds: number): Promise<void> {
    if (this.active === null) {
      return;
    }
    this.active.elapsedSeconds = Math.max(0, Math.floor(elapsedSeconds));
    this.active.paused = true;
    this.active.updatedAt = Date.now();
    await this.persistActive();
  }

  async resumeActive(): Promise<void> {
    if (this.active === null) {
      return;
    }
    this.active.paused = false;
    this.active.updatedAt = Date.now();
    await this.persistActive();
  }

  async changeActiveMode(level: string, cueMode: string, elapsedSeconds: number): Promise<void> {
    if (this.active === null) {
      return;
    }
    if (isSupportedLevel(level)) {
      this.active.level = level;
    }
    if (isSupportedCue(cueMode)) {
      this.active.cueMode = cueMode;
    }
    this.active.elapsedSeconds = Math.max(0, Math.floor(elapsedSeconds));
    this.active.updatedAt = Date.now();
    await this.persistActive();
  }

  async finishActive(mood: string, elapsedSeconds: number): Promise<FinishResult> {
    if (!isSupportedMood(mood)) {
      return {
        ok: false,
        message: '先选一个现在的心情吧',
        record: null
      };
    }
    if (this.active === null) {
      return {
        ok: false,
        message: '这项练习已经结束啦',
        record: null
      };
    }

    const activeSession: TrainingSession = this.active;
    const finishedAt: number = Date.now();
    const record: SessionRecord = {
      id: activeSession.id,
      activityId: activeSession.activityId,
      activityTitle: activeSession.activityTitle,
      ageBand: activeSession.ageBand,
      dateKey: activeSession.dateKey,
      startedAt: activeSession.startedAt,
      finishedAt: finishedAt,
      elapsedSeconds: Math.max(0, Math.floor(elapsedSeconds)),
      level: activeSession.level,
      cueMode: activeSession.cueMode,
      withFamily: activeSession.withFamily,
      mood: mood,
      completed: isCompletedMood(mood)
    };
    this.sessions.unshift(record);
    if (this.sessions.length > MAX_SESSIONS) {
      this.sessions = this.sessions.slice(0, MAX_SESSIONS);
    }
    this.active = null;
    await this.persistSessions();
    await this.persistActive();
    return {
      ok: true,
      message: record.completed ? '完成啦，给自己一点掌声' : '今天先到这里，也很好',
      record: record
    };
  }

  async skipPlanActivity(activityId: string): Promise<StoreResult> {
    if (this.active !== null) {
      return resultOf(false, '先完成正在进行的练习，再换约定哦');
    }
    const snapshot: AppSnapshot = this.getSnapshot();
    let target: PlanItem | null = null;
    for (let index: number = 0; index < snapshot.planItems.length; index++) {
      if (snapshot.planItems[index].activity.id === activityId) {
        target = snapshot.planItems[index];
        break;
      }
    }
    if (target === null) {
      return resultOf(false, '这个玩法已经不在今天的约定里啦');
    }
    if (target.completed) {
      return resultOf(false, '这项已经完成啦，保留这枚小星星吧');
    }

    let alternatives: number = 0;
    for (let index: number = 0; index < this.activities.length; index++) {
      const candidate: Activity = this.activities[index];
      if (candidate.ageBand === this.settings.ageBand && candidate.id !== activityId &&
        !this.includesId(this.planState.excludedIds, candidate.id)) {
        alternatives++;
      }
    }
    if (alternatives < 3) {
      return resultOf(false, '今天的备选玩法换得差不多啦，先选一个试试吧');
    }

    this.planState.excludedIds.push(activityId);
    await this.persistPlan();
    return resultOf(true, '换好啦，看看新的约定');
  }

  async skipRestOfDay(): Promise<StoreResult> {
    this.rolloverIfNeeded();
    if (this.active !== null) {
      return resultOf(false, '先把正在练的那项完成，再决定要不要休息哦');
    }
    this.planState.skippedDay = true;
    await this.persistPlan();
    return resultOf(true, '今天先休息，想动的时候再回来');
  }

  async replanToday(): Promise<StoreResult> {
    this.rolloverIfNeeded();
    if (this.active !== null) {
      return resultOf(false, '先把正在练的那项完成，再重新安排哦');
    }
    this.planState.excludedIds = [];
    this.planState.skippedDay = false;
    await this.persistPlan();
    return resultOf(true, '重新安排好啦，三个新约定在等你');
  }

  async saveSettings(settings: AppSettings): Promise<StoreResult> {
    this.settings = this.cleanSettings(settings);
    await this.putString(StorageKeys.SETTINGS, JSON.stringify(this.settings));
    return resultOf(true, '设置已经保存在本机');
  }

  async clearLocalData(): Promise<StoreResult> {
    this.settings = defaultSettings();
    this.sessions = [];
    this.active = null;
    this.planState = createPlanState(todayKey());
    await this.persistSettings();
    await this.persistSessions();
    await this.persistActive();
    await this.persistPlan();
    return resultOf(true, '本机记录已清空，恢复默认设置');
  }

  private async loadState(context: common.UIAbilityContext): Promise<void> {
    this.pref = await preferences.getPreferences(context, { name: PREFERENCES_NAME });
    this.loadCatalog(context);

    const settingsText: string = await this.readString(StorageKeys.SETTINGS);
    if (settingsText.length > 0) {
      this.settings = this.parseSettings(settingsText);
    }
    const sessionsText: string = await this.readString(StorageKeys.SESSIONS);
    if (sessionsText.length > 0) {
      this.sessions = this.parseSessions(sessionsText);
    }
    const activeText: string = await this.readString(StorageKeys.ACTIVE);
    if (activeText.length > 0) {
      this.active = this.parseActive(activeText);
    }
    const planText: string = await this.readString(StorageKeys.PLAN);
    if (planText.length > 0) {
      const restoredPlan: PlanState | null = this.parsePlanState(planText);
      if (restoredPlan !== null) {
        this.planState = restoredPlan;
      }
    }
    if (this.planState.dateKey !== todayKey()) {
      this.planState = createPlanState(todayKey());
      await this.persistPlan();
    }
    const restoredActive: TrainingSession | null = this.active;
    if (restoredActive !== null) {
      restoredActive.paused = true;
      await this.persistActive();
    }
  }

  private loadCatalog(context: common.UIAbilityContext): void {
    const bytes: Uint8Array = context.resourceManager.getRawFileContentSync('activities.json');
    const decoder: util.TextDecoder = util.TextDecoder.create('utf-8', { ignoreBOM: true });
    const catalog: ActivityCatalog = JSON.parse(decoder.decodeToString(bytes)) as ActivityCatalog;
    if (!Array.isArray(catalog.activities)) {
      throw new Error('活动内容格式不正确');
    }
    const validActivities: Activity[] = catalog.activities.filter((activity: Activity) => {
      return activity !== null && typeof activity.id === 'string' && typeof activity.title === 'string' &&
        typeof activity.categoryId === 'string' && activity.categoryId.length > 0 &&
        typeof activity.categoryLabel === 'string' && activity.categoryLabel.length > 0 &&
        Array.isArray(activity.steps) && activity.steps.length > 0 && isSupportedAgeBand(activity.ageBand);
    });
    if (validActivities.length === 0) {
      throw new Error('活动内容为空');
    }
    this.activities = validActivities;
    this.catalogVersion = catalog.packVersion;
    this.catalogReviewStatus = catalog.reviewStatus;
    this.catalogNote = catalog.note;
  }

  private parseSettings(text: string): AppSettings {
    try {
      const raw: AppSettings = JSON.parse(text) as AppSettings;
      return this.cleanSettings(raw);
    } catch (error) {
      return defaultSettings();
    }
  }

  private cleanSettings(raw: AppSettings): AppSettings {
    const fallback: AppSettings = defaultSettings();
    const ageBand: string = raw !== null && typeof raw.ageBand === 'string' && isSupportedAgeBand(raw.ageBand) ?
      raw.ageBand : fallback.ageBand;
    let nickname: string = fallback.nickname;
    if (raw !== null && typeof raw.nickname === 'string') {
      const trimmed: string = raw.nickname.trim();
      if (trimmed.length > 0) {
        nickname = trimmed.slice(0, MAX_NICKNAME_LENGTH);
      }
    }
    let dailyMinutes: number = defaultMinutesForBand(ageBand);
    if (raw !== null && typeof raw.dailyMinutes === 'number' && Number.isFinite(raw.dailyMinutes)) {
      dailyMinutes = Math.round(raw.dailyMinutes);
    }
    if (dailyMinutes < 5) {
      dailyMinutes = 5;
    }
    if (dailyMinutes > 60) {
      dailyMinutes = 60;
    }
    const soundEnabled: boolean = raw !== null && typeof raw.soundEnabled === 'boolean' ? raw.soundEnabled : true;
    return {
      nickname: nickname,
      ageBand: ageBand,
      dailyMinutes: dailyMinutes,
      soundEnabled: soundEnabled
    };
  }

  private parseSessions(text: string): SessionRecord[] {
    try {
      const raw: SessionRecord[] = JSON.parse(text) as SessionRecord[];
      if (!Array.isArray(raw)) {
        return [];
      }
      const validRecords: SessionRecord[] = raw.filter((record: SessionRecord) => {
        return record !== null && typeof record.id === 'string' && typeof record.activityId === 'string' &&
          typeof record.activityTitle === 'string' && typeof record.dateKey === 'string' &&
          typeof record.elapsedSeconds === 'number' && record.elapsedSeconds >= 0 &&
          typeof record.completed === 'boolean' && isSupportedMood(record.mood);
      });
      validRecords.sort((left: SessionRecord, right: SessionRecord): number => {
        return right.finishedAt - left.finishedAt;
      });
      return validRecords.slice(0, MAX_SESSIONS);
    } catch (error) {
      return [];
    }
  }

  private parseActive(text: string): TrainingSession | null {
    try {
      const raw: TrainingSession | null = JSON.parse(text) as TrainingSession | null;
      if (raw === null || typeof raw.activityId !== 'string') {
        return null;
      }
      const activity: Activity | null = this.findActivity(raw.activityId);
      if (activity === null) {
        return null;
      }
      const maxStep: number = activity.steps.length > 0 ? activity.steps.length - 1 : 0;
      const savedStep: number = typeof raw.stepIndex === 'number' ? Math.floor(raw.stepIndex) : 0;
      return {
        id: typeof raw.id === 'string' ? raw.id : 'restored-' + Date.now().toString(),
        activityId: activity.id,
        activityTitle: activity.title,
        ageBand: activity.ageBand,
        plannedMinutes: activity.estimatedMinutes,
        dateKey: typeof raw.dateKey === 'string' ? raw.dateKey : todayKey(),
        startedAt: typeof raw.startedAt === 'number' ? raw.startedAt : Date.now(),
        updatedAt: typeof raw.updatedAt === 'number' ? raw.updatedAt : Date.now(),
        elapsedSeconds: typeof raw.elapsedSeconds === 'number' && raw.elapsedSeconds >= 0 ?
          Math.floor(raw.elapsedSeconds) : 0,
        level: isSupportedLevel(raw.level) ? raw.level : SessionLevelIds.BASE,
        cueMode: isSupportedCue(raw.cueMode) ? raw.cueMode : CueModeIds.LISTEN,
        withFamily: raw.withFamily === true,
        stepIndex: Math.min(Math.max(0, savedStep), maxStep),
        paused: true
      };
    } catch (error) {
      return null;
    }
  }

  private parsePlanState(text: string): PlanState | null {
    try {
      const raw: PlanState | null = JSON.parse(text) as PlanState | null;
      if (raw === null || typeof raw.dateKey !== 'string' || !Array.isArray(raw.excludedIds)) {
        return null;
      }
      const excludedIds: string[] = raw.excludedIds.filter((id: string) => {
        return typeof id === 'string';
      });
      return {
        dateKey: raw.dateKey,
        excludedIds: excludedIds,
        skippedDay: raw.skippedDay === true
      };
    } catch (error) {
      return null;
    }
  }

  private rolloverIfNeeded(): void {
    const today: string = todayKey();
    if (this.planState.dateKey !== today) {
      this.planState = createPlanState(today);
      this.savePlanSilently();
    }
  }

  private async savePlanSilently(): Promise<void> {
    try {
      await this.persistPlan();
    } catch (error) {
      // The in-memory plan is still valid; the next write will retry persistence.
    }
  }

  private includesId(values: string[], wanted: string): boolean {
    for (let index: number = 0; index < values.length; index++) {
      if (values[index] === wanted) {
        return true;
      }
    }
    return false;
  }

  private clampStep(activityId: string, stepIndex: number): number {
    const activity: Activity | null = this.findActivity(activityId);
    if (activity === null || activity.steps.length === 0) {
      return 0;
    }
    return Math.min(Math.max(0, Math.floor(stepIndex)), activity.steps.length - 1);
  }

  private async readString(key: string): Promise<string> {
    if (this.pref === null) {
      return '';
    }
    const value = await this.pref.get(key, '');
    if (typeof value === 'string') {
      return value;
    }
    return '';
  }

  private async putString(key: string, value: string): Promise<void> {
    if (this.pref === null) {
      return;
    }
    await this.pref.put(key, value);
    await this.pref.flush();
  }

  private async persistSettings(): Promise<void> {
    await this.putString(StorageKeys.SETTINGS, JSON.stringify(this.settings));
  }

  private async persistSessions(): Promise<void> {
    await this.putString(StorageKeys.SESSIONS, JSON.stringify(this.sessions));
  }

  private async persistActive(): Promise<void> {
    if (this.active === null) {
      await this.putString(StorageKeys.ACTIVE, '');
      return;
    }
    await this.putString(StorageKeys.ACTIVE, JSON.stringify(this.active));
  }

  private async persistPlan(): Promise<void> {
    await this.putString(StorageKeys.PLAN, JSON.stringify(this.planState));
  }
}

export const store: KidsFitStore = new KidsFitStore();
