import { PRIMARY_COLORS, SURFACE_COLORS, type ThemeColor } from './theme-palettes';

/**
 * La paleta de la plataforma: qué colores de los que trae la aplicación están encendidos y cuáles se agregaron. Se guarda
 * en el documento del diseño; con qué colores empieza lo dice `theme-palette.initial.ts`.
 */
export type PaletteGroup = 'primary' | 'surface';

export const PALETTE_GROUPS: readonly PaletteGroup[] = ['primary', 'surface'];

/** Un color agregado: se elige uno y su escala de 11 tonos se calcula. */
export interface CustomColor {
  readonly key: string;
  readonly label: string;
  /** `#rrggbb`, en minúscula. */
  readonly hex: string;
}

export interface PaletteGroupState {
  /** Las claves apagadas, de los colores que trae la aplicación y de los agregados. */
  readonly disabled: readonly string[];
  readonly custom: readonly CustomColor[];
}

export type ThemePalette = Readonly<Record<PaletteGroup, PaletteGroupState>>;

export const MAX_CUSTOM_COLORS = 24;
const MAX_LABEL = 40;
const KEY = /^[a-z0-9][a-z0-9-]{0,39}$/;

const BUILT_IN: Readonly<Record<PaletteGroup, readonly ThemeColor[]>> = {
  primary: PRIMARY_COLORS,
  surface: SURFACE_COLORS,
};

/** `#abc`, `abc` o `#aabbcc` como `#rrggbb` en minúscula, o `undefined` si no es un color. */
export function normalizeHex(value: unknown): string | undefined {
  if (typeof value !== 'string') return undefined;
  const digits = value.trim().replace(/^#/, '').toLowerCase();
  if (/^[0-9a-f]{6}$/.test(digits)) return `#${digits}`;
  return /^[0-9a-f]{3}$/.test(digits)
    ? `#${[...digits].map((digit) => digit + digit).join('')}`
    : undefined;
}

const channels = (hex: string): [number, number, number] =>
  [1, 3, 5].map((start) => Number.parseInt(hex.slice(start, start + 2), 16)) as [
    number,
    number,
    number,
  ];

const toHex = (values: readonly number[]): string =>
  `#${values
    .map((value) =>
      Math.round(Math.min(255, Math.max(0, value)))
        .toString(16)
        .padStart(2, '0'),
    )
    .join('')}`;

/** `weight` de `color` (0 a 1) sobre `base`. */
export function mixColors(color: string, base: string, weight: number): string {
  const under = channels(base);
  return toHex(
    channels(color).map((value, index) => value * weight + (under[index] ?? 0) * (1 - weight)),
  );
}

function luminance(hex: string): number {
  const [red, green, blue] = channels(hex).map((value) => {
    const ratio = value / 255;
    return ratio <= 0.04045 ? ratio / 12.92 : ((ratio + 0.055) / 1.055) ** 2.4;
  }) as [number, number, number];
  return 0.2126 * red + 0.7152 * green + 0.0722 * blue;
}

/** El contraste de WCAG entre dos colores, de 1 a 21. */
export function contrastRatio(a: string, b: string): number {
  const [light, dark] = [luminance(a), luminance(b)].sort((x, y) => y - x) as [number, number];
  return (light + 0.05) / (dark + 0.05);
}

/** De los dos textos, el que mejor se lee sobre un color. */
export function readableOn(background: string, dark = '#171717', light = '#ffffff'): string {
  return contrastRatio(dark, background) >= contrastRatio(light, background) ? dark : light;
}

/** El color, o el tono más cercano a él que se distingue de un fondo: se aclara o se oscurece lo justo. */
export function visibleOn(hex: string, background: string, contrast: number): string {
  const towards = readableOn(background, '#000000');
  for (let weight = 0; weight < 1; weight += 0.05) {
    const color = mixColors(towards, hex, weight);
    if (contrastRatio(color, background) >= contrast) return color;
  }
  return towards;
}

function hueAndSaturation(hex: string): { hue: number; saturation: number } {
  const [red, green, blue] = channels(hex).map((value) => value / 255) as [number, number, number];
  const max = Math.max(red, green, blue);
  const min = Math.min(red, green, blue);
  const delta = max - min;
  if (delta === 0) return { hue: 0, saturation: 0 };
  const sector =
    max === red
      ? ((green - blue) / delta + 6) % 6
      : max === green
        ? (blue - red) / delta + 2
        : (red - green) / delta + 4;
  return { hue: sector * 60, saturation: delta / (1 - Math.abs(max + min - 1)) };
}

function hslToHex(hue: number, saturation: number, lightness: number): string {
  const reach = saturation * Math.min(lightness, 1 - lightness);
  const channel = (offset: number): number => {
    const step = (offset + hue / 30) % 12;
    return 255 * (lightness - reach * Math.max(-1, Math.min(step - 3, 9 - step, 1)));
  };
  return toHex([channel(0), channel(8), channel(4)]);
}

/** Cuánto blanco (positivo) o negro (negativo) lleva cada tono de un color principal; el 500 es el color elegido. */
const PRIMARY_TINTS: Readonly<Record<string, number>> = {
  50: 0.94,
  100: 0.87,
  200: 0.74,
  300: 0.56,
  400: 0.28,
  500: 0,
  600: -0.14,
  700: -0.3,
  800: -0.45,
  900: -0.58,
  950: -0.75,
};

/** La luz de cada tono de una superficie, la misma que la de los neutros que trae la aplicación. */
const SURFACE_LIGHTNESS: Readonly<Record<string, number>> = {
  0: 1,
  50: 0.98,
  100: 0.96,
  200: 0.9,
  300: 0.83,
  400: 0.64,
  500: 0.45,
  600: 0.32,
  700: 0.25,
  800: 0.15,
  900: 0.09,
  950: 0.04,
};
const MAX_SURFACE_SATURATION = 0.18;

/** Los tonos de un color agregado: los de un principal salen de él; los de una superficie son neutros teñidos con él. */
export function colorRamp(hex: string, group: PaletteGroup): Record<string, string> {
  if (group === 'primary') {
    return Object.fromEntries(
      Object.entries(PRIMARY_TINTS).map(([shade, tint]) => [
        shade,
        mixColors(tint < 0 ? '#000000' : '#ffffff', hex, Math.abs(tint)),
      ]),
    );
  }
  const { hue, saturation } = hueAndSaturation(hex);
  return Object.fromEntries(
    Object.entries(SURFACE_LIGHTNESS).map(([shade, lightness]) => [
      shade,
      hslToHex(hue, Math.min(saturation, MAX_SURFACE_SATURATION), lightness),
    ]),
  );
}

/** Todos los colores de un grupo, encendidos o no: los que trae la aplicación y, después, los agregados. */
export function allColors(palette: ThemePalette, group: PaletteGroup): readonly ThemeColor[] {
  return [
    ...BUILT_IN[group],
    ...palette[group].custom.map(({ key, label, hex }) => ({
      key,
      label,
      swatch: hex,
      palette: colorRamp(hex, group),
      custom: true,
    })),
  ];
}

/** Los colores que se pueden elegir. Siempre hay uno por lo menos. */
export function enabledColors(palette: ThemePalette, group: PaletteGroup): readonly ThemeColor[] {
  return allColors(palette, group).filter((color) => !palette[group].disabled.includes(color.key));
}

function sanitizeGroup(stored: unknown, group: PaletteGroup): PaletteGroupState {
  const { disabled, custom } = (
    typeof stored === 'object' && stored !== null ? stored : {}
  ) as Record<string, unknown>;
  const known = new Set(BUILT_IN[group].map((color) => color.key));
  const colors: CustomColor[] = [];
  for (const entry of Array.isArray(custom) ? custom : []) {
    const { key, label, hex } = (
      typeof entry === 'object' && entry !== null ? entry : {}
    ) as Record<string, unknown>;
    const color = normalizeHex(hex);
    if (
      !color ||
      typeof key !== 'string' ||
      !KEY.test(key) ||
      known.has(key) ||
      colors.length >= MAX_CUSTOM_COLORS
    )
      continue;
    known.add(key);
    colors.push({
      key,
      label: (typeof label === 'string' && label.trim().slice(0, MAX_LABEL)) || color,
      hex: color,
    });
  }
  const off = [...new Set(Array.isArray(disabled) ? disabled : [])].filter(
    (key): key is string => typeof key === 'string' && known.has(key),
  );
  return { disabled: off.length < known.size ? off : off.slice(0, -1), custom: colors };
}

/** Deja solo lo válido de una paleta guardada; lo que falta queda como lo trae la aplicación. */
export function sanitizePalette(stored: unknown): ThemePalette {
  const groups = (typeof stored === 'object' && stored !== null ? stored : {}) as Partial<
    Record<PaletteGroup, unknown>
  >;
  return {
    primary: sanitizeGroup(groups.primary, 'primary'),
    surface: sanitizeGroup(groups.surface, 'surface'),
  };
}
