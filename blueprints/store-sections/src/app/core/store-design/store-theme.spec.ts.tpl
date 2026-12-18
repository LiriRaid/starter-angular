import { contrastRatio, enabledColors, sanitizePalette } from '@core/theme/theme-palette';
import { resolveStoreColor, sanitizeSectionColors, sanitizeStoreTheme, sectionVariables, storeVariables, type StoreLook, type StorePalette } from './store-theme';

const BRAND = sanitizePalette({
  primary: { custom: [{ key: 'dorado', label: 'Dorado', hex: '#d4b072' }] },
  surface: {
    custom: [
      { key: 'negro', label: 'Negro', hex: '#141414' },
      { key: 'beige', label: 'Beige', hex: '#eee0cf' },
      { key: 'marfil', label: 'Marfil', hex: '#faf8f4' },
    ],
  },
});
const palette: StorePalette = { primary: enabledColors(BRAND, 'primary'), surface: enabledColors(BRAND, 'surface') };
const look = (theme: unknown = {}, mode: StoreLook['mode'] = 'light'): StoreLook => ({ theme: sanitizeStoreTheme(theme), mode, palette });

describe('the theme of the store', () => {
  it('opens light, with the switch for the visitor and with the factory colours, until something is chosen', () => {
    expect(sanitizeStoreTheme(undefined)).toEqual({ defaultMode: 'light', visitorSwitch: true, light: {}, dark: {} });
    expect(storeVariables(look())).toMatchObject({ '--store-bg': '#fbfaf8', '--store-text': '#1f1d1a', '--store-primary': '#1f1d1a', '--store-on-primary': '#ffffff' });
    expect(storeVariables(look({}, 'dark'))).toMatchObject({ '--store-bg': '#161412', '--store-text': '#f5f1ea' });
  });

  it('keeps only what is valid of a saved theme', () => {
    const theme = sanitizeStoreTheme({ defaultMode: 'sepia', visitorSwitch: 'yes', light: { background: 'surface:marfil', header: '#fff', footer: 'surface:negro' }, dark: 3 });
    expect(theme).toEqual({ defaultMode: 'light', visitorSwitch: true, light: { background: 'surface:marfil' }, dark: {} });
    expect(sanitizeStoreTheme({ visitorSwitch: false }).visitorSwitch).toBe(false);
    expect(sanitizeSectionColors({ background: 'surface:beige', primary: 'url(x)' })).toEqual({ background: 'surface:beige' });
    expect(sanitizeSectionColors({})).toBeUndefined();
  });

  it('gives each part its colour, and a section its own over the one of its part', () => {
    const brand = look({ light: { primary: 'primary:dorado', background: 'surface:marfil', header: 'surface:negro', sections: 'surface:beige' } });
    expect(storeVariables(brand)).toMatchObject({ '--store-bg': '#faf8f4', '--store-primary': '#d4b072' });
    expect(sectionVariables(brand, { type: 'header' })).toMatchObject({ filled: true, variables: { '--store-bg': '#141414', '--store-text': '#f5f1ea' } });
    expect(sectionVariables(brand, { type: 'text' }).variables['--store-bg']).toBe('#eee0cf');
    const own = sectionVariables(brand, { type: 'text', colors: { background: 'surface:negro', primary: 'surface:beige' } });
    expect(own.variables).toMatchObject({ '--store-bg': '#141414', '--store-primary': '#eee0cf' });
  });

  it('leaves a section without a colour on the page', () => {
    const brand = look({ light: { background: 'surface:marfil' } });
    expect(sectionVariables(brand, { type: 'text' })).toMatchObject({ filled: false, variables: { '--store-bg': '#faf8f4' } });
  });

  it('takes the shade of the mode from a surface of the application, and an added colour as it is', () => {
    const slate = palette.surface.find((color) => color.key === 'slate');
    expect(resolveStoreColor('surface:slate', look(), 'background')).toBe(slate?.palette['50']);
    expect(resolveStoreColor('surface:slate', look(), 'sections')).toBe(slate?.palette['100']);
    expect(resolveStoreColor('surface:slate', look({}, 'dark'), 'background')).toBe(slate?.palette['950']);
    expect(resolveStoreColor('surface:beige', look({}, 'dark'), 'background')).toBe('#eee0cf');
  });

  it('goes back to the factory when the colour is no longer in the palette', () => {
    expect(storeVariables(look({ light: { background: 'surface:borrado' } }))['--store-bg']).toBe('#fbfaf8');
  });

  it('can be read on any colour of the palette, and its button is never lost in the background', () => {
    const everything = [...palette.primary.map((color) => `primary:${color.key}`), ...palette.surface.map((color) => `surface:${color.key}`)];
    for (const mode of ['light', 'dark'] as const) {
      for (const ref of everything) {
        const values = storeVariables(look({ [mode]: { background: ref, primary: ref } }, mode));
        const bg = values['--store-bg'] ?? '';
        const best = Math.max(contrastRatio('#1f1d1a', bg), contrastRatio('#f5f1ea', bg));
        for (const name of ['--store-text', '--store-muted', '--store-subtle']) expect(contrastRatio(values[name] ?? '', bg), `${mode} ${ref} ${name}`).toBeGreaterThanOrEqual(Math.min(4.5, best));
        expect(contrastRatio(values['--store-primary'] ?? '', bg), `${mode} ${ref}`).toBeGreaterThan(1.2);
      }
    }
  });
});
