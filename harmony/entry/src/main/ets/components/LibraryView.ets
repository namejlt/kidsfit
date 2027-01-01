import { AppColors } from '../common/Theme';
import {
  ActivityCategoryIds,
  activityCategoryLabel,
  Activity,
  ageBandLabel,
  AgeBandIds,
  AppSnapshot,
  createEmptySnapshot,
  DomainIds,
  equipmentText,
  primaryDomainOf
} from '../model/Models';
import { ActivityBadge, glyphForIcon } from './ActivityBadge';

@Component
export struct LibraryView {
  @Prop snapshot: AppSnapshot = createEmptySnapshot();
  onOpenDetail: (activityId: string) => void = () => {};
  @State ageFilter: string = 'mine';
  @State domainFilter: string = 'all';
  @State categoryFilter: string = 'all';
  @State query: string = '';
  private ageFilters: string[] = [
    'mine',
    'all',
    AgeBandIds.BAND_3_5,
    AgeBandIds.BAND_6_8,
    AgeBandIds.BAND_9_12
  ];
  private domainFilters: string[] = [
    'all',
    DomainIds.MOVE,
    DomainIds.STABLE,
    DomainIds.CONTROL
  ];
  private categoryFilters: string[] = [
    'all',
    ActivityCategoryIds.BALANCE,
    ActivityCategoryIds.LOCOMOTION,
    ActivityCategoryIds.MANIPULATION,
    ActivityCategoryIds.RHYTHM,
    ActivityCategoryIds.REACTION,
    ActivityCategoryIds.STRENGTH,
    ActivityCategoryIds.MOBILITY,
    ActivityCategoryIds.TOGETHER
  ];

  private effectiveAge(): string {
    if (this.ageFilter === 'mine') {
      return this.snapshot.settings.ageBand;
    }
    if (this.ageFilter === 'all') {
      return 'all';
    }
    return this.ageFilter;
  }

  private ageFilterLabel(filter: string): string {
    if (filter === 'mine') {
      return '我的年龄';
    }
    if (filter === 'all') {
      return '全部';
    }
    return ageBandLabel(filter);
  }

  private domainFilterLabel(filter: string): string {
    if (filter === 'all') {
      return '全部';
    }
    return filter;
  }

  private filteredActivities(): Activity[] {
    const effectiveBand: string = this.effectiveAge();
    const keyword: string = this.query.trim().toLowerCase();
    return this.snapshot.activities.filter((activity: Activity) => {
      if (effectiveBand !== 'all' && activity.ageBand !== effectiveBand) {
        return false;
      }
      if (this.domainFilter !== 'all' && primaryDomainOf(activity) !== this.domainFilter) {
        return false;
      }
      if (this.categoryFilter !== 'all' && activity.categoryId !== this.categoryFilter) {
        return false;
      }
      if (keyword.length > 0) {
        const haystack: string = (activity.title + ' ' + activity.howToPlay + ' ' +
          activity.fmsTags.join(' ') + ' ' + activity.equipment.join(' ') + ' ' +
          activity.categoryId + ' ' + activity.categoryLabel).toLowerCase();
        if (haystack.indexOf(keyword) < 0) {
          return false;
        }
      }
      return true;
    });
  }

  private resetFilters(): void {
    this.ageFilter = 'mine';
    this.domainFilter = 'all';
    this.categoryFilter = 'all';
    this.query = '';
  }

  @Builder
  ageChip(filter: string) {
    Text(this.ageFilterLabel(filter))
      .fontSize(13)
      .fontWeight(this.ageFilter === filter ? FontWeight.Bold : FontWeight.Medium)
      .fontColor(this.ageFilter === filter ? AppColors.WHITE : AppColors.INK)
      .backgroundColor(this.ageFilter === filter ? AppColors.GREEN : AppColors.WHITE)
      .border({ width: 1, color: this.ageFilter === filter ? AppColors.GREEN : AppColors.BORDER })
      .borderRadius(16)
      .padding({ left: 13, right: 13, top: 8, bottom: 8 })
      .margin({ right: 8, bottom: 8 })
      .onClick(() => {
        this.ageFilter = filter;
      })
  }

  @Builder
  domainChip(filter: string) {
    Text(this.domainFilterLabel(filter))
      .fontSize(13)
      .fontWeight(this.domainFilter === filter ? FontWeight.Bold : FontWeight.Medium)
      .fontColor(this.domainFilter === filter ? AppColors.WHITE : AppColors.INK)
      .backgroundColor(this.domainFilter === filter ? AppColors.GREEN : AppColors.WHITE)
      .border({ width: 1, color: this.domainFilter === filter ? AppColors.GREEN : AppColors.BORDER })
      .borderRadius(16)
      .padding({ left: 15, right: 15, top: 8, bottom: 8 })
      .margin({ right: 8, bottom: 8 })
      .onClick(() => {
        this.domainFilter = filter;
      })
  }

  @Builder
  categoryChip(filter: string) {
    Text(this.categoryFilter === 'all' ? '全部' : activityCategoryLabel(filter))
      .fontSize(13)
      .fontWeight(this.categoryFilter === filter ? FontWeight.Bold : FontWeight.Medium)
      .fontColor(this.categoryFilter === filter ? AppColors.ORANGE_DARK : AppColors.INK)
      .backgroundColor(this.categoryFilter === filter ? AppColors.PEACH : AppColors.WHITE)
      .border({
        width: 1,
        color: this.categoryFilter === filter ? AppColors.ORANGE : AppColors.BORDER
      })
      .borderRadius(16)
      .padding({ left: 14, right: 14, top: 8, bottom: 8 })
      .onClick(() => {
        this.categoryFilter = filter;
      })
  }

  @Builder
  activityCard(activity: Activity) {
    Row({ space: 12 }) {
      ActivityBadge({
        glyph: glyphForIcon(activity.icon),
        domain: primaryDomainOf(activity),
        badgeSize: 54
      })
      Column({ space: 5 }) {
        Row({ space: 6 }) {
          Text(activity.title)
            .fontSize(16)
            .fontWeight(FontWeight.Bold)
            .fontColor(AppColors.INK)
            .maxLines(2)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
            .layoutWeight(1)
          if (!activity.canSolo) {
            Text('需家长')
              .fontSize(10)
              .fontWeight(FontWeight.Medium)
              .fontColor(AppColors.ORANGE_DARK)
              .backgroundColor(AppColors.PEACH)
              .borderRadius(8)
              .padding({ left: 6, right: 6, top: 3, bottom: 3 })
          }
        }
        .width('100%')
        .alignItems(VerticalAlign.Top)

        Text(activity.categoryLabel + ' · ' + ageBandLabel(activity.ageBand))
          .fontSize(12)
          .fontColor(AppColors.MUTED)
          .width('100%')
        Text(primaryDomainOf(activity) + ' · 约 ' + activity.estimatedMinutes.toString() +
          ' 分钟 · 器材：' + equipmentText(activity))
          .fontSize(12)
          .fontColor(AppColors.MUTED)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .width('100%')
      }
      .layoutWeight(1)
      .alignItems(HorizontalAlign.Start)

      Text('›')
        .fontSize(25)
        .fontColor(AppColors.MUTED)
    }
    .width('100%')
    .padding(15)
    .backgroundColor(AppColors.WHITE)
    .borderRadius(22)
    .border({ width: 1, color: AppColors.BORDER })
    .alignItems(VerticalAlign.Center)
    .onClick(() => {
      this.onOpenDetail(activity.id);
    })
  }

  build() {
    List({ space: 10 }) {
      ListItem() {
        Column({ space: 12 }) {
          Row() {
            Text('玩法百宝箱')
              .fontSize(24)
              .fontWeight(FontWeight.Bold)
              .fontColor(AppColors.INK)
              .layoutWeight(1)
            Text(this.filteredActivities().length.toString() + ' 个玩法')
              .fontSize(12)
              .fontWeight(FontWeight.Medium)
              .fontColor(AppColors.GREEN)
              .backgroundColor(AppColors.MINT)
              .borderRadius(10)
              .padding({ left: 9, right: 9, top: 5, bottom: 5 })
          }
          .width('100%')
          .alignItems(VerticalAlign.Center)

          Text('按年龄、内容分类和运动类别挑一挑。每个玩法都能先看安全须知、步骤和证据边界。')
            .fontSize(13)
            .fontColor(AppColors.MUTED)
            .lineHeight(20)
            .width('100%')

          TextInput({ placeholder: '搜一搜玩法、器材', text: this.query })
            .height(46)
            .fontSize(14)
            .fontColor(AppColors.INK)
            .placeholderColor(AppColors.MUTED)
            .backgroundColor(AppColors.WHITE)
            .borderRadius(16)
            .border({ width: 1, color: AppColors.BORDER })
            .padding({ left: 14, right: 14 })
            .width('100%')
            .onChange((value: string) => {
              this.query = value;
            })

          Column({ space: 2 }) {
            Text('年龄段')
              .fontSize(12)
              .fontWeight(FontWeight.Medium)
              .fontColor(AppColors.MUTED)
            Flex({ direction: FlexDirection.Row, wrap: FlexWrap.Wrap }) {
              ForEach(this.ageFilters, (filter: string) => {
                this.ageChip(filter)
              }, (filter: string) => filter)
            }
            .width('100%')
          }
          .width('100%')
          .alignItems(HorizontalAlign.Start)

          Column({ space: 4 }) {
            Row({ space: 6 }) {
              Text('内容分类')
                .fontSize(12)
                .fontWeight(FontWeight.Medium)
                .fontColor(AppColors.MUTED)
              Text('左右滑动，一次只挑一个分类')
                .fontSize(11)
                .fontColor(AppColors.MUTED)
            }
            .width('100%')
            .alignItems(VerticalAlign.Center)

            Scroll() {
              Row({ space: 8 }) {
                ForEach(this.categoryFilters, (filter: string) => {
                  this.categoryChip(filter)
                }, (filter: string) => 'category-' + filter)
              }
              .padding({ right: 4 })
            }
            .scrollable(ScrollDirection.Horizontal)
            .scrollBar(BarState.Off)
            .edgeEffect(EdgeEffect.Spring)
            .width('100%')
          }
          .width('100%')
          .alignItems(HorizontalAlign.Start)

          Column({ space: 2 }) {
            Text('运动类别')
              .fontSize(12)
              .fontWeight(FontWeight.Medium)
              .fontColor(AppColors.MUTED)
            Flex({ direction: FlexDirection.Row, wrap: FlexWrap.Wrap }) {
              ForEach(this.domainFilters, (filter: string) => {
                this.domainChip(filter)
              }, (filter: string) => filter)
            }
            .width('100%')
          }
          .width('100%')
          .alignItems(HorizontalAlign.Start)
        }
        .width('100%')
        .padding({ top: 12, bottom: 4 })
        .alignItems(HorizontalAlign.Start)
      }

      if (this.filteredActivities().length === 0) {
        ListItem() {
          Column({ space: 10 }) {
            Text('🔎')
              .fontSize(34)
            Text('暂时没有找到合适的玩法')
              .fontSize(17)
              .fontWeight(FontWeight.Bold)
              .fontColor(AppColors.INK)
            Text('换个年龄、内容分类或运动类别试试，也可以清空搜索词。')
              .fontSize(13)
              .fontColor(AppColors.MUTED)
              .textAlign(TextAlign.Center)
            Button('清除筛选')
              .type(ButtonType.Normal)
              .stateEffect(true)
              .fontSize(14)
              .fontWeight(FontWeight.Bold)
              .fontColor(AppColors.WHITE)
              .backgroundColor(AppColors.GREEN)
              .borderRadius(16)
              .height(44)
              .width('100%')
              .onClick(() => {
                this.resetFilters();
              })
          }
          .width('100%')
          .padding(22)
          .backgroundColor(AppColors.WHITE)
          .borderRadius(22)
          .border({ width: 1, color: AppColors.BORDER })
        }
      } else {
        ForEach(this.filteredActivities(), (activity: Activity) => {
          ListItem() {
            this.activityCard(activity)
          }
        }, (activity: Activity) => activity.id)
      }
    }
    .width('100%')
    .height('100%')
    .padding({ left: 20, right: 20, bottom: 22 })
    .scrollBar(BarState.Off)
    .edgeEffect(EdgeEffect.Spring)
    .backgroundColor(AppColors.CREAM)
  }
}
