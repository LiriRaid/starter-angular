import { businessToday, presetRange } from './report-range';

describe('rangos del reporte', () => {
  it('toma el día de hoy del reloj del negocio, no del equipo', () => {
    expect(businessToday(new Date('2026-03-02T05:00:00Z'), 'America/Costa_Rica')).toBe('2026-03-01');
    expect(businessToday(new Date('2026-03-02T06:00:00Z'), 'America/Costa_Rica')).toBe('2026-03-02');
  });

  it('construye cada atajo a partir de ese día', () => {
    expect(presetRange('today', '2026-03-05')).toEqual({ from: '2026-03-05', to: '2026-03-05' });
    expect(presetRange('week', '2026-03-05')).toEqual({ from: '2026-02-27', to: '2026-03-05' });
    expect(presetRange('month', '2026-03-05')).toEqual({ from: '2026-03-01', to: '2026-03-05' });
    expect(presetRange('lastMonth', '2026-03-05')).toEqual({ from: '2026-02-01', to: '2026-02-28' });
    expect(presetRange('lastMonth', '2026-01-10')).toEqual({ from: '2025-12-01', to: '2025-12-31' });
  });
});
