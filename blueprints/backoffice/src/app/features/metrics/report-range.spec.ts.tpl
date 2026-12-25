import { businessToday, presetRange } from './report-range';

describe('report ranges', () => {
  it('takes today from the clock of the business, not from the machine', () => {
    expect(businessToday(new Date('2026-03-02T05:00:00Z'), 'America/Tegucigalpa')).toBe('2026-03-01');
    expect(businessToday(new Date('2026-03-02T06:00:00Z'), 'America/Tegucigalpa')).toBe('2026-03-02');
  });

  it('builds each shortcut from that day', () => {
    expect(presetRange('today', '2026-03-05')).toEqual({ from: '2026-03-05', to: '2026-03-05' });
    expect(presetRange('week', '2026-03-05')).toEqual({ from: '2026-02-27', to: '2026-03-05' });
    expect(presetRange('month', '2026-03-05')).toEqual({ from: '2026-03-01', to: '2026-03-05' });
    expect(presetRange('lastMonth', '2026-03-05')).toEqual({ from: '2026-02-01', to: '2026-02-28' });
    expect(presetRange('lastMonth', '2026-01-10')).toEqual({ from: '2025-12-01', to: '2025-12-31' });
  });
});
