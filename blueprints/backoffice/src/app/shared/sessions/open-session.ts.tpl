export type { OpenSession } from '@core/session/session.source';

/** Desde cuándo está abierta: «hace un momento», «hace 2 horas», «ayer». */
export function openedAgo(openedAt: string, now = Date.now()): string {
  const minutes = Math.floor((now - Date.parse(openedAt)) / 60_000);
  if (!(minutes >= 1)) return 'hace un momento';
  const relative = new Intl.RelativeTimeFormat('es', { numeric: 'auto' });
  if (minutes < 60) return relative.format(-minutes, 'minute');
  if (minutes < 1440) return relative.format(-Math.floor(minutes / 60), 'hour');
  return relative.format(-Math.floor(minutes / 1440), 'day');
}
