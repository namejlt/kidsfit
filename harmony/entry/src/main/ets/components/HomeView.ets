import { promptAction } from '@kit.ArkUI';
import { friendlyDate } from '../common/DateUtils';
import { AppColors, AppMetrics } from '../common/Theme';
import {
  Activity,
  ageBandLabel,
  AppSnapshot,
  createEmptySnapshot,
  CueModeIds,
  PlanItem,
  primaryDomainOf,
  SessionLevelIds,
  StoreOptions,
  TrainingSession
} from '../model/Models';
import { store } from '../service/KidsFitStore';
import { glyphForIcon } from './ActivityBadge';
import { PlanCard } from './PlanCard';
import { ResumeCard } from './ResumeCard';

@Component
export struct HomeView {
  @Prop snapshot: AppSnapshot = createEmptySnapshot();
  onOpenDetail: (activityId: string) => void = () => {};
  onOpenTraining: () => void = () => {};
  onOpenSettings: () => void = () => {};
  onOpenLibrary: () => void = () => {};
  onRefresh: () => void = () => {};

  private greeting(): string {
    const hour: number = new Date().getHours();
    if (hour < 11) {
      return '早上好';
    }
    if (hour < 18) {
      return '下午好';
    }
    return '晚上好';
  }

  private completedCount(): number {
    let count: number = 0;
    for (let index: number = 0; index < this.snapshot.planItems.length; index++) {
      if (this.snapshot.planItems[index].completed) {
        count++;
      }
    }
    return count;
  }

  private progressPercent(): number {
    if (this.snapshot.targetMinutes <= 0) {
      return 0;
    }
    const percent: number = Math.round(this.snapshot.todayMinutes * 100 / this.snapshot.targetMinutes);
    return Math.min(100, Math.max(0, percent));
  }

  private planPillText(): string {
    if (this.snapshot.planSkippedToday) {
      return '休息中';
    }
    if (this.snapshot.planItems.length === 0) {
      return '待安排';
    }
    return this.snapshot.planItems.length.toString() + ' 个';
  }

  private heroMessage(): string {
    const completed: number = this.completedCount();
    if (this.snapshot.planSkippedToday) {
      return '今天选择先休息，也很好。想动的时候，随时回来重新安排。';
    }
    if (this.snapshot.planItems.length > 0 && completed >= this.snapshot.planItems.length) {
      return '今天的约定全部完成啦！动一动就很棒，不用再加量。';
    }
    if (this.snapshot.todayMinutes >= this.snapshot.targetMinutes) {
      return '今天的小目标已经达成，之后想玩就轻松玩一会儿。';
    }
    if (completed > 0) {
      return '已经完成 ' + completed.toString() + ' 个约定。慢慢来，做完一个就算赢一点点。';
    }
    return '先挑一个最想玩的约定。不舒服或有顾虑，随时可以停。';
  }

  private activeActivity(): Activity | null {
    const active: TrainingSession | null = this.snapshot.active;
    if (active === null) {
      return null;
    }
    return store.findActivity(active.activityId);
  }

  private hasActive(): boolean {
    return this.snapshot.active !== null && this.activeActivity() !== null;
  }

  private activeTitle(): string {
    const active: TrainingSession | null = this.snapshot.active;
    return active !== null ? active.activityTitle : '';
  }

  private activeGlyph(): string {
    const activity: Activity | null = this.activeActivity();
    return activity !== null ? glyphForIcon(activity.icon) : '🌟';
  }

  private activeIconDomain(): string {
    const activity: Activity | null = this.activeActivity();
    return activity !== null ? primaryDomainOf(activity) : '移动';
  }

  private activePaused(): boolean {
    const active: TrainingSession | null = this.snapshot.active;
    return active !== null ? active.paused : false;
  }

  private activeWithFamily(): boolean {
    const active: TrainingSession | null = this.snapshot.active;
    return active !== null ? active.withFamily : false;
  }

  private actionModeFor(item: PlanItem): string {
    const active: TrainingSession | null = this.snapshot.active;
    if (active !== null) {
      return active.activityId === item.activity.id ? 'resume' : 'blocked';
    }
    return 'start';
  }

  private showToast(message: string): void {
    promptAction.showToast({ message: message });
  }

  private handlePlanPrimary(item: PlanItem): void {
    const active: TrainingSession | null = this.snapshot.active;
    if (active !== null) {
      if (active.activityId === item.activity.id) {
        this.onOpenTraining();
      } else {
        this.showToast('先把正在练的那项完成，再开始新的约定哦');
      }
      return;
    }
    this.startPlanItem(item);
  }

  private async startPlanItem(item: PlanItem): Promise<void> {
    try {
      const options: StoreOptions = {
        level: SessionLevelIds.BASE,
        cueMode: CueModeIds.LISTEN,
        withFamily: !item.activity.canSolo
      };
      const result = await store.startSession(item.activity.id, options);
      if (!result.ok) {
        this.showToast(result.message);
        return;
      }
      this.onRefresh();
      this.onOpenTraining();
    } catch (error) {
      this.showToast('刚才没能开始，再试一次吧');
    }
  }

  private confirmReplace(item: PlanItem): void {
    AlertDialog.show({
      title: '换一个新约定？',
      message: '「' + item.activity.title + '」会换成另一个适合 ' +
        ageBandLabel(this.snapshot.settings.ageBand) + ' 的玩法。',
      primaryButton: {
        value: '再想想',
        action: () => {
        }
      },
      secondaryButton: {
        value: '换一个',
        fontColor: AppColors.ORANGE_DARK,
        action: () => {
          this.replacePlan(item.activity.id);
        }
      }
    });
  }

  private async replacePlan(activityId: string): Promise<void> {
    try {
      const result = await store.skipPlanActivity(activityId);
      this.showToast(result.message);
      this.onRefresh();
    } catch (error) {
      this.showToast('刚才没能换，再试一次吧');
    }
  }

  private confirmRest(): void {
    AlertDialog.show({
      title: '今天先休息？',
      message: '我们会把今天剩下的约定收起来，不记作没完成。想动的时候，可以重新安排。',
      primaryButton: {
        value: '再想想',
        action: () => {
        }
      },
      secondaryButton: {
        value: '今天先休息',
        fontColor: AppColors.GREEN,
        action: () => {
          this.restToday();
        }
      }
    });
  }

  private async restToday(): Promise<void> {
    try {
      const result = await store.skipRestOfDay();
      this.showToast(result.message);
      this.onRefresh();
    } catch (error) {
      this.showToast('刚才没能记下，再试一次吧');
    }
  }

  private async replanToday(): Promise<void> {
    try {
      const result = await store.replanToday();
      this.showToast(result.message);
      this.onRefresh();
    } catch (error) {
      this.showToast('刚才没能重新安排，再试一次吧');
    }
  }

  build() {
    Scroll() {
      Column({ space: 14 }) {
        Row({ space: 12 }) {
          Column({ space: 4 }) {
            Text(this.greeting() + '，' + this.snapshot.settings.nickname)
              .fontSize(24)
              .fontWeight(FontWeight.Bold)
              .fontColor(AppColors.INK)
              .maxLines(1)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
            Text(friendlyDate(Date.now()) + ' · ' + ageBandLabel(this.snapshot.settings.ageBand))
              .fontSize(12)
              .fontColor(AppColors.MUTED)
          }
          .layoutWeight(1)
          .alignItems(HorizontalAlign.Start)

          Row() {
            Text('⚙️')
              .fontSize(22)
          }
          .width(44)
          .height(44)
          .justifyContent(FlexAlign.Center)
          .alignItems(VerticalAlign.Center)
          .backgroundColor(AppColors.WHITE)
          .borderRadius(22)
          .border({ width: 1, color: AppColors.BORDER })
          .onClick(() => {
            this.onOpenSettings();
          })
        }
        .width('100%')
        .alignItems(VerticalAlign.Center)
        .margin({ top: 6 })

        Column({ space: 14 }) {
          Row() {
            Text('今日运动小目标')
              .fontSize(13)
              .fontWeight(FontWeight.Medium)
              .fontColor('#D8F3EA')
            Blank()
            Text(this.planPillText())
              .fontSize(12)
              .fontWeight(FontWeight.Medium)
              .fontColor(AppColors.INK)
              .backgroundColor(AppColors.CREAM)
              .borderRadius(12)
              .padding({ left: 10, right: 10, top: 5, bottom: 5 })
          }
          .width('100%')
          .alignItems(VerticalAlign.Center)

          Row({ space: 6 }) {
            Text(this.snapshot.todayMinutes.toString())
              .fontSize(48)
              .fontWeight(FontWeight.Bold)
              .fontColor(AppColors.WHITE)
            Text('/ ' + this.snapshot.targetMinutes.toString() + ' 分钟')
              .fontSize(15)
              .fontColor('#D8F3EA')
              .margin({ bottom: 7 })
          }
          .alignItems(VerticalAlign.Bottom)

          Stack({ alignContent: Alignment.Start }) {
            Row()
              .width('100%')
              .height(8)
              .backgroundColor('#3DFFFFFF')
              .borderRadius(4)
            Row()
              .width(this.progressPercent().toString() + '%')
              .height(8)
              .backgroundColor(AppColors.ORANGE)
              .borderRadius(4)
          }
          .width('100%')
          .height(8)

          Text(this.heroMessage())
            .fontSize(13)
            .fontColor('#EAFBF5')
            .lineHeight(20)
            .width('100%')
        }
        .width('100%')
        .padding(20)
        .backgroundColor(AppColors.GREEN)
        .borderRadius(28)

        if (this.hasActive()) {
          ResumeCard({
            title: this.activeTitle(),
            glyph: this.activeGlyph(),
            iconDomain: this.activeIconDomain(),
            clockText: this.formatActiveClock(),
            paused: this.activePaused(),
            withFamily: this.activeWithFamily(),
            onContinue: () => {
              this.onOpenTraining();
            }
          })
        }

        Row({ space: 8 }) {
          Text('今天的小约定')
            .fontSize(20)
            .fontWeight(FontWeight.Bold)
            .fontColor(AppColors.INK)
            .layoutWeight(1)
          Text(this.completedCount().toString() + ' 个已完成')
            .fontSize(12)
            .fontWeight(FontWeight.Medium)
            .fontColor(AppColors.GREEN)
            .backgroundColor(AppColors.MINT)
            .borderRadius(10)
            .padding({ left: 9, right: 9, top: 5, bottom: 5 })
        }
        .width('100%')
        .alignItems(VerticalAlign.Center)
        .margin({ top: 6 })

        if (this.snapshot.planSkippedToday) {
          Column({ space: 10 }) {
            Text('🌙')
              .fontSize(34)
            Text('今天先休息')
              .fontSize(18)
              .fontWeight(FontWeight.Bold)
              .fontColor(AppColors.INK)
            Text('休息也是运动的一部分。想动的时候，点下面的按钮重新安排。')
              .fontSize(13)
              .fontColor(AppColors.MUTED)
              .lineHeight(20)
              .textAlign(TextAlign.Center)
            Button('想动一动，重新安排')
              .type(ButtonType.Normal)
              .stateEffect(true)
              .fontSize(15)
              .fontWeight(FontWeight.Bold)
              .fontColor(AppColors.WHITE)
              .backgroundColor(AppColors.GREEN)
              .borderRadius(AppMetrics.BUTTON_RADIUS)
              .height(46)
              .width('100%')
              .margin({ top: 4 })
              .onClick(() => {
                this.replanToday();
              })
          }
          .width('100%')
          .padding(20)
          .backgroundColor(AppColors.WHITE)
          .borderRadius(AppMetrics.CARD_RADIUS)
          .border({ width: 1, color: AppColors.BORDER })
        } else if (this.snapshot.planItems.length === 0) {
          Column({ space: 10 }) {
            Text('🧩')
              .fontSize(34)
            Text('今天的约定还在路上')
              .fontSize(18)
              .fontWeight(FontWeight.Bold)
              .fontColor(AppColors.INK)
            Text('可以去玩法库里自己挑一个。')
              .fontSize(13)
              .fontColor(AppColors.MUTED)
            Button('去玩法库看看')
              .type(ButtonType.Normal)
              .stateEffect(true)
              .fontSize(15)
              .fontWeight(FontWeight.Bold)
              .fontColor(AppColors.WHITE)
              .backgroundColor(AppColors.GREEN)
              .borderRadius(AppMetrics.BUTTON_RADIUS)
              .height(46)
              .width('100%')
              .onClick(() => {
                this.onOpenLibrary();
              })
          }
          .width('100%')
          .padding(20)
          .backgroundColor(AppColors.WHITE)
          .borderRadius(AppMetrics.CARD_RADIUS)
          .border({ width: 1, color: AppColors.BORDER })
        } else {
          ForEach(this.snapshot.planItems, (item: PlanItem) => {
            PlanCard({
              title: item.activity.title,
              glyph: glyphForIcon(item.activity.icon),
              iconDomain: primaryDomainOf(item.activity),
              primaryDomain: primaryDomainOf(item.activity),
              reason: item.reason,
              minutes: item.activity.estimatedMinutes,
              completed: item.completed,
              withFamily: !item.activity.canSolo,
              actionMode: this.actionModeFor(item),
              canReplace: this.snapshot.active === null && !item.completed,
              onStart: () => {
                this.handlePlanPrimary(item);
              },
              onOpenDetail: () => {
                this.onOpenDetail(item.activity.id);
              },
              onReplace: () => {
                this.confirmReplace(item);
              }
            })
          }, (item: PlanItem) => item.activity.id + '|' + item.completed.toString() + '|' +
            this.actionModeFor(item))
        }

        Column({ space: 8 }) {
          Row({ space: 8 }) {
            Text('🌱')
              .fontSize(20)
            Text('按自己的节奏来')
              .fontSize(15)
              .fontWeight(FontWeight.Bold)
              .fontColor(AppColors.INK)
          }
          .width('100%')
          .alignItems(VerticalAlign.Center)
          Text('一个约定完成就算赢；不想玩可以换一个，也可以今天先休息。家长可以陪着你，但不用催。')
            .fontSize(13)
            .fontColor(AppColors.MUTED)
            .lineHeight(20)
            .width('100%')
          if (!this.snapshot.planSkippedToday) {
            Text('今天先休息')
              .fontSize(13)
              .fontWeight(FontWeight.Medium)
              .fontColor(AppColors.ORANGE_DARK)
              .padding({ top: 4, bottom: 2 })
              .onClick(() => {
                this.confirmRest();
              })
          }
        }
        .width('100%')
        .padding(16)
        .backgroundColor(AppColors.PEACH_SOFT)
        .borderRadius(22)
        .alignItems(HorizontalAlign.Start)
      }
      .width('100%')
      .padding({ left: AppMetrics.PAGE_PADDING, right: AppMetrics.PAGE_PADDING, top: 10, bottom: 28 })
      .alignItems(HorizontalAlign.Start)
    }
    .width('100%')
    .height('100%')
    .scrollBar(BarState.Off)
    .edgeEffect(EdgeEffect.Spring)
    .backgroundColor(AppColors.CREAM)
  }

  private formatActiveClock(): string {
    const active: TrainingSession | null = this.snapshot.active;
    if (active === null) {
      return '00:00';
    }
    const total: number = active.elapsedSeconds;
    const minutes: number = Math.floor(total / 60);
    const seconds: number = total % 60;
    const minuteText: string = minutes < 10 ? '0' + minutes.toString() : minutes.toString();
    const secondText: string = seconds < 10 ? '0' + seconds.toString() : seconds.toString();
    return minuteText + ':' + secondText;
  }
}
