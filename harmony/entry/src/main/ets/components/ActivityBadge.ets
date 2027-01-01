import { domainSoftColor } from '../common/Theme';

export function glyphForIcon(icon: string): string {
  switch (icon) {
    case 'traffic_light':
      return '🚦';
    case 'pets':
      return '🐾';
    case 'linear_scale':
      return '📏';
    case 'sports_volleyball':
      return '🏐';
    case 'air':
      return '🎐';
    case 'inbox':
      return '🧺';
    case 'touch_app':
      return '✋';
    case 'graphic_eq':
      return '🥁';
    case 'local_shipping':
      return '🚚';
    case 'pan_tool':
      return '👋';
    case 'sports_basketball':
      return '🏀';
    case 'swap_horiz':
      return '🔁';
    case 'accessibility_new':
      return '🤸';
    case 'park':
      return '🌳';
    case 'sports_tennis':
      return '🎾';
    case 'grid_on':
      return '🔲';
    case 'open_with':
      return '↔️';
    case 'flip':
      return '🪞';
    case 'sync_alt':
      return '🤝';
    case 'queue_music':
      return '🎵';
    case 'alt_route':
      return '〰️';
    case 'sports_gymnastics':
      return '🪢';
    case 'directions_walk':
      return '🚶';
    case 'balance':
      return '🦩';
    case 'swap_calls':
      return '🧣';
    case 'child_care':
      return '🐻';
    case 'record_voice_over':
      return '🗣️';
    case 'sports_soccer':
      return '⚽';
    case 'family_restroom':
      return '👨‍👩‍👧';
    case 'restaurant':
      return '🥄';
    default:
      return '🌟';
  }
}

@Component
export struct ActivityBadge {
  @Prop glyph: string = '🌟';
  @Prop domain: string = '移动';
  @Prop badgeSize: number = 56;

  build() {
    Row() {
      Text(this.glyph)
        .fontSize(this.badgeSize * 0.46)
    }
    .width(this.badgeSize)
    .height(this.badgeSize)
    .justifyContent(FlexAlign.Center)
    .alignItems(VerticalAlign.Center)
    .backgroundColor(domainSoftColor(this.domain))
    .borderRadius(this.badgeSize / 2)
  }
}

