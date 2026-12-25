import type { StoreSection } from '@shared/store-design/store-design';
import { settingText } from './section-content';

/** Las letras que puede llevar el nombre de la tienda; sus archivos se declaran en `store-header-section.ts`. */
const BRAND_FONTS: Readonly<Record<string, string>> = {
  cinzel: "'Store Cinzel', serif",
  playfair: "'Store Playfair', serif",
  cormorant: "'Store Cormorant', serif",
  'great-vibes': "'Store Great Vibes', cursive",
};

/**
 * La letra del nombre según el header publicado, que la llevan él y el pie. Un diseño de antes de poder elegirla lleva
 * Cinzel; `inter` («La de la tienda») y una lista sin header devuelven `null`: se queda la de la página.
 */
export const brandFontOf = (sections: readonly StoreSection[]): string | null => {
  const header = sections.find((section) => section.type === 'header');
  return header ? (BRAND_FONTS[settingText(header, 'brandFont') || 'cinzel'] ?? null) : null;
};
