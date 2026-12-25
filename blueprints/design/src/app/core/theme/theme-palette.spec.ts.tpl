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

describe('the palette of the platform', () => {
  it('has every built-in colour on when nothing was saved', () => {
    const palette = sanitizePalette(undefined);
    expect(enabledColors(palette, 'primary')).toEqual(PRIMARY_COLORS);
    expect(enabledColors(palette, 'surface')).toEqual(SURFACE_COLORS);
  });

  it('turns colours off, built-in or added, without losing them', () => {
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

  it('always leaves one colour to choose', () => {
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

  it('keeps only what is valid of a saved palette', () => {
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

  it('reads a colour with or without #, short or long', () => {
    expect(['#D4B072', 'd4b072', ' #fa0 ', '#12345', 'gold', 7].map(normalizeHex)).toEqual([
      '#d4b072',
      '#d4b072',
      '#ffaa00',
      undefined,
      undefined,
      undefined,
    ]);
  });

  it('works out the shades of an added colour, from light to dark', () => {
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

  it('changes a colour only as much as it takes to be seen on a background', () => {
    expect(visibleOn('#d4b072', '#171717', 3)).toBe('#d4b072');
    expect(contrastRatio(visibleOn('#141414', '#171717', 3), '#171717')).toBeGreaterThanOrEqual(3);
    expect(contrastRatio(visibleOn('#faf8f4', '#ffffff', 1.8), '#ffffff')).toBeGreaterThanOrEqual(
      1.8,
    );
  });

  it('puts the text that is read best on a colour', () => {
    expect(readableOn('#d4b072')).toBe('#171717');
    expect(readableOn('#141414')).toBe('#ffffff');
  });
});
