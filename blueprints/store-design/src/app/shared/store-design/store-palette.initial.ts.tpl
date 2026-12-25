import type { CustomColor, ThemePalette } from '@core/theme/theme-palette';
import { PRIMARY_COLORS, SURFACE_COLORS } from '@core/theme/theme-palettes';

/** Los colores de la marca de la tienda: son datos de la paleta guardada, no del código; los de fábrica solo se apagan. */
const BRAND_COLORS: readonly CustomColor[] = [
  { key: 'negro', label: 'Negro', hex: '#171717' },
  { key: 'dorado-champan', label: 'Dorado champán', hex: '#d6b477' },
  { key: 'beige', label: 'Beige', hex: '#ede0cf' },
  { key: 'marfil', label: 'Marfil', hex: '#faf8f4' },
  { key: 'blanco', label: 'Blanco', hex: '#ffffff' },
];

/**
 * Con qué paleta empieza la tienda y a cuál vuelve «Restablecer»: los colores de la marca en Principal y en Superficie, y los
 * que trae la aplicación apagados (siguen en el código por si se quieren volver a encender). No toca la paleta del backoffice.
 */
export const STORE_INITIAL_PALETTE: ThemePalette = {
  primary: { disabled: PRIMARY_COLORS.map((color) => color.key), custom: BRAND_COLORS },
  surface: { disabled: SURFACE_COLORS.map((color) => color.key), custom: BRAND_COLORS },
};
