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
export type StoreColorRef = `${PaletteGroup}:${string}` | `backoffice:${PaletteGroup}:${string}`;
export type StoreColors = Readonly<Partial<Record<StorePart, StoreColorRef>>>;
export type SectionColors = Readonly<Partial<Record<'background' | 'primary' | 'text' | 'border', StoreColorRef>>>;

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
  /** Snapshot de la paleta BO publicada, solo para referencias elegidas explícitamente. */
  readonly backofficePalette?: StorePalette;
  /** Primer principal activo de la tienda, separado del tema de la aplicación. */
  readonly defaultControlAccent?: string;
}

export const DEFAULT_STORE_THEME: StoreTheme = { defaultMode: 'system', visitorSwitch: true, light: {}, dark: {} };

/** Los colores de fábrica en claro, sin paleta: con ellos se pinta una sección que no recibió otros. */
export const FACTORY_STORE_LOOK: StoreLook = { theme: DEFAULT_STORE_THEME, mode: 'light', palette: { primary: [], surface: [] } };

const STORE_PARTS: readonly StorePart[] = ['primary', 'background', 'header', 'sections'];
const COLOR_REF = /^(?:(?:primary|surface):[a-z0-9][a-z0-9-]{0,39}|backoffice:(?:primary|surface):[a-z0-9][a-z0-9-]{0,39})$/;

const record = (value: unknown): Record<string, unknown> => (typeof value === 'object' && value !== null ? (value as Record<string, unknown>) : {});

function refs<Key extends string>(stored: unknown, keys: readonly Key[]): Partial<Record<Key, StoreColorRef>> {
  const given = record(stored);
  return Object.fromEntries(keys.filter((key) => typeof given[key] === 'string' && COLOR_REF.test(given[key])).map((key) => [key, given[key]])) as Partial<Record<Key, StoreColorRef>>;
}

export function sanitizeStoreTheme(stored: unknown): StoreTheme {
  const { defaultMode, visitorSwitch, light, dark } = record(stored);
  return { defaultMode: defaultMode === 'dark' || defaultMode === 'light' ? defaultMode : 'system', visitorSwitch: visitorSwitch !== false, light: refs(light, STORE_PARTS), dark: refs(dark, STORE_PARTS) };
}

/** Los colores propios de una sección, o ninguno. */
export function sanitizeSectionColors(stored: unknown): SectionColors | undefined {
  const colors = refs(stored, ['background', 'primary', 'text', 'border']);
  return Object.keys(colors).length > 0 ? colors : undefined;
}

/** El tono de una superficie de la aplicación según dónde va: es una escala, no un color. Uno agregado se usa tal cual. */
const SURFACE_SHADES: Readonly<Record<StoreMode, Readonly<Record<'page' | 'section' | 'text', string>>>> = {
  light: { page: '50', section: '100', text: '900' },
  dark: { page: '950', section: '900', text: '100' },
};

/** El color que pinta una referencia, o `undefined` si la paleta ya no lo tiene. */
export function resolveStoreColor(ref: StoreColorRef | undefined, { mode, palette, backofficePalette }: Pick<StoreLook, 'mode' | 'palette' | 'backofficePalette'>, place: StorePlace): string | undefined {
  if (!ref) return undefined;
  const parts = ref.split(':');
  const isBackoffice = parts[0] === 'backoffice';
  const group = (isBackoffice ? parts[1] : parts[0]) as PaletteGroup;
  const key = parts[isBackoffice ? 2 : 1];
  const colors = isBackoffice ? backofficePalette : palette;
  const color = colors?.[group]?.find((candidate) => candidate.key === key);
  if (!color || group === 'primary' || color.custom || place === 'primary' || place === 'border') return color?.swatch;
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
  light: { bg: '#fbfaf8', text: '#1f1d1a', muted: '#57514a', subtle: '#8a8174', border: '#e2dcd3', card: '#ffffff', soft: '#efe9e1' },
  dark: { bg: '#161412', text: '#f5f1ea', muted: '#c9c2b6', subtle: '#9a9184', border: '#3a352f', card: '#211e1b', soft: '#2a2622' },
};

const READABLE = 4.5;
/** Debajo de esto un botón no se distingue del fondo. */
const VISIBLE = 1.25;

/** El texto rebajado hacia el fondo, sin bajar de lo que se lee. */
function softened(text: string, bg: string, weight: number): string {
  for (let share = weight; share < 1; share += 0.05) {
    const color = mixColors(text, bg, share);
    if (contrastRatio(color, bg) >= READABLE) return color;
  }
  return text;
}

function tonesOn(bg: string): Tones {
  const text = readableOn(bg, FACTORY.light.text, FACTORY.dark.text);
  const light = text === FACTORY.light.text;
  return {
    bg,
    text,
    muted: softened(text, bg, 0.78),
    subtle: softened(text, bg, 0.6),
    border: mixColors(text, bg, 0.18),
    card: light ? mixColors('#ffffff', bg, 0.65) : mixColors(text, bg, 0.07),
    soft: mixColors(text, bg, 0.08),
  };
}

/** Los textos con el color elegido: lo tenue se rebaja desde él. Uno que no llega a `READABLE` sobre el fondo deja los calculados. */
function withText(tones: Tones, text: string | undefined): Tones {
  if (!text || contrastRatio(text, tones.bg) < READABLE) return tones;
  return { ...tones, text, muted: softened(text, tones.bg, 0.78), subtle: softened(text, tones.bg, 0.6) };
}

function variables(tones: Tones, chosen: string | undefined, defaultControlAccent?: string, border?: string): Record<string, string> {
  const primary = chosen && contrastRatio(chosen, tones.bg) >= VISIBLE ? chosen : tones.text;
  return {
    '--store-bg': tones.bg,
    '--store-text': tones.text,
    '--store-muted': tones.muted,
    '--store-subtle': tones.subtle,
    '--store-border': border ?? tones.border,
    '--store-card': tones.card,
    '--store-soft': tones.soft,
    '--store-primary': primary,
    '--store-control-accent': chosen ?? defaultControlAccent ?? primary,
    '--store-on-primary': readableOn(primary, FACTORY.light.text, '#ffffff'),
    // Sobre una foto el botón es blanco, salvo que se haya elegido un principal.
    '--store-photo-button': chosen ?? '#ffffff',
    '--store-on-photo-button': readableOn(chosen ?? '#ffffff', FACTORY.light.text, '#ffffff'),
  };
}

const pageTones = (look: StoreLook): Tones => {
  const background = resolveStoreColor(look.theme[look.mode].background, look, 'background');
  return background ? tonesOn(background) : FACTORY[look.mode];
};

/** Las variables CSS de la página. */
export function storeVariables(look: StoreLook): Record<string, string> {
  return variables(pageTones(look), resolveStoreColor(look.theme[look.mode].primary, look, 'primary'), look.defaultControlAccent);
}

/** Las de una sección: su color, el de su parte o, sin ninguno, el de la página. `filled` dice si tiene fondo propio. */
export function sectionVariables(look: StoreLook, section: { readonly type: string; readonly colors?: SectionColors }): { readonly filled: boolean; readonly variables: Record<string, string> } {
  const colors = look.theme[look.mode];
  const part = section.type === 'header' ? 'header' : 'sections';
  const background = sectionRoleColor(section.colors?.background, 'surface', look, part) ?? sectionRoleColor(colors[part], 'surface', look, part);
  const primary = sectionRoleColor(section.colors?.primary, 'primary', look, 'primary') ?? sectionRoleColor(colors.primary, 'primary', look, 'primary');
  const tones = withText(background ? tonesOn(background) : pageTones(look), sectionRoleColor(section.colors?.text, 'primary', look, 'text'));
  const border = sectionRoleColor(section.colors?.border, 'surface', look, 'border');
  return { filled: background !== undefined, variables: variables(tones, primary, look.defaultControlAccent, border) };
}

/** Un valor guardado con el grupo antiguo no se elimina, pero no se aplica al rol equivocado. */
function sectionRoleColor(ref: StoreColorRef | undefined, expected: PaletteGroup, look: StoreLook, place: StorePlace): string | undefined {
  if (!ref) return undefined;
  const parts = ref.split(':');
  if (parts[0] === 'backoffice') return undefined;
  const group = parts[0];
  return group === expected ? resolveStoreColor(ref, look, place) : undefined;
}

/** El modo que se ve con lo que eligió la tienda: el fijo o, con `system`, el del navegador. */
export const resolveStoreMode = (choice: StoreModeChoice, systemMode: StoreMode): StoreMode => (choice === 'system' ? systemMode : choice);

/**
 * El modo del sistema del visitante ahora y, mientras la página siga abierta, `onChange` con cada cambio suyo. Devuelve
 * también cómo dejar de escucharlo. Sin ventana (en el servidor), claro.
 */
export function followSystemMode(view: Window | null | undefined, onChange: (mode: StoreMode) => void): { readonly mode: StoreMode; readonly stop: () => void } {
  const query = view?.matchMedia?.('(prefers-color-scheme: dark)');
  if (!query) return { mode: 'light', stop: () => undefined };
  const listener = (event: MediaQueryListEvent): void => onChange(event.matches ? 'dark' : 'light');
  query.addEventListener('change', listener);
  return { mode: query.matches ? 'dark' : 'light', stop: () => query.removeEventListener('change', listener) };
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
  if (view) view.requestAnimationFrame(() => view.requestAnimationFrame(() => root.classList.remove('theme-switching')));
  else root.classList.remove('theme-switching');
}
