import { BUSINESS } from '@core/common/business';

export type RangePreset = 'today' | 'week' | 'month' | 'lastMonth' | 'custom';

export interface ReportRange {
  readonly from: string;
  readonly to: string;
}

/** El día de hoy en la zona del negocio (`BUSINESS.timeZone`) como `AAAA-MM-DD`, esté donde esté la máquina. */
export const businessToday = (now = new Date(), timeZone: string = BUSINESS.timeZone): string => new Intl.DateTimeFormat('en-CA', { timeZone }).format(now);

/** Los días que la base acepta entre las dos fechas. */
const MAX_DAYS = 366;

/** El periodo con `end` en `value`; si queda al revés o pasa de un año, se mueve el otro extremo. */
export function withDate(range: ReportRange, end: keyof ReportRange, value: string): { readonly range: ReportRange; readonly trimmed: boolean } {
  const moved = { ...range, [end]: value };
  if (moved.from > moved.to) return { range: { from: value, to: value }, trimmed: false };
  const days = (Date.parse(moved.to) - Date.parse(moved.from)) / 86_400_000;
  if (days <= MAX_DAYS) return { range: moved, trimmed: false };
  const shift = (date: string, amount: number) => new Date(Date.parse(date) + amount * 86_400_000).toISOString().slice(0, 10);
  return { range: end === 'from' ? { from: value, to: shift(value, MAX_DAYS) } : { from: shift(value, -MAX_DAYS), to: value }, trimmed: true };
}

/** Las cuentas de días se hacen en UTC, donde ningún día dura distinto. */
const iso = (year: number, month: number, day: number): string => new Date(Date.UTC(year, month, day)).toISOString().slice(0, 10);

export function presetRange(preset: Exclude<RangePreset, 'custom'>, today: string): ReportRange {
  const [year, month, day] = today.split('-').map(Number);
  if (preset === 'today') return { from: today, to: today };
  if (preset === 'week') return { from: iso(year, month - 1, day - 6), to: today };
  if (preset === 'month') return { from: iso(year, month - 1, 1), to: today };
  return { from: iso(year, month - 2, 1), to: iso(year, month - 1, 0) };
}
