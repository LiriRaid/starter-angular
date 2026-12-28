import { fillerText, hintsOf, isFiller, pendingFrom } from './skeleton-rows';

const hints: Record<string, number> = { rows: 2, 'rows:0:name': 350, 'rows:0:active': 1, 'rows:1:name': 900, 'rows:1:count': 4 };
const read = (key: string) => hints[key] ?? null;
const sample = { name: 'Nombre Apellido', count: 0, active: false, avatarUrl: null };

describe('skeleton rows', () => {
  it('draws the rows the API announced, each text as long as the real one', () => {
    const rows = pendingFrom(read, 'rows', sample, 5);
    expect(rows).toHaveLength(2);
    expect(rows[0].name).toBe(fillerText(350));
    expect(isFiller(rows[0].name)).toBe(true);
    expect(rows[0].active).toBe(true);
    expect(rows[1].count).toBe(4);
    expect(rows[1].active).toBe(false);
    expect(rows[0].avatarUrl).toBeNull();
    expect(new Set(rows.map((row) => row.id)).size).toBe(2);
  });

  it('draws the sample rows when the API said nothing', () => {
    const rows = pendingFrom(() => null, 'rows', sample, 3);
    expect(rows).toHaveLength(3);
    expect(rows[0].name).toBe('Nombre Apellido');
  });

  it('learns from what the screen loaded the same numbers the API sends', () => {
    const learned = hintsOf('rows', [{ name: 'Ana', active: true, count: 2, avatarUrl: null }]);
    expect(learned['rows']).toBe(1);
    expect(learned['rows:0:name']).toBeGreaterThan(0);
    expect(learned['rows:0:active']).toBe(1);
    expect(learned['rows:0:count']).toBe(2);
    expect(Object.keys(learned)).not.toContain('rows:0:avatarUrl');
  });
});
