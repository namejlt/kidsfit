export class AgeBandIds {
  static readonly BAND_3_5: string = '3-5';
  static readonly BAND_6_8: string = '6-8';
  static readonly BAND_9_12: string = '9-12';
  static readonly ALL: string[] = ['3-5', '6-8', '9-12'];
}

export class DomainIds {
  static readonly MOVE: string = '移动';
  static readonly STABLE: string = '稳定';
  static readonly CONTROL: string = '操控';
  static readonly ALL: string[] = ['移动', '稳定', '操控'];
}

export class ActivityCategoryIds {
  static readonly BALANCE: string = 'balance';
  static readonly LOCOMOTION: string = 'locomotion';
  static readonly MANIPULATION: string = 'manipulation';
  static readonly RHYTHM: string = 'rhythm';
  static readonly REACTION: string = 'reaction';
  static readonly STRENGTH: string = 'strength';
  static readonly MOBILITY: string = 'mobility';
  static readonly TOGETHER: string = 'together';
  static readonly ALL: string[] = [
    'balance',
    'locomotion',
    'manipulation',
    'rhythm',
    'reaction',
    'strength',
    'mobility',
    'together'
  ];
}

export class SessionLevelIds {
  static readonly LOWER: string = 'lower';
  static readonly BASE: string = 'base';
  static readonly CHALLENGE: string = 'challenge';
  static readonly ALL: string[] = ['lower', 'base', 'challenge'];
}

export class CueModeIds {
  static readonly LISTEN: string = 'listen';
  static readonly DEMO: string = 'demo';
}

export class MoodIds {
  static readonly HAPPY: string = 'happy';
  static readonly NEUTRAL: string = 'neutral';
  static readonly NOT_TODAY: string = 'not_today';
  static readonly SKIPPED: string = 'skipped';
}

export class StorageKeys {
  static readonly SETTINGS: string = 'settings_v1';
  static readonly SESSIONS: string = 'sessions_v1';
  static readonly ACTIVE: string = 'active_session_v1';
  static readonly PLAN: string = 'plan_state_v1';
}

export interface Activity {
  id: string;
  version: number;
  status: string;
  title: string;
  ageBand: string;
  categoryId: string;
  categoryLabel: string;
  estimatedMinutes: number;
  icon: string;
  primaryCoordination: string;
  secondaryCoordination: string[];
  fmsTags: string[];
  equipment: string[];
  equipmentAlternative: string;
  skipReason: string | null;
  lengthMeters: number | null;
  widthMeters: number | null;
  soundLevel: string;
  screenRequired: boolean;
  requiresJump: boolean;
  howToPlay: string;
  steps: string[];
  lowerStep: string;
  progressStep: string;
  safety: string;
  stopConditions: string;
  evidenceLabel: string;
  designLabel: string;
  evidenceBoundary: string;
  canSolo: boolean;
  canWithFamily: boolean;
  sourceRefs: string[];
  fmsPrimary: string;
  materialsLicense: string;
  reviewNote: string;
}

export interface ActivityCatalog {
  schemaVersion: number;
  packVersion: string;
  reviewStatus: string;
  reviewer: string;
  reviewDate: string;
  validUntil: string;
  note: string;
  activities: Activity[];
}

export interface AppSettings {
  nickname: string;
  ageBand: string;
  dailyMinutes: number;
  soundEnabled: boolean;
}

export interface TrainingSession {
  id: string;
  activityId: string;
  activityTitle: string;
  ageBand: string;
  plannedMinutes: number;
  dateKey: string;
  startedAt: number;
  updatedAt: number;
  elapsedSeconds: number;
  level: string;
  cueMode: string;
  withFamily: boolean;
  stepIndex: number;
  paused: boolean;
}

export interface SessionRecord {
  id: string;
  activityId: string;
  activityTitle: string;
  ageBand: string;
  dateKey: string;
  startedAt: number;
  finishedAt: number;
  elapsedSeconds: number;
  level: string;
  cueMode: string;
  withFamily: boolean;
  mood: string;
  completed: boolean;
}

export interface PlanState {
  dateKey: string;
  excludedIds: string[];
  skippedDay: boolean;
}

export interface PlanItem {
  activity: Activity;
  completed: boolean;
  reason: string;
}

export interface AppSnapshot {
  settings: AppSettings;
  activities: Activity[];
  planItems: PlanItem[];
  todayMinutes: number;
  targetMinutes: number;
  planSkippedToday: boolean;
  active: TrainingSession | null;
  catalogVersion: string;
  catalogReviewStatus: string;
  catalogNote: string;
}

export interface StoreResult {
  ok: boolean;
  message: string;
}

export interface FinishResult {
  ok: boolean;
  message: string;
  record: SessionRecord | null;
}

export interface StoreOptions {
  level: string;
  cueMode: string;
  withFamily: boolean;
}

export interface DetailParams {
  activityId: string;
}

export function defaultSettings(): AppSettings {
  return {
    nickname: '小勇士',
    ageBand: AgeBandIds.BAND_6_8,
    dailyMinutes: defaultMinutesForBand(AgeBandIds.BAND_6_8),
    soundEnabled: true
  };
}

export function createPlanState(dateKey: string): PlanState {
  return {
    dateKey: dateKey,
    excludedIds: [],
    skippedDay: false
  };
}

export function createEmptySnapshot(): AppSnapshot {
  return {
    settings: defaultSettings(),
    activities: [],
    planItems: [],
    todayMinutes: 0,
    targetMinutes: 15,
    planSkippedToday: false,
    active: null,
    catalogVersion: '',
    catalogReviewStatus: '',
    catalogNote: ''
  };
}

export function resultOf(ok: boolean, message: string): StoreResult {
  return {
    ok: ok,
    message: message
  };
}

export function defaultMinutesForBand(ageBand: string): number {
  if (ageBand === AgeBandIds.BAND_3_5) {
    return 10;
  }
  if (ageBand === AgeBandIds.BAND_9_12) {
    return 20;
  }
  return 15;
}

export function isSupportedAgeBand(ageBand: string): boolean {
  return ageBand === AgeBandIds.BAND_3_5 || ageBand === AgeBandIds.BAND_6_8 ||
    ageBand === AgeBandIds.BAND_9_12;
}

export function isSupportedLevel(level: string): boolean {
  return level === SessionLevelIds.LOWER || level === SessionLevelIds.BASE ||
    level === SessionLevelIds.CHALLENGE;
}

export function isSupportedCue(cueMode: string): boolean {
  return cueMode === CueModeIds.LISTEN || cueMode === CueModeIds.DEMO;
}

export function isSupportedMood(mood: string): boolean {
  return mood === MoodIds.HAPPY || mood === MoodIds.NEUTRAL || mood === MoodIds.NOT_TODAY ||
    mood === MoodIds.SKIPPED;
}

export function ageBandLabel(ageBand: string): string {
  if (ageBand === AgeBandIds.BAND_3_5) {
    return '3–5 岁';
  }
  if (ageBand === AgeBandIds.BAND_6_8) {
    return '6–8 岁';
  }
  if (ageBand === AgeBandIds.BAND_9_12) {
    return '9–12 岁';
  }
  return ageBand + ' 岁';
}

export function activityCategoryLabel(categoryId: string): string {
  if (categoryId === ActivityCategoryIds.BALANCE) {
    return '平衡与稳定';
  }
  if (categoryId === ActivityCategoryIds.LOCOMOTION) {
    return '移动与协调';
  }
  if (categoryId === ActivityCategoryIds.MANIPULATION) {
    return '操控与手眼';
  }
  if (categoryId === ActivityCategoryIds.RHYTHM) {
    return '节奏与律动';
  }
  if (categoryId === ActivityCategoryIds.REACTION) {
    return '反应与变向';
  }
  if (categoryId === ActivityCategoryIds.STRENGTH) {
    return '力量与耐力';
  }
  if (categoryId === ActivityCategoryIds.MOBILITY) {
    return '柔韧与放松';
  }
  if (categoryId === ActivityCategoryIds.TOGETHER) {
    return '亲子合作';
  }
  return '其他玩法';
}

export function levelLabel(level: string): string {
  if (level === SessionLevelIds.LOWER) {
    return '降低一步';
  }
  if (level === SessionLevelIds.CHALLENGE) {
    return '挑战一步';
  }
  return '原版';
}

export function levelTip(level: string): string {
  if (level === SessionLevelIds.LOWER) {
    return '把动作做小一点、慢一点，也是在练习。';
  }
  if (level === SessionLevelIds.CHALLENGE) {
    return '原版做得很轻松、孩子也愿意时，才试挑战一步。';
  }
  return '按原来的玩法试试；不舒服就换低一档。';
}

export function cueLabel(cueMode: string): string {
  if (cueMode === CueModeIds.DEMO) {
    return '看示范';
  }
  return '听口令';
}

export function instructionFor(activity: Activity, level: string): string {
  if (level === SessionLevelIds.LOWER) {
    return activity.lowerStep;
  }
  if (level === SessionLevelIds.CHALLENGE) {
    return activity.progressStep;
  }
  return activity.howToPlay;
}

export function primaryDomainOf(activity: Activity): string {
  if (activity.fmsTags.length > 0) {
    return activity.fmsTags[0];
  }
  return '';
}

export function equipmentText(activity: Activity): string {
  if (activity.equipment.length === 0) {
    return '不需要特别器材';
  }
  return activity.equipment.join('、');
}

export function isCompletedMood(mood: string): boolean {
  return mood === MoodIds.HAPPY || mood === MoodIds.NEUTRAL;
}

export function moodLabel(mood: string): string {
  if (mood === MoodIds.HAPPY) {
    return '开心';
  }
  if (mood === MoodIds.NEUTRAL) {
    return '还不错';
  }
  if (mood === MoodIds.NOT_TODAY) {
    return '今天不想再玩';
  }
  return '先到这里';
}
