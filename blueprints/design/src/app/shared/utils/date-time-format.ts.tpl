type DateInput = Date | string | number | null | undefined;

function toDate(value: DateInput): Date | null {
  if (value === null || value === undefined || value === '') return null;
  const date = new Date(value);
  return Number.isNaN(date.getTime()) ? null : date;
}

function formatWith(value: DateInput, options: Intl.DateTimeFormatOptions, locale?: string): string {
  const date = toDate(value);
  return date ? new Intl.DateTimeFormat(locale, options).format(date) : '';
}

/** Una fecha y hora en el idioma del usuario ("15 ene 2026, 12:30 p. m."). */
export const formatDateTime = (value: DateInput, locale?: string): string =>
  formatWith(value, { dateStyle: 'medium', timeStyle: 'short' }, locale);

/** Una fecha sin la hora ("15 ene 2026"). */
export const formatDate = (value: DateInput, locale?: string): string =>
  formatWith(value, { dateStyle: 'medium' }, locale);

/** Una hora del día sin la fecha ("12:30 p. m."). */
export const formatTime = (value: DateInput, locale?: string): string =>
  formatWith(value, { timeStyle: 'short' }, locale);
