import { contrastRatio, enabledColors, mixColors, sanitizePalette } from '@core/theme/theme-palette';
import {
  followSystemMode,
  resolveStoreColor,
  resolveStoreMode,
  sanitizeSectionColors,
  sanitizeStoreTheme,
  sectionVariables,
  storeVariables,
  switchModeInstantly,
  type StoreLook,
  type StorePalette,
} from './store-theme';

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
const palette: StorePalette = {
  primary: enabledColors(BRAND, 'primary'),
  surface: enabledColors(BRAND, 'surface'),
};
const look = (theme: unknown = {}, mode: StoreLook['mode'] = 'light'): StoreLook => ({
  theme: sanitizeStoreTheme(theme),
  mode,
  palette,
  defaultControlAccent: palette.primary[0]?.swatch,
});

describe('el principal de una sección', () => {
  const own = { type: 'catalog', colors: { primary: 'primary:dorado' as const } };

  it('pinta con él sus botones y detalles, y deja las demás secciones como estaban', () => {
    const plain = sectionVariables(look(), { type: 'catalog' }).variables;
    const gold = sectionVariables(look(), own).variables;
    expect(sanitizeSectionColors(own.colors)).toEqual(own.colors);
    expect(gold['--store-primary']).toBe('#d4b072');
    expect(gold['--store-control-border']).toBe('#d4b072');
    expect(gold['--store-chosen-primary']).toBe('#d4b072');
    expect(gold['--store-button-bg']).not.toBe(plain['--store-button-bg']);
    expect(plain['--store-chosen-primary']).toBeUndefined();
    expect(plain['--store-primary']).not.toBe('#d4b072');
  });

  it('se puede suavizar como sus otros colores', () => {
    const soft = sectionVariables(look(), { type: 'catalog', colors: { ...own.colors, intensity: { primary: 50 } } }).variables;
    expect(soft['--store-primary']).not.toBe('#d4b072');
  });

  it('deja en paz las marcas verdes cuando el color elegido no se vería en la página', () => {
    const faint = enabledColors(sanitizePalette({ primary: { custom: [{ key: 'palido', label: 'Pálido', hex: '#fbf9f6' }] } }), 'primary');
    const pale = sectionVariables({ ...look(), palette: { ...palette, primary: faint } }, { type: 'multicolumn', colors: { primary: 'primary:palido' } }).variables;
    expect(pale['--store-control-border']).toBe('#fbf9f6');
    expect(pale['--store-chosen-primary']).toBeUndefined();
  });

  it('gana al principal de la tienda', () => {
    const chosen = look({ light: { primary: 'primary:beige' } });
    expect(sectionVariables(chosen, own).variables['--store-primary']).toBe('#d4b072');
  });
});

describe('el tema de la tienda', () => {
  it('sigue al sistema, con el interruptor para el visitante y los colores de fábrica, hasta que se elige algo', () => {
    expect(sanitizeStoreTheme(undefined)).toEqual({
      defaultMode: 'system',
      visitorSwitch: true,
      light: {},
      dark: {},
    });
    expect(storeVariables(look())).toMatchObject({
      '--store-bg': '#fbfaf8',
      '--store-text': '#1f1d1a',
      '--store-primary': '#1f1d1a',
      '--store-control-accent': '#1f1d1a',
      '--store-on-primary': '#ffffff',
    });
    expect(storeVariables(look({}, 'dark'))).toMatchObject({
      '--store-bg': '#161412',
      '--store-text': '#f5f1ea',
    });
  });

  it('pinta la barra de desplazamiento con el color principal en claro y oscuro, y usa el del texto solo cuando ese color se perdería en el fondo', () => {
    for (const mode of ['light', 'dark'] as const) {
      const values = storeVariables(look({ [mode]: { primary: 'primary:dorado' } }, mode));
      expect(values['--store-scrollbar-thumb']).toBe('#d4b072');
      expect(values['--store-scrollbar-thumb']).toBe(values['--store-control-accent']);
    }
    const ghost = sanitizePalette({ primary: { custom: [{ key: 'fantasma', label: 'Fantasma', hex: '#fbfaf8' }] } });
    const withGhost: StoreLook = { ...look({ light: { primary: 'primary:fantasma' } }), palette: { ...palette, primary: [...palette.primary, ...enabledColors(ghost, 'primary').filter((color) => color.key === 'fantasma')] } };
    const hidden = storeVariables(withGhost);
    expect(hidden['--store-scrollbar-thumb']).toBe(hidden['--store-text']);
    // Uno apenas más oscuro que el fondo tampoco se ve: cae al texto.
    const pale = sanitizePalette({ primary: { custom: [{ key: 'palido', label: 'Pálido', hex: '#eadfc9' }] } });
    const withPale: StoreLook = { ...look({ light: { primary: 'primary:palido' } }), palette: { ...palette, primary: [...palette.primary, ...enabledColors(pale, 'primary').filter((color) => color.key === 'palido')] } };
    const faint = storeVariables(withPale);
    expect(contrastRatio('#eadfc9', faint['--store-bg']!)).toBeLessThan(1.6);
    expect(faint['--store-scrollbar-thumb']).toBe(faint['--store-text']);
  });

  it('conserva solo lo válido de un tema guardado', () => {
    const theme = sanitizeStoreTheme({
      defaultMode: 'sepia',
      visitorSwitch: 'yes',
      light: { background: 'surface:marfil', header: '#fff', footer: 'surface:negro' },
      dark: 3,
    });
    expect(theme).toEqual({
      defaultMode: 'system',
      visitorSwitch: true,
      light: { background: 'surface:marfil' },
      dark: {},
    });
    expect(sanitizeStoreTheme({ defaultMode: 'light' }).defaultMode).toBe('light');
    expect(sanitizeStoreTheme({ defaultMode: 'dark' }).defaultMode).toBe('dark');
    expect(sanitizeStoreTheme({ visitorSwitch: false }).visitorSwitch).toBe(false);
    expect(
      sanitizeSectionColors({
        background: 'surface:beige',
        border: 'surface:negro',
        primary: 'url(x)',
        text: 'primary:dorado',
      }),
    ).toEqual({ background: 'surface:beige', border: 'surface:negro', text: 'primary:dorado' });
    expect(sanitizeSectionColors({})).toBeUndefined();
    expect(sanitizeSectionColors({ background: 'backoffice:surface:slate' })).toEqual({
      background: 'backoffice:surface:slate',
    });
    expect(sanitizeSectionColors({ primary: 'primary:dorado' })).toEqual({ primary: 'primary:dorado' });
  });

  it('mantiene los colores de ecommerce independientes de la paleta del backoffice, también con referencias antiguas', () => {
    const storeRed = sanitizePalette({
      primary: { custom: [{ key: 'rojo-ecom', label: 'Rojo tienda', hex: '#dc2626' }] },
    });
    const look: StoreLook = {
      theme: sanitizeStoreTheme({ light: { primary: 'backoffice:primary:azul-bo' } }),
      mode: 'light',
      palette: {
        primary: enabledColors(storeRed, 'primary'),
        surface: enabledColors(storeRed, 'surface'),
      },
      defaultControlAccent: '#dc2626',
    };
    expect(resolveStoreColor('primary:rojo-ecom', look, 'primary')).toBe('#dc2626');
    expect(resolveStoreColor('backoffice:primary:azul-bo', look, 'primary')).toBeUndefined();
    expect(storeVariables(look)['--store-primary']).toBe('#1f1d1a');
  });

  it('da a cada parte su color, y a una sección el suyo por encima del de su parte', () => {
    const brand = look({
      light: {
        primary: 'primary:dorado',
        background: 'surface:marfil',
        header: 'surface:negro',
        sections: 'surface:beige',
      },
    });
    expect(storeVariables(brand)).toMatchObject({
      '--store-bg': '#faf8f4',
      '--store-primary': '#d4b072',
    });
    expect(sectionVariables(brand, { type: 'header' })).toMatchObject({
      filled: true,
      variables: { '--store-bg': '#141414', '--store-text': '#f5f1ea' },
    });
    expect(sectionVariables(brand, { type: 'text' }).variables['--store-bg']).toBe('#eee0cf');
    const own = sectionVariables(brand, {
      type: 'text',
      colors: { background: 'surface:negro', border: 'surface:beige' },
    });
    expect(own.variables).toMatchObject({
      '--store-bg': '#141414',
      '--store-border': '#eee0cf',
    });
  });

  it('no aplica a un rol de sección un color guardado del grupo equivocado', () => {
    const brand = look({ light: { primary: 'primary:dorado', background: 'surface:marfil' } });
    const own = sectionVariables(brand, {
      type: 'text',
      colors: {
        background: 'primary:dorado',
        text: 'surface:negro',
        border: 'primary:dorado',
      },
    });
    const defaults = sectionVariables(brand, { type: 'text' }).variables;
    expect(own.variables).toMatchObject({
      '--store-bg': '#faf8f4',
      '--store-primary': '#d4b072',
      '--store-text': '#1f1d1a',
    });
    expect(own.variables['--store-border']).toBe(defaults['--store-border']);
  });

  it('mantiene fuera de la sección de Ecommerce una elección guardada de la paleta del Backoffice', () => {
    const brand = look({ light: { primary: 'primary:dorado', background: 'surface:marfil' } });
    const own = sectionVariables(brand, {
      type: 'text',
      colors: { background: 'backoffice:surface:slate' },
    });
    expect(own.variables['--store-bg']).toBe('#faf8f4');
    expect(own.variables['--store-primary']).toBe('#d4b072');
  });

  it('elige un primer plano legible para los distintivos en colores primarios rojo y blanco', () => {
    const colors = sanitizePalette({
      primary: {
        custom: [
          { key: 'rojo', label: 'Rojo', hex: '#dc2626' },
          { key: 'blanco', label: 'Blanco', hex: '#ffffff' },
        ],
      },
    });
    const withColors: StorePalette = {
      primary: enabledColors(colors, 'primary'),
      surface: enabledColors(colors, 'surface'),
    };
    const red: StoreLook = {
      theme: sanitizeStoreTheme({ dark: { primary: 'primary:rojo' } }),
      mode: 'dark',
      palette: withColors,
    };
    const white: StoreLook = {
      theme: sanitizeStoreTheme({ dark: { primary: 'primary:blanco' } }),
      mode: 'dark',
      palette: withColors,
    };
    expect(sectionVariables(red, { type: 'header' }).variables['--store-on-primary']).toBe(
      '#ffffff',
    );
    expect(sectionVariables(white, { type: 'header' }).variables['--store-on-primary']).toBe(
      '#1f1d1a',
    );
    const whiteOnLight: StoreLook = {
      theme: sanitizeStoreTheme({ light: { primary: 'primary:blanco' } }),
      mode: 'light',
      palette: withColors,
      defaultControlAccent: '#ffffff',
    };
    expect(storeVariables(whiteOnLight)['--store-on-primary']).toBe('#1f1d1a');
  });

  it('usa el primario elegido para el foco de los controles y el valor del componente cuando no hay ninguno', () => {
    const unconfigured = storeVariables(look({}, 'dark'));
    expect(unconfigured['--store-control-accent']).toBe('#f5f1ea');
    const brand = look({ dark: { primary: 'primary:dorado' } }, 'dark');
    expect(storeVariables(brand)['--store-control-accent']).toBe('#d4b072');
    expect(
      sectionVariables(brand, { type: 'newsletter' }).variables['--store-control-accent'],
    ).toBe('#d4b072');
  });

  it('usa colores neutros de fábrica en lugar del primer primario ofrecido cuando no hay ninguno elegido', () => {
    expect(storeVariables(look())['--store-primary']).toBe('#1f1d1a');
    expect(storeVariables(look({}, 'dark'))['--store-control-accent']).toBe('#f5f1ea');
    expect(storeVariables(look({}, 'dark'))['--store-control-border']).toBe('#3a352f');
    expect(storeVariables(look())['--store-control-border']).toBe('#e2dcd3');
    expect(
      storeVariables(look({ dark: { primary: 'primary:dorado' } }, 'dark'))[
        '--store-control-border'
      ],
    ).toBe('#d4b072');
    expect(
      storeVariables(look({ light: { primary: 'backoffice:primary:angular' } }))['--store-primary'],
    ).toBe('#1f1d1a');
  });

  it('pinta los textos de una sección con su propio color de texto, suavizando a partir de él los tenues', () => {
    const page = look({ light: { background: 'surface:marfil' } });
    const own = sectionVariables(page, {
      type: 'text',
      colors: { text: 'primary:dorado' },
    }).variables;
    // El dorado no se lee sobre el marfil: se quedan los textos calculados.
    expect(own['--store-text']).toBe(
      sectionVariables(page, { type: 'text' }).variables['--store-text'],
    );
    const dark = sectionVariables(page, {
      type: 'header',
      colors: { background: 'surface:negro', text: 'primary:dorado' },
    }).variables;
    expect(dark['--store-text']).toBe('#d4b072');
    // Un texto elegido se usa solo cuando se lee como texto corriente (4.5:1) sobre su fondo.
    expect(contrastRatio(dark['--store-text'] ?? '', '#141414')).toBeGreaterThanOrEqual(4.5);
    const grey = sectionVariables(page, {
      type: 'text',
      colors: { background: 'surface:negro', text: 'surface:negro' },
    }).variables;
    expect(
      contrastRatio(grey['--store-text'] ?? '', grey['--store-bg'] ?? ''),
    ).toBeGreaterThanOrEqual(4.5);
    expect(contrastRatio(dark['--store-muted'] ?? '', '#141414')).toBeGreaterThanOrEqual(4.5);
  });

  it('toma un tono de texto de una superficie de la aplicación que se lea en cada modo', () => {
    const slate = palette.surface.find((color) => color.key === 'slate');
    expect(resolveStoreColor('surface:slate', look(), 'text')).toBe(slate?.palette['900']);
    expect(resolveStoreColor('surface:slate', look({}, 'dark'), 'text')).toBe(
      slate?.palette['100'],
    );
  });

  it('resuelve el modo del sistema con el del navegador, y se entera cuando cambia', () => {
    expect(resolveStoreMode('system', 'dark')).toBe('dark');
    expect(resolveStoreMode('light', 'dark')).toBe('light');
    let listener: ((event: { matches: boolean }) => void) | undefined;
    const query = {
      matches: true,
      addEventListener: (_: string, given: typeof listener) => (listener = given),
      removeEventListener: () => (listener = undefined),
    };
    const seen: string[] = [];
    const system = followSystemMode({ matchMedia: () => query } as unknown as Window, (mode) =>
      seen.push(mode),
    );
    expect(system.mode).toBe('dark');
    listener?.({ matches: false });
    expect(seen).toEqual(['light']);
    system.stop();
    expect(listener).toBeUndefined();
    expect(followSystemMode(null, () => undefined).mode).toBe('light');
  });

  it('cambia el modo con las transiciones de color a 0 s hasta dos fotogramas después', async () => {
    const root = document.documentElement;
    let during = false;
    // Los frames se avanzan a mano: esperar el requestAnimationFrame real de jsdom caducaba en CI.
    vi.useFakeTimers({ toFake: ['requestAnimationFrame', 'cancelAnimationFrame', 'setTimeout', 'clearTimeout'] });
    try {
      switchModeInstantly(root, () => (during = root.classList.contains('theme-switching')));
      expect(during).toBe(true);
      await vi.advanceTimersByTimeAsync(100);
      expect(root.classList.contains('theme-switching')).toBe(false);
    } finally {
      vi.useRealTimers();
    }
  });

  it('deja sin color sobre la página una sección que no lo tiene', () => {
    const brand = look({ light: { background: 'surface:marfil' } });
    expect(sectionVariables(brand, { type: 'text' })).toMatchObject({
      filled: false,
      variables: { '--store-bg': '#faf8f4' },
    });
  });

  it('toma de una superficie de la aplicación el tono del modo, y un color añadido tal cual en claro y suavizado en oscuro', () => {
    const slate = palette.surface.find((color) => color.key === 'slate');
    expect(resolveStoreColor('surface:slate', look(), 'background')).toBe(slate?.palette['50']);
    expect(resolveStoreColor('surface:slate', look(), 'sections')).toBe(slate?.palette['100']);
    expect(resolveStoreColor('surface:slate', look({}, 'dark'), 'background')).toBe(
      slate?.palette['950'],
    );
    expect(resolveStoreColor('surface:beige', look(), 'background')).toBe('#eee0cf');
    expect(resolveStoreColor('surface:beige', look({}, 'dark'), 'background')).toBe(mixColors('#eee0cf', '#161412', 0.18));
  });

  it('vuelve a fábrica cuando el color ya no está en la paleta', () => {
    expect(storeVariables(look({ light: { background: 'surface:borrado' } }))['--store-bg']).toBe(
      '#fbfaf8',
    );
  });

  it('se lee sobre cualquier color de la paleta, y su botón nunca se pierde en el fondo', () => {
    const everything = [
      ...palette.primary.map((color) => `primary:${color.key}`),
      ...palette.surface.map((color) => `surface:${color.key}`),
    ];
    for (const mode of ['light', 'dark'] as const) {
      for (const ref of everything) {
        const values = storeVariables(look({ [mode]: { background: ref, primary: ref } }, mode));
        const bg = values['--store-bg'] ?? '';
        const best = Math.max(contrastRatio('#1f1d1a', bg), contrastRatio('#f5f1ea', bg));
        for (const name of ['--store-text', '--store-muted', '--store-subtle'])
          expect(
            contrastRatio(values[name] ?? '', bg),
            `${mode} ${ref} ${name}`,
          ).toBeGreaterThanOrEqual(Math.min(4.5, best));
        expect(
          contrastRatio(values['--store-primary'] ?? '', bg),
          `${mode} ${ref}`,
        ).toBeGreaterThan(1.2);
      }
    }
  });
});

describe('los grises de una sección en sus tarjetas', () => {
  it('lee los tenues también sobre la tarjeta, donde están las etiquetas de los campos', () => {
    const everything = [...palette.primary.map((color) => `primary:${color.key}`), ...palette.surface.map((color) => `surface:${color.key}`)];
    for (const mode of ['light', 'dark'] as const) {
      for (const ref of everything) {
        const values = storeVariables(look({ [mode]: { background: ref, primary: ref } }, mode));
        const card = values['--store-card'] ?? '';
        // En algún tono medio ni el texto entero llega: lo tenue no puede leerse peor que él.
        const full = contrastRatio(values['--store-text'] ?? '', card);
        for (const name of ['--store-muted', '--store-subtle'])
          expect(contrastRatio(values[name] ?? '', card), `${mode} ${ref} ${name}`).toBeGreaterThanOrEqual(Math.min(4.5, full));
      }
    }
  });
});

describe('la intensidad de un color en una sección', () => {
  const ink = sanitizePalette({ primary: { custom: [{ key: 'tinta', label: 'Tinta', hex: '#171717' }] } });
  const withInk: StoreLook = { ...look(), palette: { ...palette, primary: [...palette.primary, ...enabledColors(ink, 'primary').filter((color) => color.key === 'tinta')] } };

  it('conserva una intensidad válida solo en un color puesto, y deja el 100 % como el color original', () => {
    expect(
      sanitizeSectionColors({
        background: 'surface:beige',
        primary: 'primary:dorado',
        intensity: { background: 60, primary: 40, text: 50, border: 'x' },
      }),
    ).toEqual({ primary: 'primary:dorado', background: 'surface:beige', intensity: { primary: 40, background: 60 } });
    expect(sanitizeSectionColors({ background: 'surface:beige', intensity: { background: 3 } })?.intensity).toEqual({ background: 10 });
    expect(sanitizeSectionColors({ background: 'surface:beige', intensity: { background: 59.6 } })?.intensity).toEqual({ background: 60 });
    expect(sanitizeSectionColors({ background: 'surface:beige', intensity: { background: 100 } })).toEqual({ background: 'surface:beige' });
    expect(sanitizeSectionColors({ intensity: { background: 50 } })).toBeUndefined();
  });

  it('tiñe los bloques suaves con el color principal elegido, y los deja neutros sin él', () => {
    const gold = storeVariables(look({ light: { primary: 'primary:dorado' } }));
    expect(gold['--store-soft']).toBe(mixColors(gold['--store-control-accent']!, gold['--store-bg']!, 0.14));
    expect(storeVariables(look())['--store-soft']).toBe('#efe9e1');
  });

  it('suaviza el fondo de una sección hacia la página', () => {
    const soft = sectionVariables(look(), { type: 'text', colors: { background: 'surface:negro', intensity: { background: 40 } } });
    expect(soft.variables['--store-bg']).toBe(mixColors('#141414', '#fbfaf8', 0.4));
    expect(soft.filled).toBe(true);
    const original = sectionVariables(look(), { type: 'text', colors: { background: 'surface:negro' } });
    expect(original.variables['--store-bg']).toBe('#141414');
  });

  it('suaviza el borde hacia el fondo de su sección', () => {
    const soft = sectionVariables(look(), { type: 'text', colors: { border: 'surface:negro', intensity: { border: 30 } } });
    expect(soft.variables['--store-border']).toBe(mixColors('#141414', '#fbfaf8', 0.3));
  });

  it('suaviza el texto, pero no por debajo de lo que se puede leer', () => {
    const soft = sectionVariables(withInk, { type: 'text', colors: { text: 'primary:tinta', intensity: { text: 80 } } });
    expect(soft.variables['--store-text']).toBe(mixColors('#171717', '#fbfaf8', 0.8));
    const tooSoft = sectionVariables(withInk, { type: 'text', colors: { text: 'primary:tinta', intensity: { text: 10 } } });
    expect(contrastRatio(tooSoft.variables['--store-text']!, tooSoft.variables['--store-bg']!)).toBeGreaterThanOrEqual(4.5);
  });
});

describe('el texto sobre un botón relleno de la aplicación', () => {
  it('se lee sobre el color que de verdad pinta ese botón, aunque el principal se pierda en la página', () => {
    const ink = sanitizePalette({ primary: { custom: [{ key: 'noche', label: 'Noche', hex: '#14161c' }] } });
    const night: StoreLook = { ...look({ dark: { primary: 'primary:noche' } }, 'dark'), palette: { ...palette, primary: [...palette.primary, ...enabledColors(ink, 'primary').filter((color) => color.key === 'noche')] } };
    const values = storeVariables(night);
    expect(values['--store-control-accent']).toBe('#14161c');
    expect(values['--store-on-accent-text']).toBe('#ffffff');
  });
});

describe('los botones rellenos de la tienda', () => {
  it('oscurecen el principal lo justo para que se lea su texto blanco, y lo dejan cuando ya se lee', () => {
    const gold = storeVariables(look({ light: { primary: 'primary:dorado' } }));
    expect(contrastRatio('#ffffff', gold['--store-button-bg']!)).toBeGreaterThanOrEqual(4.5);
    expect(contrastRatio('#ffffff', gold['--store-button-bg']!)).toBeLessThan(5.2);
    expect([gold['--store-primary'], gold['--store-button-text']]).toEqual(['#d4b072', '#ffffff']);
    expect(gold['--store-photo-button']).toBe(gold['--store-button-bg']);
    // Sin principal elegido el botón ya es oscuro, y en oscuro lleva texto oscuro sobre claro: no se toca.
    expect(storeVariables(look())['--store-button-bg']).toBe('#1f1d1a');
  });
});

describe('el texto blanco de una sección', () => {
  it('se ofrece además de la paleta, y llega a lo que pinta sobre su propio color', () => {
    expect(sanitizeSectionColors({ text: 'fixed:white' })).toEqual({ text: 'fixed:white' });
    const white = sectionVariables(look(), { type: 'announcement', colors: { text: 'fixed:white' } }).variables;
    // Sobre el fondo claro de la página el blanco no se lee: quien pinta sobre su propio color lo toma de aquí.
    expect(white['--store-chosen-text']).toBe('#ffffff');
    expect(white['--store-text']).toBe('#1f1d1a');
    expect(sectionVariables(look(), { type: 'announcement' }).variables['--store-chosen-text']).toBeUndefined();
  });
});

describe('un color de superficie de la persona en cada modo', () => {

  it('se usa tal cual en modo claro', () => {
    expect(resolveStoreColor('surface:beige', look(), 'background')).toBe('#eee0cf');
    expect(resolveStoreColor('surface:marfil', look(), 'sections')).toBe('#faf8f4');
    expect(resolveStoreColor('surface:negro', look(), 'header')).toBe('#141414');
  });

  it('aplica el mismo color suavizado sobre la base oscura en modo oscuro, así Marfil sigue siendo marfil y la tienda sigue oscura', () => {
    const dark = look({}, 'dark');
    expect(resolveStoreColor('surface:marfil', dark, 'background')).toBe(mixColors('#faf8f4', '#161412', 0.18));
    expect(resolveStoreColor('surface:marfil', dark, 'sections')).toBe(mixColors('#faf8f4', '#161412', 0.26));
    expect(resolveStoreColor('surface:beige', dark, 'header')).toBe(mixColors('#eee0cf', '#161412', 0.18));
    const page = storeVariables(look({ dark: { background: 'surface:marfil' } }, 'dark'));
    expect(page['--store-bg']).toBe(mixColors('#faf8f4', '#161412', 0.18));
    // Sigue siendo oscuro (texto claro, bien contrastado) y conserva el tono cálido del marfil.
    expect(contrastRatio(page['--store-text']!, page['--store-bg']!)).toBeGreaterThanOrEqual(7);
    const [red, green, blue] = [1, 3, 5].map((start) => Number.parseInt(page['--store-bg']!.slice(start, start + 2), 16));
    expect(red! >= green! && green! >= blue! && red! > blue!).toBe(true);
  });

  it('mantiene tal cual los colores de borde y de acento en modo oscuro', () => {
    const dark = look({}, 'dark');
    expect(resolveStoreColor('surface:marfil', dark, 'border')).toBe('#faf8f4');
    // Un texto no se mezcla con la base: se leería casi invisible.
    expect(resolveStoreColor('surface:marfil', dark, 'text')).toBe('#faf8f4');
    expect(resolveStoreColor('primary:dorado', dark, 'primary')).toBe('#d4b072');
  });

  it('da a una sección el tono oscuro de su color de fondo en modo oscuro y el color en sí en claro', () => {
    const colors = { background: 'surface:marfil' } as const;
    expect(sectionVariables(look(), { type: 'text', colors }).variables['--store-bg']).toBe('#faf8f4');
    expect(sectionVariables(look({}, 'dark'), { type: 'text', colors }).variables['--store-bg']).toBe(mixColors('#faf8f4', '#161412', 0.26));
    expect(sectionVariables(look({}, 'dark'), { type: 'header', colors }).variables['--store-bg']).toBe(mixColors('#faf8f4', '#161412', 0.18));
  });
});
