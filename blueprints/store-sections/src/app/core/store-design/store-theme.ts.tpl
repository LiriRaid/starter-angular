import { contrastRatio, mixColors, readableOn, type PaletteGroup } from '@core/theme/theme-palette';
import type { ThemeColor } from '@core/theme/theme-palettes';

/**
 * Los colores de la tienda: cada parte elige uno de la paleta de la plataforma, para claro y para oscuro, y una sección
 * puede llevar los suyos. Los textos, los bordes y las tarjetas se calculan a partir del fondo, así siempre se leen. Una
 * parte sin color, o con uno que se borró de la paleta, queda como de fábrica.
 */
export type StoreMode = 'light' | 'dark';
export type StorePart = 'primary' | 'background' | 'header' | 'sections';
/** Un color de la paleta: su grupo y su clave, `surface:marfil`. */
export type StoreColorRef = `${PaletteGroup}:${string}`;
export type StoreColors = Readonly<Partial<Record<StorePart, StoreColorRef>>>;
export type SectionColors = Readonly<Partial<Record<'background' | 'primary', StoreColorRef>>>;

export interface StoreTheme {
  /** El modo con el que abre la tienda. */
  readonly defaultMode: StoreMode;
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
}

export const DEFAULT_STORE_THEME: StoreTheme = { defaultMode: 'light', visitorSwitch: true, light: {}, dark: {} };

/** Los colores de fábrica en claro, sin paleta: con ellos se pinta una sección que no recibió otros. */
export const FACTORY_STORE_LOOK: StoreLook = { theme: DEFAULT_STORE_THEME, mode: 'light', palette: { primary: [], surface: [] } };

const STORE_PARTS: readonly StorePart[] = ['primary', 'background', 'header', 'sections'];
const COLOR_REF = /^(?:primary|surface):[a-z0-9][a-z0-9-]{0,39}$/;

const record = (value: unknown): Record<string, unknown> => (typeof value === 'object' && value !== null ? (value as Record<string, unknown>) : {});

function refs<Key extends string>(stored: unknown, keys: readonly Key[]): Partial<Record<Key, StoreColorRef>> {
  const given = record(stored);
  return Object.fromEntries(keys.filter((key) => typeof given[key] === 'string' && COLOR_REF.test(given[key])).map((key) => [key, given[key]])) as Partial<Record<Key, StoreColorRef>>;
}

export function sanitizeStoreTheme(stored: unknown): StoreTheme {
  const { defaultMode, visitorSwitch, light, dark } = record(stored);
  return { defaultMode: defaultMode === 'dark' ? 'dark' : 'light', visitorSwitch: visitorSwitch !== false, light: refs(light, STORE_PARTS), dark: refs(dark, STORE_PARTS) };
}

/** Los colores propios de una sección, o ninguno. */
export function sanitizeSectionColors(stored: unknown): SectionColors | undefined {
  const colors = refs(stored, ['background', 'primary']);
  return Object.keys(colors).length > 0 ? colors : undefined;
}

/** El tono de una superficie de la aplicación según dónde va: es una escala, no un color. Uno agregado se usa tal cual. */
const SURFACE_SHADES: Readonly<Record<StoreMode, Readonly<Record<'page' | 'section', string>>>> = { light: { page: '50', section: '100' }, dark: { page: '950', section: '900' } };

/** El color que pinta una referencia, o `undefined` si la paleta ya no lo tiene. */
export function resolveStoreColor(ref: StoreColorRef | undefined, { mode, palette }: Pick<StoreLook, 'mode' | 'palette'>, place: StorePart): string | undefined {
  if (!ref) return undefined;
  const separator = ref.indexOf(':');
  const group = ref.slice(0, separator) as PaletteGroup;
  const color = palette[group].find((candidate) => candidate.key === ref.slice(separator + 1));
  if (!color || group === 'primary' || color.custom || place === 'primary') return color?.swatch;
  return color.palette[SURFACE_SHADES[mode][place === 'sections' ? 'section' : 'page']] ?? color.swatch;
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

function variables(tones: Tones, chosen: string | undefined): Record<string, string> {
  const primary = chosen && contrastRatio(chosen, tones.bg) >= VISIBLE ? chosen : tones.text;
  return {
    '--store-bg': tones.bg,
    '--store-text': tones.text,
    '--store-muted': tones.muted,
    '--store-subtle': tones.subtle,
    '--store-border': tones.border,
    '--store-card': tones.card,
    '--store-soft': tones.soft,
    '--store-primary': primary,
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
  return variables(pageTones(look), resolveStoreColor(look.theme[look.mode].primary, look, 'primary'));
}

/** Las de una sección: su color, el de su parte o, sin ninguno, el de la página. `filled` dice si tiene fondo propio. */
export function sectionVariables(look: StoreLook, section: { readonly type: string; readonly colors?: SectionColors }): { readonly filled: boolean; readonly variables: Record<string, string> } {
  const colors = look.theme[look.mode];
  const part = section.type === 'header' ? 'header' : 'sections';
  const background = resolveStoreColor(section.colors?.background, look, part) ?? resolveStoreColor(colors[part], look, part);
  const primary = resolveStoreColor(section.colors?.primary, look, 'primary') ?? resolveStoreColor(colors.primary, look, 'primary');
  return { filled: background !== undefined, variables: variables(background ? tonesOn(background) : pageTones(look), primary) };
}
