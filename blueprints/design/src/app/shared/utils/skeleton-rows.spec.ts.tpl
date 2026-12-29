import { SKELETON_SHAPE, fillerText, hintsOf, isFiller, pendingFrom } from './skeleton-rows';

const hints: Record<string, number> = { rows: 2, 'rows:0:name': 350, 'rows:0:active': 1, 'rows:1:name': 900, 'rows:1:count': 4 };
const read = (key: string) => hints[key] ?? null;
const sample = { name: 'Nombre Apellido', count: 0, active: false, avatarUrl: null };

describe('filas del marcador de carga', () => {
  it('dibuja las filas que anunció la API, cada texto tan largo como el real', () => {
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

  it('de una forma dibuja una palabra por cada largo, con sus puntos', () => {
    const [row] = pendingFrom((key) => ({ rows: 1, 'rows:0:name': '300 90.200' })[key] ?? null, 'rows', sample, 0);
    expect(row!.name.split(' ')).toHaveLength(2);
    expect(row!.name.split(' ')[1]!.split('.')).toHaveLength(2);
  });

  it('dibuja las filas de ejemplo cuando la API no dijo nada', () => {
    const rows = pendingFrom(() => null, 'rows', sample, 3);
    expect(rows).toHaveLength(3);
    expect(rows[0].name).toBe('Nombre Apellido');
  });

  it('recuerda la forma de lo que cargó la pantalla, sin guardar ningún dato', () => {
    const learned = hintsOf('rows', [{ name: 'Ana', active: true, count: 2, avatarUrl: null }]);
    expect(learned['rows']).toBe(1);
    expect(learned['rows:0:name']).toMatch(SKELETON_SHAPE);
    expect(JSON.stringify(learned)).not.toContain('Ana');
    expect(learned['rows:0:active']).toBe(1);
    expect(learned['rows:0:count']).toBe(2);
    expect(Object.keys(learned)).not.toContain('rows:0:avatarUrl');
    const [row] = pendingFrom((key) => learned[key] ?? null, 'rows', sample, 5);
    expect([isFiller(row!.name), row!.count, row!.active]).toEqual([true, 2, true]);
  });
});
