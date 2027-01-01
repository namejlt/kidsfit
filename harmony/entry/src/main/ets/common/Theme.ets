export class AppColors {
  static readonly INK: string = '#24352F';
  static readonly GREEN: string = '#147C67';
  static readonly GREEN_DARK: string = '#0E6151';
  static readonly MINT: string = '#DFF5EA';
  static readonly MINT_SOFT: string = '#F0FAF5';
  static readonly ORANGE: string = '#FF8A45';
  static readonly ORANGE_DARK: string = '#C75A1E';
  static readonly PEACH: string = '#FFEADB';
  static readonly PEACH_SOFT: string = '#FFF4EC';
  static readonly SKY: string = '#3C83C6';
  static readonly BLUE_SOFT: string = '#E8F2FF';
  static readonly YELLOW: string = '#FFD166';
  static readonly YELLOW_SOFT: string = '#FFF4DC';
  static readonly CREAM: string = '#FFF9EF';
  static readonly SURFACE: string = '#FFFDF8';
  static readonly WHITE: string = '#FFFFFF';
  static readonly MUTED: string = '#65756E';
  static readonly BORDER: string = '#F0E8D9';
  static readonly SHADOW: string = '#120E2E24';
  static readonly OVERLAY: string = '#7314201B';
  static readonly DANGER: string = '#B34B32';
}

export class AppMetrics {
  static readonly PAGE_PADDING: number = 20;
  static readonly CARD_RADIUS: number = 24;
  static readonly CARD_PADDING: number = 18;
  static readonly CARD_GAP: number = 12;
  static readonly BUTTON_RADIUS: number = 18;
  static readonly BUTTON_HEIGHT: number = 52;
  static readonly CONTENT_MAX_WIDTH: number = 720;
}

export function domainColor(domain: string): string {
  if (domain === '移动') {
    return AppColors.ORANGE_DARK;
  }
  if (domain === '稳定') {
    return AppColors.GREEN;
  }
  if (domain === '操控') {
    return AppColors.SKY;
  }
  return AppColors.MUTED;
}

export function domainSoftColor(domain: string): string {
  if (domain === '移动') {
    return AppColors.PEACH;
  }
  if (domain === '稳定') {
    return AppColors.MINT;
  }
  if (domain === '操控') {
    return AppColors.BLUE_SOFT;
  }
  return AppColors.YELLOW_SOFT;
}

