import { DOCUMENT, DestroyRef, Injectable, PLATFORM_ID, TransferState, afterNextRender, computed, inject, makeStateKey, signal } from '@angular/core';
import { isPlatformServer } from '@angular/common';

import { followSystemMode, resolveStoreMode, storeVariables, switchModeInstantly, type StoreLook, type StoreMode } from '@core/store-design/store-theme';
import { allColors, enabledColors, sanitizePalette } from '@core/theme/theme-palette';
import { SAMPLE_STORE_DOCUMENT, STORE_DOCUMENT_SOURCE, sanitizeStoreDocument, type StoreDocument } from './store-document';

const DOCUMENT_KEY = makeStateKey<unknown>('store-document');

/** Donde se guarda el modo que eligió el visitante. El script de `index.html` lo lee antes de pintar con este mismo nombre: si cambia, cámbialo allí. */
export const STORE_MODE_KEY = 'store-mode';

/** Lo tapa `index.html` mientras el modo del visitante no es el de la página que llegó del servidor. */
const MODE_PENDING = 'store-mode-pending';
/** La clase con que `index.html` y `switchModeInstantly` dejan en 0 s las transiciones de color. */
const THEME_SWITCHING = 'theme-switching';

const isMode = (value: unknown): value is StoreMode => value === 'light' || value === 'dark';

/**
 * El diseño publicado de la tienda y el modo en que se ve. El servidor lee el documento una vez y lo deja en la página
 * (`TransferState`); el navegador lo toma de ahí, así se hidrata con el mismo diseño con que se renderizó.
 *
 * El modo es el de la tienda (`system`: el claro u oscuro del navegador, también si cambia con la página abierta); si el
 * header lleva el botón para cambiarlo, el que eligió el visitante, guardado en este navegador. El servidor, que no conoce
 * el del navegador, pinta en claro el `system` y marca `<html>` con el modo, el fondo de cada modo y si sigue al sistema;
 * el script de `index.html` pinta ese fondo y tapa la página hasta que la aplicación la pinta en el otro, así nunca se ve un
 * modo y luego el otro. Un cambio de modo después no funde ningún color (`switchModeInstantly`).
 */
@Injectable({ providedIn: 'root' })
export class StorefrontService {
  private readonly source = inject(STORE_DOCUMENT_SOURCE);
  private readonly transfer = inject(TransferState);
  private readonly document = inject(DOCUMENT);
  private readonly onServer = isPlatformServer(inject(PLATFORM_ID));

  private readonly published = signal<StoreDocument>(SAMPLE_STORE_DOCUMENT);
  private readonly chosenMode = signal<StoreMode | null>(null);
  /** El modo del navegador del visitante; en el servidor, claro. */
  private readonly systemMode = signal<StoreMode>('light');

  readonly design = computed(() => this.published().storeDesign);
  readonly sections = computed(() => this.design().sections);
  readonly mode = computed<StoreMode>(() => (this.design().theme.visitorSwitch ? this.chosenMode() : null) ?? resolveStoreMode(this.design().theme.defaultMode, this.systemMode()));
  readonly look = computed<StoreLook>(() => {
    const { storePalette, backofficePalette } = this.published();
    return { theme: this.design().theme, mode: this.mode(), palette: { primary: allColors(storePalette, 'primary'), surface: allColors(storePalette, 'surface') }, backofficePalette: { primary: allColors(backofficePalette, 'primary'), surface: allColors(backofficePalette, 'surface') }, defaultControlAccent: enabledColors(sanitizePalette(storePalette), 'primary')[0]?.swatch };
  });

  constructor() {
    // Destapa la página dos frames después de pintarla con el modo del visitante: para entonces el navegador ya calculó
    // los colores de ese modo sin transiciones (las apaga `index.html` mientras está tapada) y ninguno se ve cambiar.
    afterNextRender(() => requestAnimationFrame(() => requestAnimationFrame(() => this.document.documentElement.classList.remove(MODE_PENDING, THEME_SWITCHING))));
    if (this.onServer) return;
    const system = followSystemMode(this.document.defaultView, (mode) => switchModeInstantly(this.document.documentElement, () => {
      this.systemMode.set(mode);
      this.paintMode();
    }));
    this.systemMode.set(system.mode);
    inject(DestroyRef).onDestroy(system.stop);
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
    try {
      localStorage.setItem(STORE_MODE_KEY, mode);
    } catch {
      // Sin almacenamiento el cambio dura lo que la página.
    }
    switchModeInstantly(this.document.documentElement, () => {
      this.chosenMode.set(mode);
      this.paintMode();
    });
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
    root.toggleAttribute('data-store-system', this.design().theme.defaultMode === 'system');
    for (const each of ['light', 'dark'] as const) root.setAttribute(`data-store-bg-${each}`, this.background(each));
  }

  /** El fondo de la página en un modo: lo que se ve mientras la aplicación aún no pinta. */
  private background(mode: StoreMode): string {
    return storeVariables({ ...this.look(), mode })['--store-bg'] ?? '';
  }
}
