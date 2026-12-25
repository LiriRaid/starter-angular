import { sanitizeStoreDesign, type StoreDesign } from '@shared/store-design/store-design';
import { sanitizePalette, type ThemePalette } from '@core/theme/theme-palette';
import { INITIAL_THEME_PALETTE } from '@core/theme/theme-palette.initial';

/**
 * Lo que la tienda necesita del documento del diseño que publica el backoffice: las secciones de cada página con sus
 * colores (`storeDesign`) y la paleta propia de ecommerce (`storePalette`). El resto del documento, que es del backoffice,
 * no se lee.
 */
export interface StoreDocument {
  readonly storeDesign: StoreDesign;
  readonly storePalette: ThemePalette;
}

/**
 * De dónde sale el documento: la tienda lo pide al renderizar en el servidor y se lo entrega al navegador con la página.
 * Mientras no conectas tu API, el de ejemplo (`InMemoryStoreDocumentSource`); con ella, `HttpStoreDocumentSource`. Se elige
 * en `data.providers.ts`. Lo que devuelva se limpia igual: nunca se confía en él.
 */
export abstract class StoreDocumentSource {
  abstract load(): Promise<unknown>;
}

/** El documento como lo dibuja la tienda: secciones de tipos conocidos, con sus valores en sus límites, y una paleta válida. */
export function sanitizeStoreDocument(stored: unknown): StoreDocument {
  const { storeDesign, storePalette } = (typeof stored === 'object' && stored !== null ? stored : {}) as Record<string, unknown>;
  return {
    storeDesign: sanitizeStoreDesign(storeDesign),
    storePalette: sanitizePalette(storePalette ?? INITIAL_THEME_PALETTE),
  };
}
