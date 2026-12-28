import { describe, expect, it } from 'vitest';
import {
  MAX_CUSTOM_COLORS,
  allColors,
  colorRamp,
  contrastRatio,
  enabledColors,
  normalizeHex,
  readableOn,
  sanitizePalette,
  visibleOn,
} from './theme-palette';
import { PRIMARY_COLORS, SURFACE_COLORS } from './theme-palettes';

const gold = { key: 'dorado', label: 'Dorado', hex: '#d4b072' };

describe('la paleta de la plataforma', () => {
  it('tiene todos los colores incluidos activos cuando no se ha guardado nada', () => {
    const palette = sanitizePalette(undefined);
    expect(enabledColors(palette, 'primary')).toEqual(PRIMARY_COLORS);
    expect(enabledColors(palette, 'surface')).toEqual(SURFACE_COLORS);
  });

  it('apaga colores, incluidos o añadidos, sin perderlos', () => {
    const palette = sanitizePalette({
      primary: { disabled: ['angular', 'dorado'], custom: [gold] },
    });
    const keys = enabledColors(palette, 'primary').map((color) => color.key);
    expect(keys).not.toContain('angular');
    expect(keys).not.toContain('dorado');
    expect(allColors(palette, 'primary').map((color) => color.key)).toEqual([
      ...PRIMARY_COLORS.map((color) => color.key),
      'dorado',
    ]);
  });

  it('siempre deja un color para elegir', () => {
    const everything = SURFACE_COLORS.map((color) => color.key);
    expect(
      enabledColors(sanitizePalette({ surface: { disabled: everything } }), 'surface'),
    ).toHaveLength(1);
    expect(
      enabledColors(
        sanitizePalette({ surface: { disabled: everything, custom: [gold] } }),
        'surface',
      ).map((color) => color.key),
    ).toEqual(['dorado']);
  });

  it('conserva solo lo válido de una paleta guardada', () => {
    const { primary } = sanitizePalette({
      primary: {
        disabled: ['nobody', 3, 'blue', 'blue'],
        custom: [
          gold,
          gold,
          { ...gold, key: 'blue' },
          { ...gold, key: 'Bad Key' },
          { ...gold, key: 'sin-color', hex: 'red' },
          { key: 'sin-nombre', label: '  ', hex: 'ABC' },
          null,
        ],
      },
    });
    expect(primary.disabled).toEqual(['blue']);
    expect(primary.custom).toEqual([gold, { key: 'sin-nombre', label: '#aabbcc', hex: '#aabbcc' }]);
    const many = Array.from({ length: 40 }, (_, index) => ({ ...gold, key: `c${index}` }));
    expect(sanitizePalette({ primary: { custom: many } }).primary.custom).toHaveLength(
      MAX_CUSTOM_COLORS,
    );
  });

  it('lee un color con o sin #, corto o largo', () => {
    expect(['#D4B072', 'd4b072', ' #fa0 ', '#12345', 'gold', 7].map(normalizeHex)).toEqual([
      '#d4b072',
      '#d4b072',
      '#ffaa00',
      undefined,
      undefined,
      undefined,
    ]);
  });

  it('calcula los tonos de un color añadido, de claro a oscuro', () => {
    const primary = colorRamp('#d4b072', 'primary');
    expect(Object.keys(primary)).toEqual(Object.keys(PRIMARY_COLORS[0]?.palette ?? {}));
    expect(primary['500']).toBe('#d4b072');
    for (const group of ['primary', 'surface'] as const) {
      const contrast = Object.values(colorRamp('#d4b072', group)).map((shade) =>
        contrastRatio(shade, '#000000'),
      );
      expect(contrast).toEqual([...contrast].sort((a, b) => b - a));
    }
    expect(Object.keys(colorRamp('#faf8f4', 'surface'))).toEqual(
      Object.keys(SURFACE_COLORS[0]?.palette ?? {}),
    );
    expect(colorRamp('#141414', 'surface')['500']).toBe('#737373');
  });

  it('cambia un color solo lo necesario para que se vea sobre un fondo', () => {
    expect(visibleOn('#d4b072', '#171717', 3)).toBe('#d4b072');
    expect(contrastRatio(visibleOn('#141414', '#171717', 3), '#171717')).toBeGreaterThanOrEqual(3);
    expect(contrastRatio(visibleOn('#faf8f4', '#ffffff', 1.8), '#ffffff')).toBeGreaterThanOrEqual(
      1.8,
    );
  });

  it('pone el texto que mejor se lee sobre un color', () => {
    expect(readableOn('#d4b072')).toBe('#171717');
    expect(readableOn('#141414')).toBe('#ffffff');
  });
});
