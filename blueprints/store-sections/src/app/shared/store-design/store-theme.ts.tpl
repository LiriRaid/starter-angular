import { contrastRatio, mixColors, readableOn, type PaletteGroup } from '@core/theme/theme-palette';
import type { ThemeColor } from '@core/theme/theme-palettes';

/**
 * Los colores de la tienda: cada parte elige uno de la paleta de la plataforma, para claro y para oscuro, y una sección
 * puede llevar los suyos. Los textos, los bordes y las tarjetas se calculan a partir del fondo, así siempre se leen. Una
 * parte sin color, o con uno que se borró de la paleta, queda como de fábrica.
 */
export type StoreMode = 'light' | 'dark';
/** El modo con el que abre la tienda: uno fijo o, con `system`, el claro u oscuro del navegador del visitante. */
export type StoreModeChoice = StoreMode | 'system';
export type StorePart = 'primary' | 'background' | 'header' | 'sections';
/** Dónde va un color: una parte de la tienda o el texto de una sección. */
export type StorePlace = StorePart | 'text' | 'border';
/** Un color de la paleta: su grupo y su clave, `surface:marfil`. */
/** El blanco que el texto de una sección puede llevar aunque la paleta no lo tenga. */
export const WHITE_TEXT = 'fixed:white';
export type StoreColorRef = `${PaletteGroup}:${string}` | `backoffice:${PaletteGroup}:${string}` | typeof WHITE_TEXT;
type StoreColors = Readonly<Partial<Record<StorePart, StoreColorRef>>>;
/** Lo que se puede poner distinto en una sección; sin elegirlo, el de la tienda. */
export type SectionColorRole = 'primary' | 'background' | 'text' | 'border';
const SECTION_COLOR_ROLES: readonly SectionColorRole[] = ['primary', 'background', 'text', 'border'];
/** Lo menos que se deja ver de un color: por debajo ya no se distingue del fondo. */
export const MIN_INTENSITY = 10;
export interface SectionColors extends Readonly<Partial<Record<SectionColorRole, StoreColorRef>>> {
  /** De `MIN_INTENSITY` a 99 (%): cuánto del color se ve, mezclado con lo que tiene debajo. Sin él, el color original (100 %). */
  readonly intensity?: Readonly<Partial<Record<SectionColorRole, number>>>;
}

export interface StoreTheme {
  /** El modo con el que abre la tienda. */
  readonly defaultMode: StoreModeChoice;
  /** El header lleva el botón para cambiar de modo. Lo lleva salvo que se haya guardado `false`. */
  readonly visitorSwitch: boolean;
  readonly light: StoreColors;
  readonly dark: StoreColors;
}

/** Todos los colores de la paleta: uno apagado ya no se ofrece, pero la parte que lo usa lo conserva. */
export type StorePalette = Readonly<Record<PaletteGroup, readonly ThemeColor[]>>;

/** Lo que hace falta para pintar la tienda en un modo. */
export interface StoreLook {
  readonly theme: StoreTheme;
  readonly mode: StoreMode;
  readonly palette: StorePalette;
  /** Primer principal activo de la tienda, separado del tema de la aplicación. */
  readonly defaultControlAccent?: string;
}

export const DEFAULT_STORE_THEME: StoreTheme = {
  defaultMode: 'system',
  visitorSwitch: true,
  light: {},
  dark: {},
};

/** Los colores de fábrica en claro, sin paleta: con ellos se pinta una sección que no recibió otros. */
export const FACTORY_STORE_LOOK: StoreLook = {
  theme: DEFAULT_STORE_THEME,
  mode: 'light',
  palette: { primary: [], surface: [] },
};

const STORE_PARTS: readonly StorePart[] = ['primary', 'background', 'header', 'sections'];
const COLOR_REF =
  /^(?:(?:primary|surface):[a-z0-9][a-z0-9-]{0,39}|backoffice:(?:primary|surface):[a-z0-9][a-z0-9-]{0,39}|fixed:white)$/;

const record = (value: unknown): Record<string, unknown> =>
  typeof value === 'object' && value !== null ? (value as Record<string, unknown>) : {};

function refs<Key extends string>(
  stored: unknown,
  keys: readonly Key[],
): Partial<Record<Key, StoreColorRef>> {
  const given = record(stored);
  return Object.fromEntries(
    keys
      .filter((key) => typeof given[key] === 'string' && COLOR_REF.test(given[key]))
      .map((key) => [key, given[key]]),
  ) as Partial<Record<Key, StoreColorRef>>;
}

export function sanitizeStoreTheme(stored: unknown): StoreTheme {
  const { defaultMode, visitorSwitch, light, dark } = record(stored);
  return {
    defaultMode: defaultMode === 'dark' || defaultMode === 'light' ? defaultMode : 'system',
    visitorSwitch: visitorSwitch !== false,
    light: refs(light, STORE_PARTS),
    dark: refs(dark, STORE_PARTS),
  };
}

/** Los colores propios de una sección, o ninguno. */
export function sanitizeSectionColors(stored: unknown): SectionColors | undefined {
  const colors = refs(stored, SECTION_COLOR_ROLES);
  if (Object.keys(colors).length === 0) return undefined;
  const given = record(record(stored)['intensity']);
  // La intensidad solo cuenta para un color que está puesto; 100 % es el original y no se guarda.
  const intensity = Object.fromEntries(
    SECTION_COLOR_ROLES.flatMap((role) => {
      const value = given[role];
      if (!colors[role] || typeof value !== 'number' || !Number.isFinite(value)) return [];
      const percent = Math.max(MIN_INTENSITY, Math.round(value));
      return percent >= 100 ? [] : [[role, percent]];
    }),
  );
  return Object.keys(intensity).length > 0 ? { ...colors, intensity } : colors;
}

/** El tono de una superficie de la aplicación según dónde va: es una escala, no un color. Uno agregado se usa tal cual. */
const SURFACE_SHADES: Readonly<
  Record<StoreMode, Readonly<Record<'page' | 'section' | 'text', string>>>
> = {
  light: { page: '50', section: '100', text: '900' },
  dark: { page: '950', section: '900', text: '100' },
};

/** Cuánto del color de una superficie agregada se ve en modo oscuro: la página, un poco menos que una sección o el header. */
const SOFT_PAGE = 0.18;
const SOFT_SECTION = 0.26;

/** El color que pinta una referencia, o `undefined` si la paleta ya no lo tiene. */
export function resolveStoreColor(
  ref: StoreColorRef | undefined,
  { mode, palette }: Pick<StoreLook, 'mode' | 'palette'>,
  place: StorePlace,
): string | undefined {
  if (!ref || ref.startsWith('backoffice:')) return undefined;
  if (ref === WHITE_TEXT) return '#ffffff';
  const parts = ref.split(':');
  const group = parts[0] as PaletteGroup;
  const key = parts[1];
  const color = palette[group]?.find((candidate) => candidate.key === key);
  if (!color || group === 'primary' || place === 'primary' || place === 'border') return color?.swatch;
  // Uno agregado se ve tal cual en claro; en oscuro es el mismo color aplicado con suavidad sobre la base oscura (como con opacidad),
  // así Marfil sigue siendo marfil y la tienda sigue siendo oscura.
  // Un texto no se mezcla con la base: se leería casi invisible.
  if (color.custom && (mode === 'light' || place === 'text')) return color.swatch;
  if (color.custom) return mixColors(color.swatch, FACTORY.dark.bg, place === 'sections' ? SOFT_SECTION : SOFT_PAGE);
  const shade = place === 'sections' ? 'section' : place === 'text' ? 'text' : 'page';
  return color.palette[SURFACE_SHADES[mode][shade]] ?? color.swatch;
}

interface Tones {
  readonly bg: string;
  readonly text: string;
  readonly muted: string;
  readonly subtle: string;
  readonly border: string;
  readonly card: string;
  readonly soft: string;
}

const FACTORY: Readonly<Record<StoreMode, Tones>> = {
  light: {
    bg: '#fbfaf8',
    text: '#1f1d1a',
    muted: '#57514a',
    subtle: '#8a8174',
    border: '#e2dcd3',
    card: '#ffffff',
    soft: '#efe9e1',
  },
  dark: {
    bg: '#161412',
    text: '#f5f1ea',
    muted: '#c9c2b6',
    subtle: '#9a9184',
    border: '#3a352f',
    card: '#211e1b',
    soft: '#2a2622',
  },
};

const READABLE = 4.5;
/** Debajo de esto un botón no se distingue del fondo. */
const VISIBLE = 1.25;
/** Debajo de esto la barra de scroll con el principal casi no se ve y se pinta con el texto. */
const SCROLLBAR_VISIBLE = 1.6;

/** Cuánto del principal llevan los bloques suaves (tarjetas, boletín, cabecera de marca): se notan sin competir con el texto. */
const SOFT_TINT = 0.14;

/** El texto rebajado hacia el fondo, sin bajar de lo que se lee ni sobre el fondo ni sobre sus tarjetas. */
function softened(text: string, bg: string, card: string, weight: number): string {
  for (let share = weight; share < 1; share += 0.05) {
    const color = mixColors(text, bg, share);
    if (contrastRatio(color, bg) >= READABLE && contrastRatio(color, card) >= READABLE) return color;
  }
  return text;
}

function tonesOn(bg: string): Tones {
  const text = readableOn(bg, FACTORY.light.text, FACTORY.dark.text);
  const light = text === FACTORY.light.text;
  const card = light ? mixColors('#ffffff', bg, 0.65) : mixColors(text, bg, 0.07);
  return {
    bg,
    text,
    muted: softened(text, bg, card, 0.78),
    subtle: softened(text, bg, card, 0.6),
    border: mixColors(text, bg, 0.18),
    card,
    soft: mixColors(text, bg, 0.08),
  };
}

/** Los textos con el color elegido: lo tenue se rebaja desde él. Uno que no llega a `READABLE` sobre el fondo deja los calculados. */
function withText(tones: Tones, text: string | undefined): Tones {
  if (!text || contrastRatio(text, tones.bg) < READABLE) return tones;
  return {
    ...tones,
    text,
    muted: softened(text, tones.bg, tones.card, 0.78),
    subtle: softened(text, tones.bg, tones.card, 0.6),
  };
}

/** Blanco sobre el color del botón, salvo que ese color sea casi blanco. */
const buttonText = (background: string): string => (contrastRatio(background, '#ffffff') >= 1.5 ? '#ffffff' : FACTORY.light.text);

/** El color de un botón lleno: con texto blanco se oscurece lo justo para leerse (4,5:1); con texto oscuro se deja. */
function filled(background: string): string {
  if (buttonText(background) !== '#ffffff') return background;
  let color = background;
  while (contrastRatio(color, '#ffffff') < READABLE) color = mixColors(color, '#000000', 0.96);
  return color;
}

function variables(
  tones: Tones,
  chosen: string | undefined,
  border?: string,
): Record<string, string> {
  const primary = chosen && contrastRatio(chosen, tones.bg) >= VISIBLE ? chosen : tones.text;
  const controlAccent = chosen ?? primary;
  return {
    '--store-bg': tones.bg,
    '--store-text': tones.text,
    '--store-muted': tones.muted,
    '--store-subtle': tones.subtle,
    '--store-border': border ?? tones.border,
    '--store-card': tones.card,
    // Con un principal elegido, el fondo suave es un tono suyo; sin elegirlo, el neutro.
    '--store-soft': chosen ? mixColors(chosen, tones.bg, SOFT_TINT) : tones.soft,
    '--store-primary': primary,
    // Solo cuando se eligió uno: lo que tiene color propio de fábrica lo cambia por este.
    // Solo si se ve sobre el fondo: un principal casi igual dejaría los iconos invisibles.
    ...(chosen && primary === chosen && { '--store-chosen-primary': chosen }),
    '--store-control-accent': controlAccent,
    // La barra lleva el principal elegido, también en claro (un dorado sobre marfil se ve); solo si ese color se perdería en el fondo, el texto.
    '--store-scrollbar-thumb': contrastRatio(controlAccent, tones.bg) >= SCROLLBAR_VISIBLE ? controlAccent : tones.text,
    '--store-control-border': chosen ?? border ?? tones.border,
    '--store-on-primary': readableOn(controlAccent, FACTORY.light.text, '#ffffff'),
    // Sobre una foto el botón es blanco, salvo que se haya elegido un principal.
    '--store-photo-button': chosen ? filled(chosen) : '#ffffff',
    '--store-on-photo-button': chosen ? buttonText(chosen) : FACTORY.light.text,
    // El texto de los botones llenos es blanco; solo sobre un color casi blanco, donde no se leería, va oscuro.
    '--store-button-text': buttonText(primary),
    // El fondo de los botones llenos: el de los que pintan el principal y el de los de la aplicación (el acento).
    '--store-button-bg': filled(primary),
    '--store-accent-bg': filled(controlAccent),
    // Los botones de la aplicación pintan el acento, que no es el principal cuando este se pierde en el fondo.
    '--store-on-accent-text': buttonText(controlAccent),
  };
}

const pageTones = (look: StoreLook): Tones => {
  const background = resolveStoreColor(look.theme[look.mode].background, look, 'background');
  return background ? tonesOn(background) : FACTORY[look.mode];
};

/** Las variables CSS de la página. */
export function storeVariables(look: StoreLook): Record<string, string> {
  return variables(
    pageTones(look),
    resolveStoreColor(look.theme[look.mode].primary, look, 'primary'),
  );
}

/**
 * Los colores de los dos modos, cada uno con su nombre (`--light-store-*` y `--dark-store-*`): `store-modes.css` elige con
 * `:root.dark`. Es como viaja en el HTML del servidor, que no sabe en qué modo está el navegador de quien entra.
 */
export function bothModeVariables(look: StoreLook, paint: (look: StoreLook) => Record<string, string> = storeVariables): Record<string, string> {
  return Object.fromEntries(
    (['light', 'dark'] as const).flatMap((mode) => Object.entries(paint({ ...look, mode })).map(([name, value]) => [name.replace('--store-', `--${mode}-store-`), value])),
  );
}

/** Las de una sección: su color, el de su parte o, sin ninguno, el de la página. `filled` dice si tiene fondo propio. */
export function sectionVariables(
  look: StoreLook,
  section: { readonly type: string; readonly colors?: SectionColors },
): { readonly filled: boolean; readonly variables: Record<string, string> } {
  const colors = look.theme[look.mode];
  const part = section.type === 'header' ? 'header' : 'sections';
  const own = section.colors;
  const page = pageTones(look);
  // Cada color propio se mezcla con lo que tiene debajo: el fondo con la página; el principal, el texto y el borde, con el fondo de la sección.
  const ownBackground = sectionRoleColor(own?.background, 'surface', look, part);
  const background = ownBackground
    ? fade(ownBackground, page.bg, own?.intensity?.background)
    : sectionRoleColor(colors[part], 'surface', look, part);
  const base = background ? tonesOn(background) : page;
  const ownPrimary = sectionRoleColor(own?.primary, 'primary', look, 'primary');
  const primary = ownPrimary ? fade(ownPrimary, base.bg, own?.intensity?.primary) : sectionRoleColor(colors.primary, 'primary', look, 'primary');
  const paletteText = sectionRoleColor(own?.text, 'primary', look, 'text');
  // El blanco va siempre entero: no lleva intensidad.
  const ownText = own?.text === WHITE_TEXT ? '#ffffff' : paletteText && fade(paletteText, base.bg, own?.intensity?.text);
  const tones = withText(base, ownText);
  const ownBorder = sectionRoleColor(own?.border, 'surface', look, 'border');
  const border = ownBorder && fade(ownBorder, base.bg, own?.intensity?.border);
  // `--store-chosen-text` es el elegido tal cual, para lo que pinta sobre su propio color (la barra de avisos): `--store-text`
  // solo lo toma si se lee sobre el fondo de la sección.
  return { filled: background !== undefined, variables: { ...variables(tones, primary, border), ...(ownText && { '--store-chosen-text': ownText }) } };
}

/** El color con solo `percent` % de fuerza sobre `base`; sin porcentaje, el original. */
function fade(color: string, base: string, percent: number | undefined): string {
  return percent === undefined ? color : mixColors(color, base, percent / 100);
}

/** Un valor guardado con el grupo antiguo no se elimina, pero no se aplica al rol equivocado. */
function sectionRoleColor(
  ref: StoreColorRef | undefined,
  expected: PaletteGroup,
  look: StoreLook,
  place: StorePlace,
): string | undefined {
  if (!ref) return undefined;
  const parts = ref.split(':');
  if (parts[0] === 'backoffice') return undefined;
  const group = parts[0];
  return group === expected ? resolveStoreColor(ref, look, place) : undefined;
}

/** El modo que se ve con lo que eligió la tienda: el fijo o, con `system`, el del navegador. */
export const resolveStoreMode = (choice: StoreModeChoice, systemMode: StoreMode): StoreMode =>
  choice === 'system' ? systemMode : choice;

/**
 * El modo del sistema del visitante ahora y, mientras la página siga abierta, `onChange` con cada cambio suyo. Devuelve
 * también cómo dejar de escucharlo. Sin ventana (en el servidor), claro.
 */
export function followSystemMode(
  view: Window | null | undefined,
  onChange: (mode: StoreMode) => void,
): { readonly mode: StoreMode; readonly stop: () => void } {
  const query = view?.matchMedia?.('(prefers-color-scheme: dark)');
  if (!query) return { mode: 'light', stop: () => undefined };
  const listener = (event: MediaQueryListEvent): void => onChange(event.matches ? 'dark' : 'light');
  query.addEventListener('change', listener);
  return {
    mode: query.matches ? 'dark' : 'light',
    stop: () => query.removeEventListener('change', listener),
  };
}

/**
 * Cambia de modo sin que ningún color se funda: `theme-switching` (`base-elements-styles.css`, la misma clase con que
 * `ThemeService` cambia el tema de la aplicación) deja en 0 s las transiciones de color hasta dos frames después, cuando
 * el navegador ya pintó todo en el modo nuevo.
 */
export function switchModeInstantly(root: HTMLElement, change: () => void): void {
  root.classList.add('theme-switching');
  change();
  const view = root.ownerDocument.defaultView;
  if (view)
    view.requestAnimationFrame(() =>
      view.requestAnimationFrame(() => root.classList.remove('theme-switching')),
    );
  else root.classList.remove('theme-switching');
}
