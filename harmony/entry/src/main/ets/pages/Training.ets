import { router } from '@kit.ArkUI';
import { promptAction } from '@kit.ArkUI';
import { common } from '@kit.AbilityKit';
import { AppColors, AppMetrics } from '../common/Theme';
import { formatClock } from '../common/DateUtils';
import {
  Activity,
  CueModeIds,
  DetailParams,
  FinishResult,
  instructionFor,
  levelLabel,
  moodLabel,
  primaryDomainOf,
  SessionLevelIds,
  TrainingSession
} from '../model/Models';
import { store } from '../service/KidsFitStore';
import { SoundCueIds, soundService } from '../service/SoundService';
import { ActivityBadge, glyphForIcon } from '../components/ActivityBadge';
import { MoodSheet } from '../components/MoodSheet';

@Entry
@Component
struct TrainingPage {
  @State activityId: string = '';
  @State activity: Activity | null = null;
  @State loading: boolean = true;
  @State errorMessage: string = '';
  @State canRetry: boolean = true;
  @State elapsedSeconds: number = 0;
  @State running: boolean = false;
  @State paused: boolean = true;
  @State stepIndex: number = 0;
  @State level: string = SessionLevelIds.BASE;
  @State cueMode: string = CueModeIds.LISTEN;
  @State withFamily: boolean = false;
  @State planningMinutes: number = 0;
  @State showMoodSheet: boolean = false;
  @State finishing: boolean = false;
  @State finished: boolean = false;
  @State finishedCompleted: boolean = false;
  @State finishedMood: string = '';
  @State finishedSeconds: number = 0;
  @State finishedWithFamily: boolean = false;
  private timerId: number = -1;
  private leaving: boolean = false;

  aboutToAppear(): void {
    const params: DetailParams | null = router.getParams() as DetailParams | null;
    if (params !== null && typeof params.activityId === 'string') {
      this.activityId = params.activityId;
    }
    this.load();
  }

  onPageShow(): void {
    // Returning from the background leaves the session paused; the child chooses when to continue.
    if (!this.loading && !this.finished && this.activity !== null && this.errorMessage.length === 0 &&
      !this.paused && !this.running) {
      this.running = true;
      this.startTicker();
    }
  }

  onPageHide(): void {
    if (!this.loading && !this.finished && this.activity !== null && !this.paused) {
      this.pauseForBackground();
    }
  }

  aboutToDisappear(): void {
    this.stopTicker();
  }

  onBackPress(): boolean {
    if (this.showMoodSheet) {
      this.showMoodSheet = false;
      return true;
    }
    if (this.loading || this.errorMessage.length > 0 || this.activity === null) {
      return false;
    }
    this.handleBack();
    return true;
  }

  private async load(): Promise<void> {
    this.loading = true;
    this.errorMessage = '';
    this.canRetry = true;
    try {
      await store.init(getContext(this) as common.UIAbilityContext);
      const active: TrainingSession | null = store.getSnapshot().active;
      const activity: Activity | null = store.findActivity(this.activityId);
      if (activity === null) {
        this.canRetry = false;
        this.errorMessage = '没有找到这项玩法。回到今日，重新选一个约定吧。';
        return;
      }
      this.activity = activity;
      if (active === null || active.activityId !== activity.id) {
        this.canRetry = false;
        this.errorMessage = '这次练习已经结束了，或者还没有开始。回到今日，想练的时候再开始吧。';
        return;
      }
      this.elapsedSeconds = Math.max(0, active.elapsedSeconds);
      this.stepIndex = Math.min(Math.max(0, active.stepIndex), activity.steps.length - 1);
      this.level = active.level;
      this.cueMode = active.cueMode;
      this.withFamily = active.withFamily;
      this.planningMinutes = activity.estimatedMinutes;
      this.paused = active.paused;
      this.running = !active.paused;
      this.loading = false;
      if (this.running) {
        this.startTicker();
        this.playCueSound(SoundCueIds.START);
      }
    } catch (error) {
      this.errorMessage = '本地练习记录还没准备好，请再试一次。';
      this.canRetry = true;
      this.loading = false;
    }
  }

  private startTicker(): void {
    this.stopTicker();
    this.timerId = setInterval(() => {
      if (this.running && !this.paused && !this.finished) {
        this.elapsedSeconds += 1;
        if (this.elapsedSeconds % 5 === 0) {
          this.persistProgressSilently();
        }
      }
    }, 1000);
  }

  private stopTicker(): void {
    if (this.timerId !== -1) {
      clearInterval(this.timerId);
      this.timerId = -1;
    }
  }

  private persistProgressSilently(): void {
    store.saveActiveProgress(this.elapsedSeconds, this.stepIndex).catch(() => {
      // The next pause, step change or finish writes the full state again.
    });
  }

  private pauseForBackground(): void {
    this.stopTicker();
    this.running = false;
    this.paused = true;
    store.pauseActive(this.elapsedSeconds).catch(() => {
      // The UI is already paused; the next resume or pause action persists again.
    });
  }

  private async playCueSound(cue: string): Promise<void> {
    if (!store.isInitialized() || !store.getSettings().soundEnabled) {
      return;
    }
    try {
      await soundService.playCue(getContext(this) as common.UIAbilityContext, cue);
    } catch (error) {
      // Sound is an optional cue. The visual card remains fully usable.
    }
  }

  private async togglePause(): Promise<void> {
    if (this.finishing) {
      return;
    }
    if (this.paused) {
      this.paused = false;
      this.running = true;
      this.startTicker();
      try {
        await store.resumeActive();
        promptAction.showToast({ message: '继续啦，按自己的节奏来' });
        this.playCueSound(SoundCueIds.STEP);
      } catch (error) {
        this.stopTicker();
        this.paused = true;
        this.running = false;
        promptAction.showToast({ message: '刚才没能继续，请再试一次' });
      }
    } else {
      this.stopTicker();
      this.paused = true;
      this.running = false;
      try {
        await store.pauseActive(this.elapsedSeconds);
        promptAction.showToast({ message: '休息一下，计时也停住了' });
      } catch (error) {
        promptAction.showToast({ message: '已经暂停，等会儿再点一次继续，把进度记牢' });
      }
    }
  }

  private async changeStep(delta: number): Promise<void> {
    if (this.activity === null || this.paused || this.finishing) {
      return;
    }
    const activity: Activity = this.activity;
    const nextIndex: number = Math.min(Math.max(0, this.stepIndex + delta), activity.steps.length - 1);
    if (nextIndex === this.stepIndex) {
      return;
    }
    this.stepIndex = nextIndex;
    try {
      await store.saveActiveProgress(this.elapsedSeconds, this.stepIndex);
    } catch (error) {
      promptAction.showToast({ message: '步骤先记在心里，计时会继续保存' });
    }
    this.playCueSound(SoundCueIds.STEP);
  }

  private async changeCueMode(): Promise<void> {
    if (this.finishing) {
      return;
    }
    const nextMode: string = this.cueMode === CueModeIds.LISTEN ? CueModeIds.DEMO : CueModeIds.LISTEN;
    try {
      await store.changeActiveMode(this.level, nextMode, this.elapsedSeconds);
      this.cueMode = nextMode;
      promptAction.showToast({ message: nextMode === CueModeIds.DEMO ? '换成看动作卡啦' : '换成听口令啦' });
    } catch (error) {
      promptAction.showToast({ message: '信号有点慢，再点一次试试' });
    }
  }

  private async openFinishSheet(): Promise<void> {
    if (this.finishing) {
      return;
    }
    this.stopTicker();
    this.running = false;
    if (!this.paused) {
      this.paused = true;
      try {
        await store.pauseActive(this.elapsedSeconds);
      } catch (error) {
        promptAction.showToast({ message: '计时已经停下，请先选一选现在的心情' });
      }
    }
    this.showMoodSheet = true;
  }

  private cancelMoodSheet(): void {
    this.showMoodSheet = false;
    promptAction.showToast({ message: '好，先歇一歇。想继续时点“继续练习”' });
  }

  private async selectMood(mood: string): Promise<void> {
    if (this.finishing) {
      return;
    }
    this.finishing = true;
    try {
      const result: FinishResult = await store.finishActive(mood, this.elapsedSeconds);
      if (!result.ok || result.record === null) {
        promptAction.showToast({ message: result.message });
        return;
      }
      this.stopTicker();
      this.showMoodSheet = false;
      this.finishedSeconds = this.elapsedSeconds;
      this.finishedCompleted = result.record.completed;
      this.finishedMood = mood;
      this.finishedWithFamily = result.record.withFamily;
      this.finished = true;
      this.running = false;
      this.paused = true;
      this.playCueSound(result.record.completed ? SoundCueIds.FINISH : SoundCueIds.STOP);
    } catch (error) {
      promptAction.showToast({ message: '这次练习还没保存好，请再选一次' });
    } finally {
      this.finishing = false;
    }
  }

  private async leaveTraining(): Promise<void> {
    if (this.leaving) {
      return;
    }
    this.leaving = true;
    this.stopTicker();
    this.running = false;
    if (!this.finished) {
      this.paused = true;
      try {
        await store.pauseActive(this.elapsedSeconds);
      } catch (error) {
        promptAction.showToast({ message: '进度暂时没保存好，回来时再继续' });
      }
    }
    router.back();
    this.leaving = false;
  }

  private async goHome(): Promise<void> {
    this.stopTicker();
    try {
      router.clear();
      await router.replaceUrl({ url: 'pages/Index' });
    } catch (error) {
      router.back();
    }
  }

  private handleBack(): void {
    if (this.finished) {
      this.goHome();
      return;
    }
    if (this.loading || this.errorMessage.length > 0 || this.activity === null) {
      router.back();
      return;
    }
    this.leaveTraining();
  }

  private stepCount(): number {
    if (this.activity === null) {
      return 0;
    }
    return this.activity.steps.length;
  }

  private stepIndices(): number[] {
    const indices: number[] = [];
    for (let index: number = 0; index < this.stepCount(); index++) {
      indices.push(index);
    }
    return indices;
  }

  private currentStepText(): string {
    if (this.activity === null || this.activity.steps.length === 0) {
      return '';
    }
    return this.activity.steps[Math.min(Math.max(0, this.stepIndex), this.activity.steps.length - 1)];
  }

  private canGoPrevious(): boolean {
    return !this.paused && !this.finishing && this.stepIndex > 0;
  }

  private canGoNext(): boolean {
    return !this.paused && !this.finishing && this.stepIndex < this.stepCount() - 1;
  }

  private isLastStep(): boolean {
    return this.stepCount() > 0 && this.stepIndex >= this.stepCount() - 1;
  }

  private isOvertime(): boolean {
    return this.planningMinutes > 0 && this.elapsedSeconds >= this.planningMinutes * 60;
  }

  @Builder
  topBar() {
    Row() {
      Button('‹')
        .type(ButtonType.Circle)
        .stateEffect(true)
        .width(40)
        .height(40)
        .fontSize(26)
        .fontColor(AppColors.INK)
        .backgroundColor(AppColors.WHITE)
        .border({ width: 1, color: AppColors.BORDER })
        .onClick(() => {
          this.handleBack();
        })
      Column({ space: 2 }) {
        Text(this.finished ? '本次练习' : '练一练')
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .fontColor(AppColors.INK)
        if (this.activity !== null) {
          Text((this.activity as Activity).title)
            .fontSize(12)
            .fontColor(AppColors.MUTED)
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
        }
      }
      .alignItems(HorizontalAlign.Start)
      .margin({ left: 12 })
      .layoutWeight(1)
      Text(this.finished ? '收好啦' : (this.paused ? '暂停中' : '进行中'))
        .fontSize(12)
        .fontWeight(FontWeight.Medium)
        .fontColor(this.paused || this.finished ? AppColors.INK : AppColors.GREEN)
        .backgroundColor(this.paused || this.finished ? AppColors.YELLOW_SOFT : AppColors.MINT)
        .borderRadius(12)
        .padding({ left: 10, right: 10, top: 5, bottom: 5 })
    }
    .width('100%')
    .height(62)
    .padding({ left: 20, right: 20 })
    .alignItems(VerticalAlign.Center)
  }

  @Builder
  timerCard(activity: Activity) {
    Column({ space: 12 }) {
      Row() {
        Column({ space: 2 }) {
          Text('已经练了')
            .fontSize(12)
            .fontWeight(FontWeight.Medium)
            .fontColor(AppColors.MINT)
            .width('100%')
          Text(formatClock(this.elapsedSeconds))
            .fontSize(40)
            .fontWeight(FontWeight.Bold)
            .fontColor(AppColors.WHITE)
            .letterSpacing(1)
            .width('100%')
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)
        Column({ space: 6 }) {
          Text(this.paused ? '已暂停' : '正在练')
            .fontSize(12)
            .fontWeight(FontWeight.Bold)
            .fontColor(this.paused ? AppColors.INK : AppColors.WHITE)
            .backgroundColor(this.paused ? AppColors.YELLOW : '#33FFFFFF')
            .borderRadius(12)
            .padding({ left: 11, right: 11, top: 6, bottom: 6 })
          Text(this.withFamily ? '和家长一起' : '自己试试')
            .fontSize(12)
            .fontColor(AppColors.MINT)
          Text('预计 ' + activity.estimatedMinutes.toString() + ' 分钟 · ' + levelLabel(this.level))
            .fontSize(11)
            .fontColor(AppColors.MINT)
        }
        .alignItems(HorizontalAlign.End)
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)

      Row({ space: 6 }) {
        ForEach(this.stepIndices(), (index: number) => {
          Row()
            .height(6)
            .borderRadius(3)
            .backgroundColor(index <= this.stepIndex ? AppColors.ORANGE : '#4DFFFFFF')
            .layoutWeight(1)
        }, (index: number) => index.toString())
      }
      .width('100%')

      Text(this.isOvertime() ?
        '已经到预计时长啦。还能开心地继续就再玩一会儿，累了就收尾。' :
        '不用赶时间，也不用和别人比。舒服最重要。')
        .fontSize(12)
        .fontColor(AppColors.MINT)
        .lineHeight(18)
        .width('100%')
    }
    .width('100%')
    .padding(18)
    .backgroundColor(AppColors.GREEN)
    .borderRadius(24)
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  cueCard(activity: Activity) {
    Column({ space: 14 }) {
      Row() {
        Text('第 ' + (this.stepIndex + 1).toString() + ' / ' + activity.steps.length.toString() + ' 步')
          .fontSize(12)
          .fontWeight(FontWeight.Bold)
          .fontColor(AppColors.GREEN)
          .backgroundColor(AppColors.MINT)
          .borderRadius(11)
          .padding({ left: 10, right: 10, top: 6, bottom: 6 })
        Blank()
        Text(this.cueMode === CueModeIds.LISTEN ? '换成看动作卡' : '换成听口令')
          .fontSize(12)
          .fontWeight(FontWeight.Medium)
          .fontColor(AppColors.GREEN)
          .backgroundColor(AppColors.MINT_SOFT)
          .borderRadius(11)
          .padding({ left: 10, right: 10, top: 6, bottom: 6 })
          .onClick(() => {
            this.changeCueMode();
          })
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)

      Row({ space: 14 }) {
        ActivityBadge({
          glyph: glyphForIcon(activity.icon),
          domain: primaryDomainOf(activity),
          badgeSize: 70
        })
        Column({ space: 6 }) {
          Text(this.paused ? '先歇一歇，回来再做' : '现在做这一步')
            .fontSize(12)
            .fontWeight(FontWeight.Medium)
            .fontColor(AppColors.ORANGE_DARK)
            .width('100%')
          Text(this.currentStepText())
            .fontSize(22)
            .fontWeight(FontWeight.Bold)
            .fontColor(AppColors.INK)
            .lineHeight(32)
            .width('100%')
        }
        .layoutWeight(1)
        .alignItems(HorizontalAlign.Start)
      }
      .width('100%')
      .alignItems(VerticalAlign.Top)

      Divider()
        .color(AppColors.BORDER)

      Text(this.cueMode === CueModeIds.LISTEN ?
        '听口令：一句一句慢慢读，读完等一等，让孩子跟上。' :
        '看动作卡：先看一遍，再慢慢做。不用比谁快。')
        .fontSize(12)
        .fontColor(AppColors.MUTED)
        .lineHeight(19)
        .width('100%')

      if (this.level !== SessionLevelIds.BASE) {
        Text('今天的调整：' + instructionFor(activity, this.level))
          .fontSize(12)
          .fontColor(AppColors.INK)
          .lineHeight(19)
          .width('100%')
          .padding(11)
          .backgroundColor(AppColors.MINT_SOFT)
          .borderRadius(13)
      }
    }
    .width('100%')
    .padding(18)
    .backgroundColor(AppColors.WHITE)
    .borderRadius(24)
    .border({ width: 1, color: AppColors.BORDER })
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  stepNavigation() {
    Row({ space: 10 }) {
      Button('← 上一步')
        .type(ButtonType.Normal)
        .stateEffect(true)
        .fontSize(14)
        .fontWeight(FontWeight.Bold)
        .fontColor(AppColors.INK)
        .backgroundColor(AppColors.WHITE)
        .border({ width: 1, color: AppColors.BORDER })
        .borderRadius(16)
        .height(46)
        .layoutWeight(1)
        .enabled(this.canGoPrevious())
        .opacity(this.canGoPrevious() ? 1 : 0.45)
        .onClick(() => {
          this.changeStep(-1);
        })
      Button(this.isLastStep() ? '最后一步啦' : '下一步 →')
        .type(ButtonType.Normal)
        .stateEffect(true)
        .fontSize(14)
        .fontWeight(FontWeight.Bold)
        .fontColor(AppColors.WHITE)
        .backgroundColor(AppColors.GREEN)
        .borderRadius(16)
        .height(46)
        .layoutWeight(1)
        .enabled(this.canGoNext())
        .opacity(this.canGoNext() ? 1 : 0.45)
        .onClick(() => {
          this.changeStep(1);
        })
    }
    .width('100%')
  }

  @Builder
  actionBar() {
    Column({ space: 8 }) {
      if (this.paused) {
        Text('计时已停住。准备好再继续，不用着急。')
          .fontSize(12)
          .fontColor(AppColors.MUTED)
          .textAlign(TextAlign.Center)
          .width('100%')
      }
      Row({ space: 10 }) {
        Button(this.paused ? '继续练习' : '暂停一下')
          .type(ButtonType.Normal)
          .stateEffect(true)
          .fontSize(15)
          .fontWeight(FontWeight.Bold)
          .fontColor(this.paused ? AppColors.WHITE : AppColors.GREEN)
          .backgroundColor(this.paused ? AppColors.GREEN : AppColors.WHITE)
          .border({ width: 1, color: this.paused ? AppColors.GREEN : AppColors.MUTED })
          .borderRadius(AppMetrics.BUTTON_RADIUS)
          .height(AppMetrics.BUTTON_HEIGHT)
          .layoutWeight(1)
          .enabled(!this.finishing)
          .onClick(() => {
            this.togglePause();
          })
        Button('做完了')
          .type(ButtonType.Normal)
          .stateEffect(true)
          .fontSize(15)
          .fontWeight(FontWeight.Bold)
          .fontColor(AppColors.WHITE)
          .backgroundColor(AppColors.ORANGE)
          .borderRadius(AppMetrics.BUTTON_RADIUS)
          .height(AppMetrics.BUTTON_HEIGHT)
          .layoutWeight(1)
          .enabled(!this.finishing)
          .onClick(() => {
            this.openFinishSheet();
          })
      }
      .width('100%')
    }
    .width('100%')
    .padding({ left: 20, right: 20, top: 8, bottom: 22 })
  }

  @Builder
  trainingContent(activity: Activity) {
    Scroll() {
      Column({ space: 12 }) {
        this.timerCard(activity)
        this.cueCard(activity)
        this.stepNavigation()
        Text('做动作时，只要看当前这一步。需要休息、喝水或停下来，都可以。')
          .fontSize(12)
          .fontColor(AppColors.MUTED)
          .lineHeight(19)
          .textAlign(TextAlign.Center)
          .width('100%')
          .padding({ top: 3, bottom: 6 })
      }
      .width('100%')
      .padding({ left: 20, right: 20, top: 4, bottom: 12 })
    }
    .width('100%')
    .layoutWeight(1)
    .scrollBar(BarState.Off)
    .edgeEffect(EdgeEffect.Spring)
  }

  @Builder
  finishedView() {
    Scroll() {
      Column({ space: 14 }) {
        Column({ space: 10 }) {
          Text(this.finishedCompleted ? '🌟' : '🍃')
            .fontSize(48)
          Text(this.finishedCompleted ? '完成啦，给自己一点掌声' : '今天先到这里，也很好')
            .fontSize(22)
            .fontWeight(FontWeight.Bold)
            .fontColor(AppColors.INK)
            .textAlign(TextAlign.Center)
          Text(this.finishedCompleted ?
            '刚才的练习已经记进今天的运动时间。慢慢来，也是在前进。' :
            '愿意开始就很棒。这次先不计入今日小约定，想动的时候再来。')
            .fontSize(13)
            .fontColor(AppColors.MUTED)
            .textAlign(TextAlign.Center)
            .lineHeight(21)
        }
        .width('100%')
        .padding({ top: 10, bottom: 4 })
        .alignItems(HorizontalAlign.Center)

        Column({ space: 12 }) {
          Row() {
            Text('本次用时')
              .fontSize(13)
              .fontColor(AppColors.MUTED)
              .layoutWeight(1)
            Text(formatClock(this.finishedSeconds))
              .fontSize(18)
              .fontWeight(FontWeight.Bold)
              .fontColor(AppColors.GREEN)
          }
          .width('100%')
          .alignItems(VerticalAlign.Center)
          Divider()
            .color(AppColors.BORDER)
          Row() {
            Text('当时的心情')
              .fontSize(13)
              .fontColor(AppColors.MUTED)
              .layoutWeight(1)
            Text(moodLabel(this.finishedMood))
              .fontSize(15)
              .fontWeight(FontWeight.Medium)
              .fontColor(AppColors.INK)
          }
          .width('100%')
          .alignItems(VerticalAlign.Center)
          Divider()
            .color(AppColors.BORDER)
          Row() {
            Text('怎么练的')
              .fontSize(13)
              .fontColor(AppColors.MUTED)
              .layoutWeight(1)
            Text(this.finishedWithFamily ? '和家长一起' : '自己试试')
              .fontSize(15)
              .fontWeight(FontWeight.Medium)
              .fontColor(AppColors.INK)
          }
          .width('100%')
          .alignItems(VerticalAlign.Center)
        }
        .width('100%')
        .padding(18)
        .backgroundColor(AppColors.WHITE)
        .borderRadius(22)
        .border({ width: 1, color: AppColors.BORDER })

        Column({ space: 6 }) {
          Text(this.finishedCompleted ? '把今天的这一步，留给明天继续' : '今天已经照顾好自己啦')
            .fontSize(14)
            .fontWeight(FontWeight.Bold)
            .fontColor(AppColors.GREEN)
            .width('100%')
          Text('不用补课，也不用加量。出去走走、看看远处，也是很棒的休息。')
            .fontSize(13)
            .fontColor(AppColors.INK)
            .lineHeight(20)
            .width('100%')
        }
        .width('100%')
        .padding(15)
        .backgroundColor(AppColors.MINT_SOFT)
        .borderRadius(18)
        .alignItems(HorizontalAlign.Start)

        Button('回到今日')
          .type(ButtonType.Normal)
          .stateEffect(true)
          .fontSize(16)
          .fontWeight(FontWeight.Bold)
          .fontColor(AppColors.WHITE)
          .backgroundColor(AppColors.GREEN)
          .borderRadius(AppMetrics.BUTTON_RADIUS)
          .height(AppMetrics.BUTTON_HEIGHT)
          .width('100%')
          .onClick(() => {
            this.goHome();
          })
        Text('记录只保存在这台设备上，不会上传。')
          .fontSize(12)
          .fontColor(AppColors.MUTED)
          .textAlign(TextAlign.Center)
          .width('100%')
          .padding({ top: 2, bottom: 10 })
      }
      .width('100%')
      .padding({ left: 20, right: 20, top: 8, bottom: 22 })
    }
    .width('100%')
    .layoutWeight(1)
    .scrollBar(BarState.Off)
    .edgeEffect(EdgeEffect.Spring)
  }

  @Builder
  moodOverlay() {
    Column() {
      Blank()
      MoodSheet({
        onPick: (mood: string) => {
          this.selectMood(mood);
        },
        onCancel: () => {
          this.cancelMoodSheet();
        }
      })
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.End)
    .backgroundColor(AppColors.OVERLAY)
  }

  @Builder
  loadingView() {
    Column({ space: 12 }) {
      LoadingProgress()
        .width(36)
        .height(36)
        .color(AppColors.GREEN)
      Text('正在找回这次练习…')
        .fontSize(14)
        .fontColor(AppColors.MUTED)
    }
    .width('100%')
    .layoutWeight(1)
    .justifyContent(FlexAlign.Center)
  }

  @Builder
  messageView(title: string, message: string) {
    Column({ space: 12 }) {
      Text(title)
        .fontSize(18)
        .fontWeight(FontWeight.Bold)
        .fontColor(AppColors.INK)
        .textAlign(TextAlign.Center)
      Text(message)
        .fontSize(13)
        .fontColor(AppColors.MUTED)
        .textAlign(TextAlign.Center)
        .lineHeight(20)
      Button(this.canRetry ? '再试一次' : '回到今日')
        .type(ButtonType.Normal)
        .stateEffect(true)
        .fontSize(14)
        .fontWeight(FontWeight.Bold)
        .fontColor(AppColors.WHITE)
        .backgroundColor(AppColors.GREEN)
        .borderRadius(16)
        .height(44)
        .onClick(() => {
          if (this.canRetry) {
            this.load();
          } else {
            this.goHome();
          }
        })
    }
    .width('100%')
    .layoutWeight(1)
    .padding(24)
    .justifyContent(FlexAlign.Center)
  }

  build() {
    Stack({ alignContent: Alignment.Bottom }) {
      Column() {
        this.topBar()
        if (this.loading) {
          this.loadingView()
        } else if (this.errorMessage.length > 0) {
          this.messageView('还没找到可以继续的练习', this.errorMessage)
        } else if (this.finished) {
          this.finishedView()
        } else if (this.activity !== null) {
          this.trainingContent(this.activity as Activity)
          this.actionBar()
        }
      }
      .width('100%')
      .height('100%')

      if (this.showMoodSheet) {
        this.moodOverlay()
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor(AppColors.CREAM)
  }
}
