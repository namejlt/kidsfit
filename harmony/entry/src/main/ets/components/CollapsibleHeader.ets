import { AppColors } from '../common/Theme';

@Component
export struct CollapsibleHeader {
  @Prop title: string = '';
  @Prop subtitle: string = '';
  @Prop expanded: boolean = false;
  onToggle: () => void = () => {};

  build() {
    Row() {
      Column({ space: 3 }) {
        Text(this.title)
          .fontSize(16)
          .fontWeight(FontWeight.Bold)
          .fontColor(AppColors.INK)
        Text(this.subtitle)
          .fontSize(12)
          .fontColor(AppColors.MUTED)
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)

      Text(this.expanded ? '收起 －' : '展开 ＋')
        .fontSize(12)
        .fontWeight(FontWeight.Medium)
        .fontColor(AppColors.GREEN)
        .backgroundColor(AppColors.MINT_SOFT)
        .borderRadius(12)
        .padding({ left: 10, right: 10, top: 6, bottom: 6 })
    }
    .width('100%')
    .alignItems(VerticalAlign.Center)
    .onClick(() => {
      this.onToggle();
    })
  }
}
