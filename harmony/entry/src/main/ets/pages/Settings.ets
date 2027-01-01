import { router } from '@kit.ArkUI';
import { promptAction } from '@kit.ArkUI';
import { common } from '@kit.AbilityKit';
import { AppColors, AppMetrics } from '../common/Theme';
import {
  ageBandLabel,
  AgeBandIds,
  AppSettings,
  AppSnapshot,
  createEmptySnapshot,
  defaultMinutesForBand,
  StoreResult
} from '../model/Models';
import { store } from '../service/KidsFitStore';
import {
  soundCueLabel,
  soundCueOptions,
  SoundCueOption,
  soundService
} from '../service/SoundService';

@Entry
@Component
struct SettingsPage {
  @State snapshot: AppSnapshot = createEmptySnapshot();
  @State loading: boolean = true;
  @State errorMessage: string = '';
  @State nickname: string = '小勇士';
  @State ageBand: string = AgeBandIds.BAND_6_8;
  @State dailyMinutes: number = 15;
  @State soundEnabled: boolean = true;
  @State saving: boolean = false;
  @State previewingCue: string = '';
  private bands: string[] = [AgeBandIds.BAND_3_5, AgeBandIds.BAND_6_8, AgeBandIds.BAND_9_12];
  private cueOptions: SoundCueOption[] = soundCueOptions();

  aboutToAppear(): void {
    this.load();
  }

  private async load(): Promise<void> {
    this.loading = true;
    this.errorMessage = '';
    try {
      await store.init(getContext(this) as common.UIAbilityContext);
      const snapshot: AppSnapshot = store.getSnapshot();
      this.snapshot = snapshot;
      this.applySettings(snapshot.settings);
    } catch (error) {
      this.errorMessage = '本地设置还没准备好，请再试一次。';
    } finally {
      this.loading = false;
    }
  }

  private applySettings(settings: AppSettings): void {
    this.nickname = settings.nickname;
    this.ageBand = settings.ageBand;
    this.dailyMinutes = settings.dailyMinutes;
    this.soundEnabled = settings.soundEnabled;
  }

  private chooseAgeBand(band: string): void {
    this.ageBand = band;
    this.dailyMinutes = defaultMinutesForBand(band);
  }

  private async save(): Promise<void> {
    if (this.saving) {
      return;
    }
    const trimmed: string = this.nickname.trim();
    if (trimmed.length === 0) {
      promptAction.showToast({ message: '先写一个称呼吧，“小勇士”也可以' });
      return;
    }
    this.saving = true;
    try {
      const settings: AppSettings = {
        nickname: trimmed,
        ageBand: this.ageBand,
        dailyMinutes: defaultMinutesForBand(this.ageBand),
        soundEnabled: this.soundEnabled
      };
      const result: StoreResult = await store.saveSettings(settings);
      this.snapshot = store.getSnapshot();
      this.applySettings(this.snapshot.settings);
      promptAction.showToast({ message: result.message });
    } catch (error) {
      promptAction.showToast({ message: '这次没保存好，请再试一次' });
    } finally {
      this.saving = false;
      this.loading = false;
    }
  }

  private async testSound(cue: string): Promise<void> {
    if (this.previewingCue.length > 0) {
      return;
    }
    this.previewingCue = cue;
    try {
      const started: boolean = await soundService.playCue(getContext(this) as common.UIAbilityContext, cue);
      if (started) {
        promptAction.showToast({
          message: '试听：' + soundCueLabel(cue) + '。这是项目合成的原创提示音'
        });
      } else {
        promptAction.showToast({ message: '这台设备暂时没能播放提示音，步骤卡仍然可以正常使用' });
      }
    } catch (error) {
      promptAction.showToast({ message: '这台设备暂时没能播放提示音，步骤卡仍然可以正常使用' });
    } finally {
      this.previewingCue = '';
    }
  }

  private confirmClear(): void {
    AlertDialog.show({
      title: '清除本机记录？',
      message: '会删除这台设备上的昵称、年龄选择、练习记录和正在进行的练习，并恢复默认设置。清除后不能找回。',
      autoCancel: true,
      alignment: DialogAlignment.Center,
      primaryButton: {
        value: '再想想',
        action: () => {
        }
      },
      secondaryButton: {
        value: '清除记录',
        fontColor: AppColors.DANGER,
        action: () => {
          this.clearEverything();
        }
      }
    });
  }

  private async clearEverything(): Promise<void> {
    try {
      const result: StoreResult = await store.clearLocalData();
      this.snapshot = store.getSnapshot();
      this.applySettings(this.snapshot.settings);
      promptAction.showToast({ message: result.message });
    } catch (error) {
      promptAction.showToast({ message: '刚才没清干净，请再试一次' });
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
          router.back();
        })
      Text('我的小设置')
        .fontSize(18)
        .fontWeight(FontWeight.Bold)
        .fontColor(AppColors.INK)
        .margin({ left: 12 })
        .layoutWeight(1)
      Text('只存本机')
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
  ageOption(band: string) {
    Text(ageBandLabel(band))
      .fontSize(13)
      .fontWeight(this.ageBand === band ? FontWeight.Bold : FontWeight.Medium)
      .fontColor(this.ageBand === band ? AppColors.WHITE : AppColors.INK)
      .backgroundColor(this.ageBand === band ? AppColors.GREEN : AppColors.SURFACE)
      .border({ width: 1, color: this.ageBand === band ? AppColors.GREEN : AppColors.BORDER })
      .borderRadius(16)
      .padding({ left: 14, right: 14, top: 10, bottom: 10 })
      .margin({ right: 8 })
      .onClick(() => {
        this.chooseAgeBand(band);
      })
  }

  @Builder
  cuePreviewButton(option: SoundCueOption) {
    Button(this.previewingCue === option.cue ? '正在试听…' : '▶ 试听·' + option.label)
      .type(ButtonType.Normal)
      .stateEffect(true)
      .fontSize(13)
      .fontWeight(FontWeight.Medium)
      .fontColor(AppColors.ORANGE_DARK)
      .backgroundColor(AppColors.PEACH_SOFT)
      .border({ width: 1, color: AppColors.PEACH })
      .borderRadius(14)
      .height(42)
      .padding({ left: 8, right: 8 })
      .layoutWeight(1)
      .enabled(this.previewingCue.length === 0)
      .onClick(() => {
        this.testSound(option.cue);
      })
  }

  @Builder
  loadingView() {
    Column({ space: 12 }) {
      LoadingProgress()
        .width(36)
        .height(36)
        .color(AppColors.GREEN)
      Text('正在打开设置…')
        .fontSize(14)
        .fontColor(AppColors.MUTED)
    }
    .width('100%')
    .layoutWeight(1)
    .justifyContent(FlexAlign.Center)
  }

  @Builder
  errorView() {
    Column({ space: 12 }) {
      Text(this.errorMessage)
        .fontSize(14)
        .fontColor(AppColors.MUTED)
        .textAlign(TextAlign.Center)
        .lineHeight(21)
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
        this.errorView()
      } else {
        Scroll() {
          Column({ space: 12 }) {
            Column({ space: 8 }) {
              Row({ space: 7 }) {
                Text('🔒')
                  .fontSize(17)
                Text('这里只有你和这台设备')
                  .fontSize(16)
                  .fontWeight(FontWeight.Bold)
                  .fontColor(AppColors.INK)
                  .layoutWeight(1)
              }
              .width('100%')
              .alignItems(VerticalAlign.Center)
              Text('不用登录，不联网，不收集账号、位置、通讯录或健康数据。昵称、年龄选择、设置和练习记录只保存在这台设备本机，不会上传。')
                .fontSize(13)
                .fontColor(AppColors.INK)
                .lineHeight(21)
                .width('100%')
            }
            .width('100%')
            .padding(17)
            .backgroundColor(AppColors.MINT_SOFT)
            .borderRadius(22)
            .alignItems(HorizontalAlign.Start)

            Column({ space: 12 }) {
              Text('怎么称呼你')
                .fontSize(16)
                .fontWeight(FontWeight.Bold)
                .fontColor(AppColors.INK)
                .width('100%')
              TextInput({ placeholder: '小勇士', text: this.nickname })
                .height(46)
                .maxLength(12)
                .fontSize(14)
                .fontColor(AppColors.INK)
                .placeholderColor(AppColors.MUTED)
                .backgroundColor(AppColors.SURFACE)
                .borderRadius(16)
                .border({ width: 1, color: AppColors.BORDER })
                .padding({ left: 14, right: 14 })
                .width('100%')
                .onChange((value: string) => {
                  this.nickname = value;
                })
              Text('最多 12 个字，会用在今日的问候里。')
                .fontSize(12)
                .fontColor(AppColors.MUTED)
                .width('100%')

              Divider()
                .color(AppColors.BORDER)
                .margin({ top: 2, bottom: 2 })

              Text('现在几岁啦')
                .fontSize(16)
                .fontWeight(FontWeight.Bold)
                .fontColor(AppColors.INK)
                .width('100%')
              Row() {
                ForEach(this.bands, (band: string) => {
                  this.ageOption(band)
                }, (band: string) => band)
              }
              .width('100%')
              Text('用来挑适合的玩法和每日建议时长。选一个年龄范围就好，我们只把它存在本机。')
                .fontSize(12)
                .fontColor(AppColors.MUTED)
                .lineHeight(19)
                .width('100%')
              Row({ space: 8 }) {
                Text('每日活动小目标')
                  .fontSize(13)
                  .fontColor(AppColors.INK)
                  .layoutWeight(1)
                Text(this.dailyMinutes.toString() + ' 分钟')
                  .fontSize(16)
                  .fontWeight(FontWeight.Bold)
                  .fontColor(AppColors.GREEN)
              }
              .width('100%')
              .padding({ left: 12, right: 12, top: 11, bottom: 11 })
              .backgroundColor(AppColors.YELLOW_SOFT)
              .borderRadius(14)
              .alignItems(VerticalAlign.Center)
              Text('这是一个温和的参考，不是必须完成的指标。不舒服或不想动的时候，休息更重要。')
                .fontSize(12)
                .fontColor(AppColors.MUTED)
                .lineHeight(19)
                .width('100%')
            }
            .width('100%')
            .padding(17)
            .backgroundColor(AppColors.WHITE)
            .borderRadius(AppMetrics.CARD_RADIUS)
            .border({ width: 1, color: AppColors.BORDER })
            .alignItems(HorizontalAlign.Start)

            Column({ space: 12 }) {
              Row({ space: 10 }) {
                Column({ space: 3 }) {
                  Text('练习提示音')
                    .fontSize(16)
                    .fontWeight(FontWeight.Bold)
                    .fontColor(AppColors.INK)
                    .width('100%')
                  Text(this.soundEnabled ? '开始、继续、换一步、完成或提前停下时，各播放一声短短的提示音。' :
                    '已选择静音：练习时只保留文字和动作卡，不播放提示音。')
                    .fontSize(12)
                    .fontColor(AppColors.MUTED)
                    .lineHeight(19)
                    .width('100%')
                }
                .layoutWeight(1)
                .alignItems(HorizontalAlign.Start)
                Toggle({ type: ToggleType.Switch, isOn: this.soundEnabled })
                  .selectedColor(AppColors.GREEN)
                  .onChange((isOn: boolean) => {
                    this.soundEnabled = isOn;
                  })
              }
              .width('100%')
              .alignItems(VerticalAlign.Center)
              Row({ space: 8 }) {
                ForEach(this.cueOptions.slice(0, 2), (option: SoundCueOption) => {
                  this.cuePreviewButton(option)
                }, (option: SoundCueOption) => option.cue)
              }
              .width('100%')
              Row({ space: 8 }) {
                ForEach(this.cueOptions.slice(2, 4), (option: SoundCueOption) => {
                  this.cuePreviewButton(option)
                }, (option: SoundCueOption) => option.cue)
              }
              .width('100%')
              Text('四个提示音都是项目自己合成的原创 WAV，没有录音或第三方旋律。试听不受上方开关影响；点“保存设置”后，练习时按开关决定是否静音。没有声音也不影响步骤卡和计时。')
                .fontSize(12)
                .fontColor(AppColors.MUTED)
                .lineHeight(19)
                .width('100%')
            }
            .width('100%')
            .padding(17)
            .backgroundColor(AppColors.WHITE)
            .borderRadius(AppMetrics.CARD_RADIUS)
            .border({ width: 1, color: AppColors.BORDER })
            .alignItems(HorizontalAlign.Start)

            Button(this.saving ? '正在保存…' : '保存设置')
              .type(ButtonType.Normal)
              .stateEffect(true)
              .fontSize(16)
              .fontWeight(FontWeight.Bold)
              .fontColor(AppColors.WHITE)
              .backgroundColor(AppColors.GREEN)
              .borderRadius(AppMetrics.BUTTON_RADIUS)
              .height(AppMetrics.BUTTON_HEIGHT)
              .width('100%')
              .enabled(!this.saving)
              .onClick(() => {
                this.save();
              })

            Column({ space: 7 }) {
              Text('内容与数据')
                .fontSize(12)
                .fontWeight(FontWeight.Bold)
                .fontColor(AppColors.MUTED)
                .width('100%')
              Text('玩法内容包 ' + this.snapshot.catalogVersion + ' · 内容审核状态：' + this.snapshot.catalogReviewStatus)
                .fontSize(12)
                .fontColor(AppColors.MUTED)
                .lineHeight(19)
                .width('100%')
              Text('每次完成或“今天先不想”都会留下一条本机记录；最多保留最近 120 条。这里没有账号、排行榜或云端同步。')
                .fontSize(12)
                .fontColor(AppColors.MUTED)
                .lineHeight(19)
                .width('100%')
            }
            .width('100%')
            .padding({ left: 4, right: 4, top: 4 })
            .alignItems(HorizontalAlign.Start)

            Button('清除本机记录')
              .type(ButtonType.Normal)
              .stateEffect(true)
              .fontSize(14)
              .fontWeight(FontWeight.Medium)
              .fontColor(AppColors.DANGER)
              .backgroundColor(AppColors.WHITE)
              .border({ width: 1, color: AppColors.DANGER })
              .borderRadius(16)
              .height(46)
              .width('100%')
              .onClick(() => {
                this.confirmClear();
              })

            Text('路小动 · 鸿蒙原生预览版 0.1.0')
              .fontSize(12)
              .fontColor(AppColors.MUTED)
              .textAlign(TextAlign.Center)
              .width('100%')
              .padding({ top: 4, bottom: 12 })
          }
          .width('100%')
          .padding({ left: 20, right: 20, top: 4, bottom: 16 })
        }
        .width('100%')
        .layoutWeight(1)
        .scrollBar(BarState.Off)
        .edgeEffect(EdgeEffect.Spring)
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor(AppColors.CREAM)
  }
}
