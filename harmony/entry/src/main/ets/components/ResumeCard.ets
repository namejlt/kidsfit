import { AppColors, AppMetrics } from '../common/Theme';
import { ActivityBadge } from './ActivityBadge';

@Component
export struct ResumeCard {
  @Prop title: string = '';
  @Prop glyph: string = '🌟';
  @Prop iconDomain: string = '移动';
  @Prop clockText: string = '00:00';
  @Prop paused: boolean = false;
  @Prop withFamily: boolean = false;
  onContinue: () => void = () => {};

  build() {
    Column({ space: 12 }) {
      Row({ space: 12 }) {
        ActivityBadge({
          glyph: this.glyph,
          domain: this.iconDomain,
          badgeSize: 50
        })
        Column({ space: 3 }) {
          Text('正在进行')
            .fontSize(12)
            .fontWeight(FontWeight.Medium)
            .fontColor(AppColors.ORANGE_DARK)
          Text(this.title)
            .fontSize(17)
            .fontWeight(FontWeight.Bold)
            .fontColor(AppColors.INK)
            .maxLines(2)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
          Text((this.withFamily ? '和家长一起' : '自己试试') + ' · 已用时 ' + this.clockText +
            (this.paused ? ' · 已暂停' : ' · 计时中'))
            .fontSize(12)
            .fontColor(AppColors.MUTED)
            .lineHeight(17)
        }
        .layoutWeight(1)
        .alignItems(HorizontalAlign.Start)
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)

      Button(this.paused ? '回来继续' : '回到练习')
        .type(ButtonType.Normal)
        .stateEffect(true)
        .fontSize(16)
        .fontWeight(FontWeight.Bold)
        .fontColor(AppColors.INK)
        .backgroundColor(AppColors.ORANGE)
        .borderRadius(AppMetrics.BUTTON_RADIUS)
        .height(48)
        .width('100%')
        .onClick(() => {
          this.onContinue();
        })
    }
    .width('100%')
    .padding(16)
    .backgroundColor(AppColors.YELLOW_SOFT)
    .borderRadius(AppMetrics.CARD_RADIUS)
    .border({
      width: 1,
      color: '#FFE3AE'
    })
  }
}

