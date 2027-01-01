import { router } from '@kit.ArkUI';
import { promptAction } from '@kit.ArkUI';
import { common } from '@kit.AbilityKit';
import { AppColors, AppMetrics } from '../common/Theme';
import {
  Activity,
  ageBandLabel,
  AppSnapshot,
  createEmptySnapshot,
  CueModeIds,
  cueLabel,
  DetailParams,
  equipmentText,
  instructionFor,
  levelLabel,
  levelTip,
  primaryDomainOf,
  SessionLevelIds,
  StoreResult
} from '../model/Models';
import { store } from '../service/KidsFitStore';
import { ActivityBadge, glyphForIcon } from '../components/ActivityBadge';
import { CollapsibleHeader } from '../components/CollapsibleHeader';

@Entry
@Component
struct ActivityDetailPage {
  @State activityId: string = '';
  @State activity: Activity | null = null;
  @State snapshot: AppSnapshot = createEmptySnapshot();
  @State loading: boolean = true;
  @State errorMessage: string = '';
  @State selectedLevel: string = SessionLevelIds.BASE;
  @State selectedCue: string = CueModeIds.LISTEN;
  @State expandedSection: string = '';
  private starting: boolean = false;

  aboutToAppear(): void {
    const params: DetailParams | null = router.getParams() as DetailParams | null;
    if (params !== null && typeof params.activityId === 'string') {
      this.activityId = params.activityId;
    }
    this.load();
  }

  onPageShow(): void {
    if (store.isInitialized()) {
      this.refresh();
    }
  }

  private async load(): Promise<void> {
    this.loading = true;
    this.errorMessage = '';
    try {
      await store.init(getContext(this) as common.UIAbilityContext);
      this.refresh();
    } catch (error) {
      this.errorMessage = '本地玩法内容还没准备好。请检查安装包后重试。';
    } finally {
      this.loading = false;
    }
  }

  private refresh(): void {
    this.snapshot = store.getSnapshot();
    this.activity = store.findActivity(this.activityId);
  }

  private otherSessionActive(): boolean {
    if (this.snapshot.active === null) {
      return false;
    }
    return this.snapshot.active.activityId !== this.activityId;
  }

  private sameSessionActive(): boolean {
    if (this.snapshot.active === null) {
      return false;
    }
    return this.snapshot.active.activityId === this.activityId;
  }

  private toggleSection(key: string): void {
    this.expandedSection = this.expandedSection === key ? '' : key;
  }

  private goBack(): void {
    try {
      router.back();
    } catch (error) {
      // The page can already be the first page if it was opened directly.
    }
  }

  private async openTraining(): Promise<void> {
    await router.pushUrl({
      url: 'pages/Training',
      params: { activityId: this.activityId }
    });
  }

  private async begin(withFamily: boolean): Promise<void> {
    if (this.starting || this.activity === null) {
      return;
    }
    const activity: Activity = this.activity;
    if (this.sameSessionActive()) {
      await this.openTraining();
      return;
    }
    if (this.otherSessionActive()) {
      promptAction.showToast({ message: '先把正在练的那项完成，再开始新的约定哦' });
      return;
    }
    this.starting = true;
    try {
      const result: StoreResult = await store.startSession(activity.id, {
        level: this.selectedLevel,
        cueMode: this.selectedCue,
        withFamily: withFamily
      });
      promptAction.showToast({ message: result.message });
      if (result.ok) {
        await this.openTraining();
      }
    } catch (error) {
      promptAction.showToast({ message: '现在没能开始，请再试一次' });
    } finally {
      this.starting = false;
      if (store.isInitialized()) {
        this.refresh();
      }
    }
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
          this.goBack();
        })
      Text('玩法详情')
        .fontSize(18)
        .fontWeight(FontWeight.Bold)
        .fontColor(AppColors.INK)
        .margin({ left: 12 })
        .layoutWeight(1)
      Text('先看再动')
        .fontSize(12)
        .fontWeight(FontWeight.Medium)
        .fontColor(AppColors.GREEN)
        .backgroundColor(AppColors.MINT)
        .borderRadius(12)
        .padding({ left: 10, right: 10, top: 5, bottom: 5 })
    }
    .width('100%')
    .height(62)
    .padding({ left: 20, right: 20 })
    .alignItems(VerticalAlign.Center)
  }

  @Builder
  levelChip(level: string) {
    Text(levelLabel(level))
      .fontSize(13)
      .fontWeight(this.selectedLevel === level ? FontWeight.Bold : FontWeight.Medium)
      .fontColor(this.selectedLevel === level ? AppColors.WHITE : AppColors.INK)
      .backgroundColor(this.selectedLevel === level ? AppColors.GREEN : AppColors.SURFACE)
      .border({ width: 1, color: this.selectedLevel === level ? AppColors.GREEN : AppColors.BORDER })
      .borderRadius(15)
      .padding({ left: 12, right: 12, top: 8, bottom: 8 })
      .margin({ right: 8, bottom: 8 })
      .onClick(() => {
        this.selectedLevel = level;
      })
  }

  @Builder
  cueChip(cueMode: string) {
    Text(cueLabel(cueMode))
      .fontSize(13)
      .fontWeight(this.selectedCue === cueMode ? FontWeight.Bold : FontWeight.Medium)
      .fontColor(this.selectedCue === cueMode ? AppColors.WHITE : AppColors.INK)
      .backgroundColor(this.selectedCue === cueMode ? AppColors.GREEN : AppColors.SURFACE)
      .border({ width: 1, color: this.selectedCue === cueMode ? AppColors.GREEN : AppColors.BORDER })
      .borderRadius(15)
      .padding({ left: 12, right: 12, top: 8, bottom: 8 })
      .onClick(() => {
        this.selectedCue = cueMode;
      })
  }

  @Builder
  heroCard(activity: Activity) {
    Column({ space: 12 }) {
      Row({ space: 14 }) {
        ActivityBadge({
          glyph: glyphForIcon(activity.icon),
          domain: primaryDomainOf(activity),
          badgeSize: 66
        })
        Column({ space: 5 }) {
          Text(activity.title)
            .fontSize(23)
            .fontWeight(FontWeight.Bold)
            .fontColor(AppColors.INK)
            .lineHeight(29)
            .width('100%')
          Text(ageBandLabel(activity.ageBand) + ' · 约 ' + activity.estimatedMinutes.toString() +
            ' 分钟 · ' + primaryDomainOf(activity))
            .fontSize(13)
            .fontColor(AppColors.MUTED)
            .width('100%')
          Row({ space: 6 }) {
            Text(activity.canSolo ? '可以自己试试' : '需要家长一起')
              .fontSize(11)
              .fontWeight(FontWeight.Medium)
              .fontColor(activity.canSolo ? AppColors.GREEN : AppColors.ORANGE_DARK)
              .backgroundColor(activity.canSolo ? AppColors.MINT : AppColors.PEACH)
              .borderRadius(9)
              .padding({ left: 8, right: 8, top: 4, bottom: 4 })
            if (activity.canWithFamily) {
              Text('也可以和家长一起')
                .fontSize(11)
                .fontWeight(FontWeight.Medium)
                .fontColor(AppColors.GREEN)
                .backgroundColor(AppColors.MINT_SOFT)
                .borderRadius(9)
                .padding({ left: 8, right: 8, top: 4, bottom: 4 })
            }
          }
        }
        .layoutWeight(1)
        .alignItems(HorizontalAlign.Start)
      }
      .width('100%')
      .alignItems(VerticalAlign.Top)

      Column({ space: 5 }) {
        Text('这个玩法是什么')
          .fontSize(12)
          .fontWeight(FontWeight.Medium)
          .fontColor(AppColors.GREEN)
          .width('100%')
        Text(activity.howToPlay)
          .fontSize(14)
          .fontColor(AppColors.INK)
          .lineHeight(21)
          .width('100%')
      }
      .width('100%')
      .padding(12)
      .backgroundColor(AppColors.MINT_SOFT)
      .borderRadius(15)
      .alignItems(HorizontalAlign.Start)

      Text('器材：' + equipmentText(activity) + '  ·  不需要屏幕也能玩')
        .fontSize(12)
        .fontColor(AppColors.MUTED)
        .lineHeight(18)
        .width('100%')
    }
    .width('100%')
    .padding(18)
    .backgroundColor(AppColors.WHITE)
    .borderRadius(AppMetrics.CARD_RADIUS)
    .border({ width: 1, color: AppColors.BORDER })
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  safetyBody(activity: Activity) {
    Column({ space: 10 }) {
      Divider()
        .color(AppColors.BORDER)
        .margin({ top: 4, bottom: 4 })
      Text('先看环境，再开始')
        .fontSize(13)
        .fontWeight(FontWeight.Bold)
        .fontColor(AppColors.INK)
        .width('100%')
      Text(activity.safety)
        .fontSize(13)
        .fontColor(AppColors.INK)
        .lineHeight(21)
        .width('100%')
      Column({ space: 5 }) {
        Text('出现这些情况，就停下来')
          .fontSize(13)
          .fontWeight(FontWeight.Bold)
          .fontColor(AppColors.DANGER)
          .width('100%')
        Text(activity.stopConditions)
          .fontSize(13)
          .fontColor(AppColors.INK)
          .lineHeight(21)
          .width('100%')
      }
      .width('100%')
      .padding(12)
      .backgroundColor(AppColors.PEACH_SOFT)
      .borderRadius(14)
      .alignItems(HorizontalAlign.Start)
      Text('不疼、不憋气、不勉强。累了或不想做，随时可以休息；这不是比赛。')
        .fontSize(12)
        .fontColor(AppColors.MUTED)
        .lineHeight(19)
        .width('100%')
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  stepsBody(activity: Activity) {
    Column({ space: 10 }) {
      Divider()
        .color(AppColors.BORDER)
        .margin({ top: 4, bottom: 4 })
      ForEach(activity.steps, (step: string, index: number) => {
        Row({ space: 10 }) {
          Text((index + 1).toString())
            .fontSize(13)
            .fontWeight(FontWeight.Bold)
            .fontColor(AppColors.WHITE)
            .textAlign(TextAlign.Center)
            .width(26)
            .height(26)
            .backgroundColor(AppColors.GREEN)
            .borderRadius(13)
          Text(step)
            .fontSize(14)
            .fontColor(AppColors.INK)
            .lineHeight(21)
            .layoutWeight(1)
        }
        .width('100%')
        .alignItems(VerticalAlign.Top)
      }, (step: string, index: number) => index.toString() + '-' + step)
      Column({ space: 4 }) {
        Text('想调一调？')
          .fontSize(12)
          .fontWeight(FontWeight.Bold)
          .fontColor(AppColors.GREEN)
          .width('100%')
        Text('降低一步：' + activity.lowerStep)
          .fontSize(12)
          .fontColor(AppColors.MUTED)
          .lineHeight(19)
          .width('100%')
        Text('挑战一步：' + activity.progressStep)
          .fontSize(12)
          .fontColor(AppColors.MUTED)
          .lineHeight(19)
          .width('100%')
      }
      .width('100%')
      .padding(12)
      .backgroundColor(AppColors.SURFACE)
      .borderRadius(14)
      .alignItems(HorizontalAlign.Start)
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  evidenceBody(activity: Activity) {
    Column({ space: 9 }) {
      Divider()
        .color(AppColors.BORDER)
        .margin({ top: 4, bottom: 4 })
      Text(activity.evidenceLabel)
        .fontSize(13)
        .fontWeight(FontWeight.Bold)
        .fontColor(AppColors.INK)
        .lineHeight(20)
        .width('100%')
      Text('设计意图：' + activity.designLabel)
        .fontSize(13)
        .fontColor(AppColors.INK)
        .lineHeight(20)
        .width('100%')
      Column({ space: 4 }) {
        Text('能期待什么，不能证明什么')
          .fontSize(13)
          .fontWeight(FontWeight.Bold)
          .fontColor(AppColors.GREEN)
          .width('100%')
        Text(activity.evidenceBoundary)
          .fontSize(13)
          .fontColor(AppColors.INK)
          .lineHeight(20)
          .width('100%')
      }
      .width('100%')
      .padding(12)
      .backgroundColor(AppColors.MINT_SOFT)
      .borderRadius(14)
      .alignItems(HorizontalAlign.Start)
      Text('内容审核备注：' + activity.reviewNote)
        .fontSize(12)
        .fontColor(AppColors.MUTED)
        .lineHeight(19)
        .width('100%')
      if (activity.sourceRefs.length > 0) {
        Text('参考资料：' + activity.sourceRefs.join('；'))
          .fontSize(11)
          .fontColor(AppColors.MUTED)
          .lineHeight(18)
          .width('100%')
      }
      Text('本内容用于日常身体活动启蒙，不用于诊断、治疗，也不能替代医生或康复师的专业建议。')
        .fontSize(12)
        .fontColor(AppColors.ORANGE_DARK)
        .lineHeight(19)
        .width('100%')
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  content(activity: Activity) {
    Scroll() {
      Column({ space: 12 }) {
        this.heroCard(activity)

        Column({ space: 6 }) {
          Text('今天想怎么玩')
            .fontSize(16)
            .fontWeight(FontWeight.Bold)
            .fontColor(AppColors.INK)
            .width('100%')
          Text('难度')
            .fontSize(12)
            .fontColor(AppColors.MUTED)
            .width('100%')
            .margin({ top: 2 })
          Flex({ direction: FlexDirection.Row, wrap: FlexWrap.Wrap }) {
            ForEach(SessionLevelIds.ALL, (level: string) => {
              this.levelChip(level)
            }, (level: string) => level)
          }
          .width('100%')
          Text('提示方式')
            .fontSize(12)
            .fontColor(AppColors.MUTED)
            .width('100%')
            .margin({ top: 2 })
          Row({ space: 8 }) {
            this.cueChip(CueModeIds.LISTEN)
            this.cueChip(CueModeIds.DEMO)
          }
          .width('100%')
          Text(levelTip(this.selectedLevel))
            .fontSize(12)
            .fontColor(AppColors.MUTED)
            .lineHeight(19)
            .width('100%')
            .padding({ left: 10, right: 10, top: 8, bottom: 8 })
            .backgroundColor(AppColors.SURFACE)
            .borderRadius(12)
          if (activity.canSolo && activity.canWithFamily) {
            Row({ space: 10 }) {
              Button(this.starting ? '准备中…' : (this.sameSessionActive() ? '继续这项' : '自己开始'))
                .type(ButtonType.Normal)
                .stateEffect(true)
                .fontSize(15)
                .fontWeight(FontWeight.Bold)
                .fontColor(AppColors.WHITE)
                .backgroundColor(AppColors.GREEN)
                .borderRadius(AppMetrics.BUTTON_RADIUS)
                .height(AppMetrics.BUTTON_HEIGHT)
                .layoutWeight(1)
                .enabled(this.starting ? false : !this.otherSessionActive())
                .onClick(() => {
                  this.begin(false);
                })
              Button('和家长一起')
                .type(ButtonType.Normal)
                .stateEffect(true)
                .fontSize(15)
                .fontWeight(FontWeight.Bold)
                .fontColor(AppColors.ORANGE_DARK)
                .backgroundColor(AppColors.PEACH)
                .borderRadius(AppMetrics.BUTTON_RADIUS)
                .height(AppMetrics.BUTTON_HEIGHT)
                .layoutWeight(1)
                .enabled(this.starting ? false : !this.otherSessionActive())
                .onClick(() => {
                  this.begin(true);
                })
            }
            .width('100%')
          } else {
            Button(this.starting ? '准备中…' : (activity.canSolo ?
              (this.sameSessionActive() ? '继续这项' : '自己开始') : '和家长一起开始'))
              .type(ButtonType.Normal)
              .stateEffect(true)
              .fontSize(16)
              .fontWeight(FontWeight.Bold)
              .fontColor(AppColors.WHITE)
              .backgroundColor(activity.canSolo ? AppColors.GREEN : AppColors.ORANGE_DARK)
              .borderRadius(AppMetrics.BUTTON_RADIUS)
              .height(AppMetrics.BUTTON_HEIGHT)
              .width('100%')
              .enabled(this.starting ? false : !this.otherSessionActive())
              .onClick(() => {
                this.begin(!activity.canSolo);
              })
          }
          if (this.otherSessionActive()) {
            Text('还有一项正在练。先完成那一项，或回去继续它，再开始新的玩法。')
              .fontSize(12)
              .fontColor(AppColors.ORANGE_DARK)
              .lineHeight(19)
              .width('100%')
              .padding({ left: 10, right: 10, top: 8, bottom: 8 })
              .backgroundColor(AppColors.YELLOW_SOFT)
              .borderRadius(12)
          }
          if (this.selectedLevel !== SessionLevelIds.BASE) {
            Text('现在的玩法：' + instructionFor(activity, this.selectedLevel))
              .fontSize(12)
              .fontColor(AppColors.INK)
              .lineHeight(19)
              .width('100%')
              .padding({ left: 10, right: 10, top: 8, bottom: 8 })
              .backgroundColor(AppColors.MINT_SOFT)
              .borderRadius(12)
          }
        }
        .width('100%')
        .padding(17)
        .backgroundColor(AppColors.WHITE)
        .borderRadius(AppMetrics.CARD_RADIUS)
        .border({ width: 1, color: AppColors.BORDER })
        .alignItems(HorizontalAlign.Start)

        Column() {
          CollapsibleHeader({
            title: '安全须知',
            subtitle: '开始前先看环境和停止信号',
            expanded: this.expandedSection === 'safety',
            onToggle: () => {
              this.toggleSection('safety');
            }
          })
          if (this.expandedSection === 'safety') {
            this.safetyBody(activity)
          }
        }
        .width('100%')
        .padding(16)
        .backgroundColor(AppColors.WHITE)
        .borderRadius(20)
        .border({ width: 1, color: AppColors.BORDER })

        Column() {
          CollapsibleHeader({
            title: '一步一步做',
            subtitle: '跟着口令或动作卡，慢慢来',
            expanded: this.expandedSection === 'steps',
            onToggle: () => {
              this.toggleSection('steps');
            }
          })
          if (this.expandedSection === 'steps') {
            this.stepsBody(activity)
          }
        }
        .width('100%')
        .padding(16)
        .backgroundColor(AppColors.WHITE)
        .borderRadius(20)
        .border({ width: 1, color: AppColors.BORDER })

        Column() {
          CollapsibleHeader({
            title: '证据边界',
            subtitle: '这个玩法能帮助什么、不能证明什么',
            expanded: this.expandedSection === 'evidence',
            onToggle: () => {
              this.toggleSection('evidence');
            }
          })
          if (this.expandedSection === 'evidence') {
            this.evidenceBody(activity)
          }
        }
        .width('100%')
        .padding(16)
        .backgroundColor(AppColors.WHITE)
        .borderRadius(20)
        .border({ width: 1, color: AppColors.BORDER })

        Text('先看，再动。按自己的节奏来就好。')
          .fontSize(12)
          .fontColor(AppColors.MUTED)
          .textAlign(TextAlign.Center)
          .width('100%')
          .padding({ top: 4, bottom: 10 })
      }
      .width('100%')
      .padding({ left: 20, right: 20, top: 4, bottom: 20 })
    }
    .width('100%')
    .layoutWeight(1)
    .scrollBar(BarState.Off)
    .edgeEffect(EdgeEffect.Spring)
  }

  @Builder
  loadingView() {
    Column({ space: 12 }) {
      LoadingProgress()
        .width(36)
        .height(36)
        .color(AppColors.GREEN)
      Text('正在准备玩法…')
        .fontSize(14)
        .fontColor(AppColors.MUTED)
    }
    .width('100%')
    .layoutWeight(1)
    .justifyContent(FlexAlign.Center)
  }

  @Builder
  messageView(title: string, message: string, showRetry: boolean) {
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
      if (showRetry) {
        Button('再试一次')
          .type(ButtonType.Normal)
          .stateEffect(true)
          .fontSize(14)
          .fontWeight(FontWeight.Bold)
          .fontColor(AppColors.WHITE)
          .backgroundColor(AppColors.GREEN)
          .borderRadius(16)
          .height(44)
          .onClick(() => {
            this.load();
          })
      }
    }
    .width('100%')
    .layoutWeight(1)
    .padding(24)
    .justifyContent(FlexAlign.Center)
  }

  build() {
    Column() {
      this.topBar()
      if (this.loading) {
        this.loadingView()
      } else if (this.errorMessage.length > 0) {
        this.messageView('玩法还没准备好', this.errorMessage, true)
      } else if (this.activity === null) {
        this.messageView('没有找到这个玩法', '它可能已经换了名字。回到玩法库重新选一个吧。', false)
      } else {
        this.content(this.activity as Activity)
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor(AppColors.CREAM)
  }
}
