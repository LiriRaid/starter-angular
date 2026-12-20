import type { ThemePalette } from './theme-palette';

/**
 * Con qué colores empieza la aplicación mientras nadie guarde otra paleta desde Preferencias de Diseño → Tema. Para que
 * nazca con los de una marca, apaga los que sobran por su clave (`theme-palettes.ts`) y agrega los suyos:
 *
 *   primary: { disabled: ['angular', 'indigo'], custom: [{ key: 'dorado', label: 'Dorado', hex: '#d4b072' }] }
 *
 * De un color agregado solo se escribe el principal: sus tonos se calculan.
 */
export const INITIAL_THEME_PALETTE: ThemePalette = {
  primary: { disabled: [], custom: [] },
  surface: { disabled: [], custom: [] },
};
