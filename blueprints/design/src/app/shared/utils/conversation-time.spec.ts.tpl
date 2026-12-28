import { dayLabel, elapsedLabel, slugOf, timeAgo } from './conversation-time';

describe('tiempo de conversación', () => {
  const now = new Date(2026, 11, 24, 12, 0, 0);
  const back = (ms: number) => new Date(now.getTime() - ms).toISOString();

  it('nombra los días, las antigüedades y la espera', () => {
    expect(dayLabel(back(0), now)).toBe('Hoy');
    expect(dayLabel(back(86_400_000), now)).toBe('Ayer');
    expect(dayLabel(back(2 * 86_400_000), now)).toBe('22 de diciembre');
    expect(dayLabel(new Date(2025, 0, 3).toISOString(), now)).toBe('3 de enero de 2025');
    expect(timeAgo(back(20_000), now.getTime())).toBe('Ahora');
    expect(timeAgo(back(5 * 60_000), now.getTime())).toBe('Hace 5 min');
    expect(timeAgo(back(3 * 3_600_000), now.getTime())).toBe('Hace 3 h');
    expect(timeAgo(back(86_400_000), now.getTime())).toBe('Hace 1 día');
    expect(elapsedLabel(back(16_000), now.getTime())).toBe('16 s');
    expect(elapsedLabel(back((86_400 + 3600 + 60 + 1) * 1000), now.getTime())).toBe('1 d 1 h 1 min 1 s');
    expect(slugOf('Gonzalo Luis Castro Fuentes')).toBe('gonzalo-luis-castro-fuentes');
    expect(slugOf('  Ána  Ñ. ')).toBe('ana-n');
  });
});
