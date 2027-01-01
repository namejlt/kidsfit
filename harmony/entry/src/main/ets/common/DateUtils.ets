function pad2(value: number): string {
  if (value < 10) {
    return '0' + value.toString();
  }
  return value.toString();
}

export function dayKeyOf(timestamp: number): string {
  const date: Date = new Date(timestamp);
  return date.getFullYear().toString() + '-' + pad2(date.getMonth() + 1) + '-' + pad2(date.getDate());
}

export function todayKey(): string {
  return dayKeyOf(Date.now());
}

export function friendlyDate(timestamp: number): string {
  const date: Date = new Date(timestamp);
  const weekdays: string[] = ['日', '一', '二', '三', '四', '五', '六'];
  return (date.getMonth() + 1).toString() + ' 月 ' + date.getDate().toString() + ' 日 · 星期' +
    weekdays[date.getDay()];
}

export function formatClock(totalSeconds: number): string {
  const safeSeconds: number = Math.max(0, Math.floor(totalSeconds));
  const minutes: number = Math.floor(safeSeconds / 60);
  const seconds: number = safeSeconds % 60;
  return pad2(minutes) + ':' + pad2(seconds);
}

export function durationMinutes(totalSeconds: number): number {
  if (totalSeconds <= 0) {
    return 0;
  }
  return Math.max(1, Math.round(totalSeconds / 60));
}

export function friendlyDuration(totalSeconds: number): string {
  const safeSeconds: number = Math.max(0, Math.floor(totalSeconds));
  if (safeSeconds < 60) {
    return safeSeconds.toString() + ' 秒';
  }
  const minutes: number = Math.floor(safeSeconds / 60);
  const seconds: number = safeSeconds % 60;
  if (seconds === 0) {
    return minutes.toString() + ' 分钟';
  }
  return minutes.toString() + ' 分 ' + seconds.toString() + ' 秒';
}

