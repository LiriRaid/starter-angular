import { InjectionToken } from '@angular/core';

import { createSection, sanitizeStoreDesign, type SectionTypeId, type StoreDesign } from '@core/store-design/store-design';
import { sanitizePalette, type ThemePalette } from '@core/theme/theme-palette';
import { INITIAL_THEME_PALETTE } from '@core/theme/theme-palette.initial';

/**
 * Lo que la tienda necesita del documento del diseño que publica el backoffice: las secciones de la portada con sus
 * colores (`storeDesign`) y la paleta de la plataforma de donde salen esos colores (`palette`). El resto del documento,
 * que es del backoffice, no se lee.
 */
export interface StoreDocument {
  readonly storeDesign: StoreDesign;
  readonly palette: ThemePalette;
}

/**
 * De dónde sale el documento: la tienda lo pide al renderizar en el servidor y se lo entrega al navegador con la página.
 * Mientras no hay API, el de muestra (`SAMPLE_STORE_DOCUMENT`). Para leer el que publica el backoffice, se da otra
 * implementación de `STORE_DOCUMENT_SOURCE` en `app.config.ts`; lo que devuelva se limpia igual, nunca se confía en él.
 */
export interface StoreDocumentSource {
  load(): Promise<unknown>;
}

/** El documento como lo dibuja la tienda: secciones de tipos conocidos, con sus valores en sus límites, y una paleta válida. */
export function sanitizeStoreDocument(stored: unknown): StoreDocument {
  const { storeDesign, palette } = (typeof stored === 'object' && stored !== null ? stored : {}) as Record<string, unknown>;
  return { storeDesign: sanitizeStoreDesign(storeDesign), palette: palette === undefined ? INITIAL_THEME_PALETTE : sanitizePalette(palette) };
}

/** La portada de respaldo: un header con el botón de claro y oscuro, y una sección de cada clase, con los valores de fábrica de cada tipo. */
const SAMPLE_SECTIONS: readonly SectionTypeId[] = ['header', 'carousel', 'text', 'catalog', 'image-with-text', 'collection-list', 'product-carousel', 'newsletter'];

export const SAMPLE_STORE_DOCUMENT: StoreDocument = {
  storeDesign: sanitizeStoreDesign({ theme: { visitorSwitch: true }, sections: SAMPLE_SECTIONS.map((type) => createSection(type, type)) }),
  palette: INITIAL_THEME_PALETTE,
};

export const STORE_DOCUMENT_SOURCE = new InjectionToken<StoreDocumentSource>('STORE_DOCUMENT_SOURCE', {
  providedIn: 'root',
  factory: () => ({ load: () => Promise.resolve(SAMPLE_STORE_DOCUMENT) }),
});
