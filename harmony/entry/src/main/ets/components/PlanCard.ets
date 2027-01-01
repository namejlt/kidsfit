import { AppColors, AppMetrics, domainColor, domainSoftColor } from '../common/Theme';
import { ActivityBadge } from './ActivityBadge';

@Component
export struct PlanCard {
  @Prop title: string = '';
  @Prop glyph: string = '🌟';
  @Prop iconDomain: string = '移动';
  @Prop primaryDomain: string = '移动';
  @Prop reason: string = '';
  @Prop minutes: number = 0;
  @Prop completed: boolean = false;
  @Prop withFamily: boolean = false;
  @Prop actionMode: string = 'start';
  @Prop canReplace: boolean = true;
  onStart: () => void = () => {};
  onOpenDetail: () => void = () => {};
  onReplace: () => void = () => {};

  private primaryLabel(): string {
    if (this.actionMode === 'blocked') {
      return '先完成正在练的';
    }
    if (this.actionMode === 'resume') {
      return '继续这项';
    }
    if (this.completed) {
      return '再练一次';
    }
    if (this.withFamily) {
      return '和家长一起';
    }
    return '开始';
  }

  private primaryColor(): string {
    if (this.actionMode === 'blocked') {
      return AppColors.MUTED;
    }
    if (this.completed || this.actionMode === 'resume') {
      return AppColors.ORANGE_DARK;
    }
    return AppColors.GREEN;
  }

  build() {
    Column({ space: 12 }) {
      Row({ space: 12 }) {
        ActivityBadge({
          glyph: this.glyph,
          domain: this.iconDomain,
          badgeSize: 52
        })
        Column({ space: 5 }) {
          Row({ space: 6 }) {
            Text(this.title)
              .fontSize(17)
              .fontWeight(FontWeight.Bold)
              .fontColor(AppColors.INK)
              .maxLines(2)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
              .layoutWeight(1)
            if (this.completed) {
              Text('⭐')
                .fontSize(18)
            }
          }
          .width('100%')
          .alignItems(VerticalAlign.Top)

          Text(this.reason)
            .fontSize(12)
            .fontColor(AppColors.MUTED)
            .lineHeight(17)
            .maxLines(2)
            .textOverflow({ overflow: TextOverflow.Ellipsis })

          Row({ space: 6 }) {
            Text(this.primaryDomain + ' · ' + this.minutes.toString() + ' 分钟')
              .fontSize(11)
              .fontWeight(FontWeight.Medium)
              .fontColor(domainColor(this.primaryDomain))
              .backgroundColor(domainSoftColor(this.primaryDomain))
              .borderRadius(8)
              .padding({ left: 8, right: 8, top: 3, bottom: 3 })
            if (this.withFamily) {
              Text('需要家长一起')
                .fontSize(11)
                .fontWeight(FontWeight.Medium)
                .fontColor(AppColors.ORANGE_DARK)
                .backgroundColor(AppColors.PEACH)
                .borderRadius(8)
                .padding({ left: 8, right: 8, top: 3, bottom: 3 })
            }
          }
        }
        .layoutWeight(1)
        .alignItems(HorizontalAlign.Start)
      }
      .width('100%')
      .alignItems(VerticalAlign.Top)

      Row({ space: 6 }) {
        Button(this.primaryLabel())
          .type(ButtonType.Normal)
          .stateEffect(true)
          .fontSize(15)
          .fontWeight(FontWeight.Bold)
          .fontColor(AppColors.WHITE)
          .backgroundColor(this.primaryColor())
          .borderRadius(AppMetrics.BUTTON_RADIUS)
          .height(44)
          .layoutWeight(1)
          .enabled(this.actionMode !== 'blocked')
          .onClick(() => {
            this.onStart();
          })
        Text('看玩法')
          .fontSize(13)
          .fontWeight(FontWeight.Medium)
          .fontColor(AppColors.GREEN)
          .padding({ left: 8, right: 8, top: 12, bottom: 12 })
          .onClick(() => {
            this.onOpenDetail();
          })
        if (!this.completed) {
          Text('换一个')
            .fontSize(13)
            .fontWeight(FontWeight.Medium)
            .fontColor(this.canReplace ? AppColors.ORANGE_DARK : AppColors.MUTED)
            .opacity(this.canReplace ? 1 : 0.45)
            .padding({ left: 8, right: 8, top: 12, bottom: 12 })
            .onClick(() => {
              if (this.canReplace) {
                this.onReplace();
              }
            })
        }
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)
    }
    .width('100%')
    .padding(16)
    .backgroundColor(this.completed ? AppColors.MINT_SOFT : AppColors.WHITE)
    .borderRadius(AppMetrics.CARD_RADIUS)
    .border({
      width: 1,
      color: this.completed ? AppColors.MINT : AppColors.BORDER
    })
  }
}

