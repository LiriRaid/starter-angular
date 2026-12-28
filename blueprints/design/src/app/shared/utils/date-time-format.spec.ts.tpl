import { formatDate, formatDateTime, formatTime } from './date-time-format';

describe('formato de fecha y hora', () => {
  // Una fecha local, para que el resultado no dependa de la zona horaria del equipo.
  const moment = new Date(2026, 0, 15, 14, 30);

  it('da formato a una fecha con su hora', () => {
    const text = formatDateTime(moment, 'en');
    expect(text).toContain('Jan 15, 2026');
    expect(text).toMatch(/2:30\s?PM/);
  });

  it('da formato a una fecha sola y a una hora sola', () => {
    expect(formatDate(moment, 'en')).toBe('Jan 15, 2026');
    expect(formatTime(moment, 'en')).toMatch(/^2:30\s?PM$/);
  });

  it('acepta una cadena ISO y milisegundos', () => {
    expect(formatDate(moment.toISOString(), 'en')).toContain('2026');
    expect(formatDate(moment.getTime(), 'en')).toContain('2026');
  });

  it('sigue el idioma pedido', () => {
    expect(formatDate(moment, 'es')).toContain('ene');
  });

  it('devuelve una cadena vacía cuando no hay una fecha válida', () => {
    expect(formatDateTime(null)).toBe('');
    expect(formatDate(undefined)).toBe('');
    expect(formatTime('not a date')).toBe('');
    expect(formatTime('')).toBe('');
  });
});
