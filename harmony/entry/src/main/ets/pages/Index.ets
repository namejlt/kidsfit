import { router } from '@kit.ArkUI';
import { promptAction } from '@kit.ArkUI';
import { common } from '@kit.AbilityKit';
import { AppColors } from '../common/Theme';
import { AppSnapshot, createEmptySnapshot } from '../model/Models';
import { store } from '../service/KidsFitStore';
import { HomeView } from '../components/HomeView';
import { LibraryView } from '../components/LibraryView';

@Entry
@Component
struct Index {
  @State snapshot: AppSnapshot = createEmptySnapshot();
  @State loading: boolean = true;
  @State errorMessage: string = '';
  @State retrying: boolean = false;
  @State currentTab: number = 0;

  aboutToAppear(): void {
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
      this.snapshot = store.getSnapshot();
    } catch (error) {
      this.errorMessage = '本地内容还没准备好。点“再试一次”，或重新打开应用看看。';
    } finally {
      this.loading = false;
    }
  }

  private refresh(): void {
    if (store.isInitialized()) {
      this.snapshot = store.getSnapshot();
    }
  }

  private async retryLoad(): Promise<void> {
    if (this.retrying) {
      return;
    }
    this.retrying = true;
    await this.load();
    this.retrying = false;
  }

  private async openDetail(activityId: string): Promise<void> {
    try {
      await router.pushUrl({
        url: 'pages/ActivityDetail',
        params: { activityId: activityId }
      });
    } catch (error) {
      promptAction.showToast({ message: '现在打不开玩法详情，请再试一次' });
    }
  }

  private async openTraining(): Promise<void> {
    this.refresh();
    const active = store.getSnapshot().active;
    if (active === null) {
      promptAction.showToast({ message: '这次练习已经结束啦，回到今日看看' });
      return;
    }
    try {
      await router.pushUrl({
        url: 'pages/Training',
        params: { activityId: active.activityId }
      });
    } catch (error) {
      promptAction.showToast({ message: '现在打不开练习，请再试一次' });
    }
  }

  private async openSettings(): Promise<void> {
    try {
      await router.pushUrl({ url: 'pages/Settings' });
    } catch (error) {
      promptAction.showToast({ message: '现在打不开设置，请再试一次' });
    }
  }

  @Builder
  tabButton(index: number, emoji: string, label: string) {
    Column({ space: 3 }) {
      Text(emoji)
        .fontSize(21)
      Text(label)
        .fontSize(12)
        .fontWeight(this.currentTab === index ? FontWeight.Bold : FontWeight.Medium)
        .fontColor(this.currentTab === index ? AppColors.GREEN : AppColors.MUTED)
    }
    .layoutWeight(1)
    .height(54)
    .justifyContent(FlexAlign.Center)
    .backgroundColor(this.currentTab === index ? AppColors.MINT : AppColors.WHITE)
    .borderRadius(18)
    .onClick(() => {
      this.currentTab = index;
      if (index === 0) {
        this.refresh();
      }
    })
  }

  @Builder
  bottomNav() {
    Row({ space: 10 }) {
      this.tabButton(0, '☀️', '今日')
      this.tabButton(1, '🧸', '玩法')
    }
    .width('100%')
    .padding({ left: 24, right: 24, top: 8, bottom: 14 })
    .backgroundColor(AppColors.WHITE)
    .border({ width: { top: 1 }, color: AppColors.BORDER })
  }

  @Builder
  loadingView() {
    Column({ space: 14 }) {
      Column({ space: 4 }) {
        Text('路小动')
          .fontSize(30)
          .fontWeight(FontWeight.Bold)
          .fontColor(AppColors.GREEN)
        Text('每天一点点，动得刚刚好')
          .fontSize(13)
          .fontColor(AppColors.MUTED)
      }
      .alignItems(HorizontalAlign.Center)
      LoadingProgress()
        .width(32)
        .height(32)
        .color(AppColors.GREEN)
        .margin({ top: 6 })
      Text('正在准备今天的三个小约定…')
        .fontSize(13)
        .fontColor(AppColors.MUTED)
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center)
  }

  @Builder
  errorView() {
    Column({ space: 12 }) {
      Text('🧸')
        .fontSize(40)
      Text('还没准备好')
        .fontSize(21)
        .fontWeight(FontWeight.Bold)
        .fontColor(AppColors.INK)
      Text(this.errorMessage)
        .fontSize(13)
        .fontColor(AppColors.MUTED)
        .textAlign(TextAlign.Center)
        .lineHeight(21)
      Button(this.retrying ? '正在再试…' : '再试一次')
        .type(ButtonType.Normal)
        .stateEffect(true)
        .fontSize(14)
        .fontWeight(FontWeight.Bold)
        .fontColor(AppColors.WHITE)
        .backgroundColor(AppColors.GREEN)
        .borderRadius(16)
        .height(46)
        .width(180)
        .margin({ top: 4 })
        .enabled(!this.retrying)
        .onClick(() => {
          this.retryLoad();
        })
      Text('玩法内容来自安装包内的本地文件，不需要网络。')
        .fontSize(12)
        .fontColor(AppColors.MUTED)
        .textAlign(TextAlign.Center)
        .margin({ top: 4 })
    }
    .width('100%')
    .height('100%')
    .padding(24)
    .justifyContent(FlexAlign.Center)
  }

  build() {
    Column() {
      if (this.loading) {
        Column() {
          this.loadingView()
        }
        .width('100%')
        .layoutWeight(1)
      } else if (this.errorMessage.length > 0) {
        Column() {
          this.errorView()
        }
        .width('100%')
        .layoutWeight(1)
      } else {
        Column() {
          if (this.currentTab === 0) {
            HomeView({
              snapshot: this.snapshot,
              onOpenDetail: (activityId: string) => {
                this.openDetail(activityId);
              },
              onOpenTraining: () => {
                this.openTraining();
              },
              onOpenSettings: () => {
                this.openSettings();
              },
              onOpenLibrary: () => {
                this.currentTab = 1;
              },
              onRefresh: () => {
                this.refresh();
              }
            })
          } else {
            LibraryView({
              snapshot: this.snapshot,
              onOpenDetail: (activityId: string) => {
                this.openDetail(activityId);
              }
            })
          }
        }
        .width('100%')
        .layoutWeight(1)
        this.bottomNav()
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor(AppColors.CREAM)
  }
}
