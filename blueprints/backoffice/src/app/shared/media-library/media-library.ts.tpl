import { InjectionToken } from '@angular/core';

import type { MediaAsset } from './media-uploader';

/** Qué página de la biblioteca se pide: el almacenamiento, la carpeta (solo en `site-images`), un texto del nombre y desde dónde seguir. */
export interface MediaListQuery {
  readonly bucket: MediaAsset['bucket'];
  readonly folder?: string;
  readonly text?: string;
  /** La fecha de la última imagen vista (`MediaPage.next`); sin ella, la página empieza por la más nueva. */
  readonly cursor?: string | null;
  readonly limit?: number;
}

export interface MediaPage {
  readonly assets: readonly MediaAsset[];
  /** Desde dónde sigue la lista; `null` es que no hay más. */
  readonly next: string | null;
}

/** Cuántas imágenes hay en cada almacenamiento y cuánto pesan. */
export interface MediaSummary {
  readonly site: number;
  readonly products: number;
  readonly bytes: number;
  /** Carpetas del sitio con imágenes. */
  readonly folders: number;
  /** Cuántas hay en cada carpeta, por `almacenamiento/carpeta`; una que no está, está vacía. */
  readonly perFolder?: Readonly<Record<string, number>>;
}

/** La imagen no se borró porque una sección publicada, los ajustes o el borrador guardado todavía la usan. */
export class MediaInUseError extends Error {
  constructor() {
    super('La imagen está en uso.');
    this.name = 'MediaInUseError';
  }
}

/**
 * Las imágenes ya subidas, para elegirlas de nuevo o borrarlas. Se conecta en los providers de la aplicación
 * (`HttpMediaLibrary`: el Worker de administración); mientras no se conecta ninguna, la biblioteca está vacía.
 */
export interface MediaLibrary {
  /** Una página de la biblioteca, la más nueva primero. Si falla, rechaza. */
  list(query: MediaListQuery): Promise<MediaPage>;
  /** Borra una imagen que nada usa. Rechaza con `MediaInUseError` si algo todavía la usa. */
  remove(id: string): Promise<void>;
  /** Los totales de la biblioteca; quien no los tiene no lo implementa. */
  summary?(): Promise<MediaSummary>;
}

/** Sin almacenamiento conectado no hay nada guardado: la lista sale vacía y no hay nada que borrar. */
const emptyLibrary: MediaLibrary = {
  list: async () => ({ assets: [], next: null }),
  remove: async () => undefined,
};

export const MEDIA_LIBRARY = new InjectionToken<MediaLibrary>('MEDIA_LIBRARY', {
  providedIn: 'root',
  factory: () => emptyLibrary,
});
