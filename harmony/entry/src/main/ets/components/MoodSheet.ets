import { AppColors } from '../common/Theme';
import { MoodIds } from '../model/Models';

@Component
export struct MoodSheet {
  onPick: (mood: string) => void = () => {};
  onCancel: () => void = () => {};

  @Builder
  moodOption(emoji: string, label: string, mood: string) {
    Column({ space: 6 }) {
      Text(emoji)
        .fontSize(32)
      Text(label)
        .fontSize(14)
        .fontWeight(FontWeight.Medium)
        .fontColor(AppColors.INK)
        .textAlign(TextAlign.Center)
        .maxLines(2)
    }
    .layoutWeight(1)
    .padding({ left: 8, right: 8, top: 14, bottom: 14 })
    .backgroundColor(AppColors.CREAM)
    .borderRadius(18)
    .onClick(() => {
      this.onPick(mood);
    })
  }

  build() {
    Column({ space: 14 }) {
      Text('今天玩得怎么样？')
        .fontSize(21)
        .fontWeight(FontWeight.Bold)
        .fontColor(AppColors.INK)
      Text('选一个现在的心情。开心或还不错，会记作完成；其他也照样收下，不扣分。')
        .fontSize(13)
        .fontColor(AppColors.MUTED)
        .lineHeight(20)

      Row({ space: 10 }) {
        this.moodOption('😄', '开心', MoodIds.HAPPY)
        this.moodOption('🙂', '还不错', MoodIds.NEUTRAL)
      }
      .width('100%')
      .alignItems(VerticalAlign.Top)

      Row({ space: 10 }) {
        this.moodOption('🤗', '今天先不想', MoodIds.NOT_TODAY)
        this.moodOption('🌙', '先到这里', MoodIds.SKIPPED)
      }
      .width('100%')
      .alignItems(VerticalAlign.Top)

      Button('还没结束，回去继续')
        .type(ButtonType.Normal)
        .stateEffect(true)
        .fontSize(14)
        .fontWeight(FontWeight.Medium)
        .fontColor(AppColors.GREEN)
        .backgroundColor(AppColors.MINT_SOFT)
        .borderRadius(16)
        .height(44)
        .width('100%')
        .onClick(() => {
          this.onCancel();
        })
    }
    .width('100%')
    .padding({ left: 20, right: 20, top: 22, bottom: 28 })
    .backgroundColor(AppColors.WHITE)
    .borderRadius({ topLeft: 28, topRight: 28, bottomLeft: 0, bottomRight: 0 })
  }
}
