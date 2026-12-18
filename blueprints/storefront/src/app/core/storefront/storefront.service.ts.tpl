import { DOCUMENT, Injectable, PLATFORM_ID, TransferState, afterNextRender, computed, inject, makeStateKey, signal } from '@angular/core';
import { isPlatformServer } from '@angular/common';

import { storeVariables, type StoreLook, type StoreMode } from '@core/store-design/store-theme';
import { allColors } from '@core/theme/theme-palette';
import { SAMPLE_STORE_DOCUMENT, STORE_DOCUMENT_SOURCE, sanitizeStoreDocument, type StoreDocument } from './store-document';

const DOCUMENT_KEY = makeStateKey<unknown>('store-document');

/** Donde se guarda el modo que eligió el visitante. El script de `index.html` lo lee antes de pintar con este mismo nombre: si cambia, cámbialo allí. */
export const STORE_MODE_KEY = 'store-mode';

/** Lo tapa `index.html` mientras el modo del visitante no es el de la página que llegó del servidor. */
const MODE_PENDING = 'store-mode-pending';

const isMode = (value: unknown): value is StoreMode => value === 'light' || value === 'dark';

/**
 * El diseño publicado de la tienda y el modo en que se ve. El servidor lee el documento una vez y lo deja en la página
 * (`TransferState`); el navegador lo toma de ahí, así se hidrata con el mismo diseño con que se renderizó.
 *
 * El modo es el de la tienda; si el header lleva el botón para cambiarlo, el que eligió el visitante, guardado en este
 * navegador. El servidor marca `<html>` con el modo de la tienda y el fondo de cada modo, y el script de `index.html` pinta
 * ese fondo y tapa la página hasta que la aplicación la pinta en el otro, así nunca se ve un modo y luego el otro.
 */
@Injectable({ providedIn: 'root' })
export class StorefrontService {
  private readonly source = inject(STORE_DOCUMENT_SOURCE);
  private readonly transfer = inject(TransferState);
  private readonly document = inject(DOCUMENT);
  private readonly onServer = isPlatformServer(inject(PLATFORM_ID));

  private readonly published = signal<StoreDocument>(SAMPLE_STORE_DOCUMENT);
  private readonly chosenMode = signal<StoreMode | null>(null);

  readonly design = computed(() => this.published().storeDesign);
  readonly sections = computed(() => this.design().sections);
  readonly mode = computed<StoreMode>(() => (this.design().theme.visitorSwitch ? this.chosenMode() : null) ?? this.design().theme.defaultMode);
  readonly look = computed<StoreLook>(() => {
    const { palette } = this.published();
    return { theme: this.design().theme, mode: this.mode(), palette: { primary: allColors(palette, 'primary'), surface: allColors(palette, 'surface') } };
  });

  constructor() {
    // Destapa la página dos frames después de pintarla con el modo del visitante: para entonces el navegador ya calculó
    // los colores de ese modo sin transiciones (las apaga `index.html` mientras está tapada) y ninguno se ve cambiar.
    afterNextRender(() => requestAnimationFrame(() => requestAnimationFrame(() => this.document.documentElement.classList.remove(MODE_PENDING))));
  }

  /** Lee el documento: en el servidor, de su fuente; en el navegador, el que dejó el servidor, o de la fuente si no hay. */
  async load(): Promise<void> {
    const handed = this.transfer.get(DOCUMENT_KEY, undefined);
    const stored = handed ?? (await this.source.load());
    if (this.onServer) this.transfer.set(DOCUMENT_KEY, stored);
    this.published.set(sanitizeStoreDocument(stored));
    if (!this.onServer) this.chosenMode.set(this.storedMode());
    this.paintMode();
  }

  /** El visitante cambió de modo con el botón del header. */
  setMode(mode: StoreMode): void {
    this.chosenMode.set(mode);
    try {
      localStorage.setItem(STORE_MODE_KEY, mode);
    } catch {
      // Sin almacenamiento el cambio dura lo que la página.
    }
    this.paintMode();
  }

  private storedMode(): StoreMode | null {
    try {
      const stored = localStorage.getItem(STORE_MODE_KEY);
      return isMode(stored) ? stored : null;
    } catch {
      return null;
    }
  }

  private paintMode(): void {
    const root = this.document.documentElement;
    const mode = this.mode();
    root.classList.toggle('dark', mode === 'dark');
    root.style.colorScheme = mode;
    root.style.backgroundColor = this.background(mode);
    if (!this.onServer) return;
    root.setAttribute('data-store-mode', mode);
    root.toggleAttribute('data-visitor-switch', this.design().theme.visitorSwitch);
    for (const each of ['light', 'dark'] as const) root.setAttribute(`data-store-bg-${each}`, this.background(each));
  }

  /** El fondo de la página en un modo: lo que se ve mientras la aplicación aún no pinta. */
  private background(mode: StoreMode): string {
    return storeVariables({ ...this.look(), mode })['--store-bg'] ?? '';
  }
}
