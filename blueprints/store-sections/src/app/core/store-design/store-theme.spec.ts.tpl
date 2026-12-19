import { contrastRatio, enabledColors, sanitizePalette } from '@core/theme/theme-palette';
import { followSystemMode, resolveStoreColor, resolveStoreMode, sanitizeSectionColors, sanitizeStoreTheme, sectionVariables, storeVariables, switchModeInstantly, type StoreLook, type StorePalette } from './store-theme';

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
const look = (theme: unknown = {}, mode: StoreLook['mode'] = 'light'): StoreLook => ({ theme: sanitizeStoreTheme(theme), mode, palette, defaultControlAccent: palette.primary[0]?.swatch });

describe('the theme of the store', () => {
  it('follows the system, with the switch for the visitor and with the factory colours, until something is chosen', () => {
    expect(sanitizeStoreTheme(undefined)).toEqual({ defaultMode: 'system', visitorSwitch: true, light: {}, dark: {} });
    expect(storeVariables(look())).toMatchObject({ '--store-bg': '#fbfaf8', '--store-text': '#1f1d1a', '--store-primary': '#1f1d1a', '--store-control-accent': '#1f1d1a', '--store-on-primary': '#ffffff' });
    expect(storeVariables(look({}, 'dark'))).toMatchObject({ '--store-bg': '#161412', '--store-text': '#f5f1ea' });
  });

  it('keeps only what is valid of a saved theme', () => {
    const theme = sanitizeStoreTheme({ defaultMode: 'sepia', visitorSwitch: 'yes', light: { background: 'surface:marfil', header: '#fff', footer: 'surface:negro' }, dark: 3 });
    expect(theme).toEqual({ defaultMode: 'system', visitorSwitch: true, light: { background: 'surface:marfil' }, dark: {} });
    expect(sanitizeStoreTheme({ defaultMode: 'light' }).defaultMode).toBe('light');
    expect(sanitizeStoreTheme({ defaultMode: 'dark' }).defaultMode).toBe('dark');
    expect(sanitizeStoreTheme({ visitorSwitch: false }).visitorSwitch).toBe(false);
    expect(sanitizeSectionColors({ background: 'surface:beige', border: 'surface:negro', primary: 'url(x)', text: 'primary:dorado' })).toEqual({ background: 'surface:beige', border: 'surface:negro', text: 'primary:dorado' });
    expect(sanitizeSectionColors({})).toBeUndefined();
    expect(sanitizeSectionColors({ primary: 'backoffice:primary:angular' })).toEqual({ primary: 'backoffice:primary:angular' });
  });

  it('keeps ecommerce colours independent from the backoffice palette, including legacy references', () => {
    const storeRed = sanitizePalette({ primary: { custom: [{ key: 'rojo-ecom', label: 'Rojo tienda', hex: '#dc2626' }] } });
    const look: StoreLook = {
      theme: sanitizeStoreTheme({ light: { primary: 'backoffice:primary:azul-bo' } }),
      mode: 'light',
      palette: { primary: enabledColors(storeRed, 'primary'), surface: enabledColors(storeRed, 'surface') },
      defaultControlAccent: '#dc2626',
    };
    expect(resolveStoreColor('primary:rojo-ecom', look, 'primary')).toBe('#dc2626');
    expect(resolveStoreColor('backoffice:primary:azul-bo', look, 'primary')).toBeUndefined();
    expect(storeVariables(look)['--store-primary']).toBe('#1f1d1a');
  });

  it('gives each part its colour, and a section its own over the one of its part', () => {
    const brand = look({ light: { primary: 'primary:dorado', background: 'surface:marfil', header: 'surface:negro', sections: 'surface:beige' } });
    expect(storeVariables(brand)).toMatchObject({ '--store-bg': '#faf8f4', '--store-primary': '#d4b072' });
    expect(sectionVariables(brand, { type: 'header' })).toMatchObject({ filled: true, variables: { '--store-bg': '#141414', '--store-text': '#f5f1ea' } });
    expect(sectionVariables(brand, { type: 'text' }).variables['--store-bg']).toBe('#eee0cf');
    const own = sectionVariables(brand, { type: 'text', colors: { background: 'surface:negro', primary: 'primary:dorado', border: 'surface:beige' } });
    expect(own.variables).toMatchObject({ '--store-bg': '#141414', '--store-primary': '#d4b072', '--store-border': '#eee0cf' });
  });

  it('does not apply a saved colour from the wrong group to a section role', () => {
    const brand = look({ light: { primary: 'primary:dorado', background: 'surface:marfil' } });
    const own = sectionVariables(brand, { type: 'text', colors: { background: 'primary:dorado', primary: 'surface:beige', text: 'surface:negro', border: 'primary:dorado' } });
    const defaults = sectionVariables(brand, { type: 'text' }).variables;
    expect(own.variables).toMatchObject({ '--store-bg': '#faf8f4', '--store-primary': '#d4b072', '--store-text': '#1f1d1a' });
    expect(own.variables['--store-border']).toBe(defaults['--store-border']);
  });

  it('keeps a saved Backoffice palette choice out of the Ecommerce section', () => {
    const brand = look({ light: { primary: 'primary:dorado', background: 'surface:marfil' } });
    const own = sectionVariables(brand, { type: 'text', colors: { primary: 'backoffice:primary:angular', background: 'backoffice:surface:slate' } });
    expect(own.variables['--store-bg']).toBe('#faf8f4');
    expect(own.variables['--store-primary']).toBe('#d4b072');
  });

  it('chooses a readable badge foreground for both red and white primary colours', () => {
    const colors = sanitizePalette({ primary: { custom: [{ key: 'rojo', label: 'Rojo', hex: '#dc2626' }, { key: 'blanco', label: 'Blanco', hex: '#ffffff' }] } });
    const withColors: StorePalette = { primary: enabledColors(colors, 'primary'), surface: enabledColors(colors, 'surface') };
    const red: StoreLook = { theme: sanitizeStoreTheme({ dark: { primary: 'primary:rojo' } }), mode: 'dark', palette: withColors };
    const white: StoreLook = { theme: sanitizeStoreTheme({ dark: { primary: 'primary:blanco' } }), mode: 'dark', palette: withColors };
    expect(sectionVariables(red, { type: 'header' }).variables['--store-on-primary']).toBe('#ffffff');
    expect(sectionVariables(white, { type: 'header' }).variables['--store-on-primary']).toBe('#1f1d1a');
    const whiteOnLight: StoreLook = { theme: sanitizeStoreTheme({ light: { primary: 'primary:blanco' } }), mode: 'light', palette: withColors, defaultControlAccent: '#ffffff' };
    expect(storeVariables(whiteOnLight)['--store-on-primary']).toBe('#1f1d1a');
  });

  it('uses the selected primary for control focus and the component default when none is selected', () => {
    const unconfigured = storeVariables(look({}, 'dark'));
    expect(unconfigured['--store-control-accent']).toBe('#f5f1ea');
    const brand = look({ dark: { primary: 'primary:dorado' } }, 'dark');
    expect(storeVariables(brand)['--store-control-accent']).toBe('#d4b072');
    expect(sectionVariables(brand, { type: 'newsletter', colors: { primary: 'surface:beige' } }).variables['--store-control-accent']).toBe('#d4b072');
  });

  it('uses neutral factory colours instead of the first offered primary when none is selected', () => {
    expect(storeVariables(look())['--store-primary']).toBe('#1f1d1a');
    expect(storeVariables(look({}, 'dark'))['--store-control-accent']).toBe('#f5f1ea');
    expect(storeVariables(look({}, 'dark'))['--store-control-border']).toBe('#3a352f');
    expect(storeVariables(look())['--store-control-border']).toBe('#e2dcd3');
    expect(storeVariables(look({ dark: { primary: 'primary:dorado' } }, 'dark'))['--store-control-border']).toBe('#d4b072');
    expect(storeVariables(look({ light: { primary: 'backoffice:primary:angular' } }))['--store-primary']).toBe('#1f1d1a');
  });

  it('paints the texts of a section with its own text colour, softening the muted ones from it', () => {
    const page = look({ light: { background: 'surface:marfil' } });
    const own = sectionVariables(page, { type: 'text', colors: { text: 'primary:dorado' } }).variables;
    // The gold is not read on ivory: the computed texts stay.
    expect(own['--store-text']).toBe(sectionVariables(page, { type: 'text' }).variables['--store-text']);
    const dark = sectionVariables(page, { type: 'header', colors: { background: 'surface:negro', text: 'primary:dorado' } }).variables;
    expect(dark['--store-text']).toBe('#d4b072');
    // A chosen text is used only when it reads as body text (4.5:1) on its background.
    expect(contrastRatio(dark['--store-text'] ?? '', '#141414')).toBeGreaterThanOrEqual(4.5);
    const grey = sectionVariables(page, { type: 'text', colors: { background: 'surface:negro', text: 'surface:negro' } }).variables;
    expect(contrastRatio(grey['--store-text'] ?? '', grey['--store-bg'] ?? '')).toBeGreaterThanOrEqual(4.5);
    expect(contrastRatio(dark['--store-muted'] ?? '', '#141414')).toBeGreaterThanOrEqual(4.5);
  });

  it('takes a text shade of a surface of the application that is read in each mode', () => {
    const slate = palette.surface.find((color) => color.key === 'slate');
    expect(resolveStoreColor('surface:slate', look(), 'text')).toBe(slate?.palette['900']);
    expect(resolveStoreColor('surface:slate', look({}, 'dark'), 'text')).toBe(slate?.palette['100']);
  });

  it('resolves the system mode with the one of the browser, and hears when it changes', () => {
    expect(resolveStoreMode('system', 'dark')).toBe('dark');
    expect(resolveStoreMode('light', 'dark')).toBe('light');
    let listener: ((event: { matches: boolean }) => void) | undefined;
    const query = { matches: true, addEventListener: (_: string, given: typeof listener) => (listener = given), removeEventListener: () => (listener = undefined) };
    const seen: string[] = [];
    const system = followSystemMode({ matchMedia: () => query } as unknown as Window, (mode) => seen.push(mode));
    expect(system.mode).toBe('dark');
    listener?.({ matches: false });
    expect(seen).toEqual(['light']);
    system.stop();
    expect(listener).toBeUndefined();
    expect(followSystemMode(null, () => undefined).mode).toBe('light');
  });

  it('switches the mode with the colour transitions at 0 s until two frames later', async () => {
    const root = document.documentElement;
    let during = false;
    switchModeInstantly(root, () => (during = root.classList.contains('theme-switching')));
    expect(during).toBe(true);
    await new Promise((resolve) => requestAnimationFrame(() => requestAnimationFrame(() => setTimeout(resolve))));
    expect(root.classList.contains('theme-switching')).toBe(false);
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
