import { DOCUMENT, DestroyRef, Injectable, PLATFORM_ID, REQUEST, TransferState, computed, inject, makeStateKey, signal } from '@angular/core';
import { isPlatformServer } from '@angular/common';

import { followSystemMode, resolveStoreMode, storeVariables, switchModeInstantly, type StoreLook, type StoreMode } from '@shared/store-design/store-theme';
import { allColors, enabledColors } from '@core/theme/theme-palette';
import { ThemeService } from '@core/theme/theme.service';
import { SITE_LOGO, SITE_NAME } from './store-site';
import { StoreDocumentSource, sanitizeStoreDocument, type StoreDocument } from './store-document';

const DOCUMENT_KEY = makeStateKey<unknown>('store-document');
const FAILED_KEY = makeStateKey<boolean>('store-document-failed');

/** Donde se guarda el modo que eligió el visitante. El script de `index.html` lo lee antes de pintar con este mismo nombre: si cambia, cámbialo allí. */
export const STORE_MODE_KEY = 'store-mode';

const isMode = (value: unknown): value is StoreMode => value === 'light' || value === 'dark';

/**
 * El diseño publicado de la tienda y el modo en que se ve. El servidor lee el documento una vez y lo deja en la página
 * (`TransferState`); el navegador lo toma de ahí, así se hidrata con el mismo diseño con que se renderizó.
 *
 * El modo es el de la tienda (`system`: el claro u oscuro del navegador, también si cambia con la página abierta); si el
 * header lleva el botón para cambiarlo, el que eligió el visitante, guardado en este navegador. El servidor no conoce el del
 * navegador, así que la página lleva los colores de los dos modos y el script de `index.html` marca el suyo en `<html>`
 * antes de pintar: no se oculta nada ni se ve un modo y luego el otro. Un cambio de modo después no funde ningún color
 * (`switchModeInstantly`).
 */
@Injectable({ providedIn: 'root' })
export class StorefrontService {
  private readonly request = inject(REQUEST, { optional: true });
  private readonly source = inject(StoreDocumentSource);
  private readonly transfer = inject(TransferState);
  private readonly document = inject(DOCUMENT);
  private readonly theme = inject(ThemeService);
  private readonly onServer = isPlatformServer(inject(PLATFORM_ID));

  private readonly published = signal<StoreDocument>(sanitizeStoreDocument({}));
  readonly loadFailed = signal(false);
  private readonly chosenMode = signal<StoreMode | null>(null);
  /** El modo del navegador del visitante; en el servidor, claro. */
  private readonly systemMode = signal<StoreMode>('light');

  readonly design = computed(() => this.published().storeDesign);
  readonly sections = computed(() => this.design().sections);
  readonly brand = computed(() => SITE_NAME);
  readonly logo = computed(() => SITE_LOGO);
  readonly mode = computed<StoreMode>(() => (this.design().theme.visitorSwitch ? this.chosenMode() : null) ?? resolveStoreMode(this.design().theme.defaultMode, this.systemMode()));
  readonly look = computed<StoreLook>(() => {
    const { storePalette } = this.published();
    return {
      theme: this.design().theme,
      mode: this.mode(),
      palette: {
        primary: allColors(storePalette, 'primary'),
        surface: allColors(storePalette, 'surface'),
      },
      defaultControlAccent: enabledColors(storePalette, 'primary')[0]?.swatch,
    };
  });

  constructor() {
    if (this.onServer) return;
    const system = followSystemMode(this.document.defaultView, (mode) =>
      switchModeInstantly(this.document.documentElement, () => {
        this.systemMode.set(mode);
        this.paintMode();
      }),
    );
    this.systemMode.set(system.mode);
    inject(DestroyRef).onDestroy(system.stop);
  }

  /** Lee el documento: en el servidor, de su fuente; en el navegador, el que dejó el servidor, o de la fuente si no hay. */
  async load(): Promise<void> {
    this.chosenMode.set(this.onServer ? this.cookieMode(this.request?.headers.get('cookie') ?? '') : this.storedMode());
    if (!this.onServer && this.chosenMode()) this.persistMode(this.chosenMode()!);
    const handed = this.transfer.get(DOCUMENT_KEY, undefined);
    let stored: unknown;
    try {
      if (this.transfer.get(FAILED_KEY, false)) throw new Error('Store unavailable during SSR');
      stored = handed ?? (await this.source.load());
      this.loadFailed.set(false);
    } catch {
      if (this.onServer) this.transfer.set(FAILED_KEY, true);
      this.loadFailed.set(true);
      this.published.set(sanitizeStoreDocument({}));
      this.paintMode();
      return;
    }
    if (this.onServer) this.transfer.set(DOCUMENT_KEY, stored);
    this.published.set(sanitizeStoreDocument(stored));
    this.paintMode();
  }

  /** Vuelve a consultar la fuente después de un fallo, sin reutilizar el estado del render anterior. */
  async retry(): Promise<void> {
    this.transfer.remove(DOCUMENT_KEY);
    this.transfer.remove(FAILED_KEY);
    await this.load();
  }

  /** El visitante cambió de modo con el botón del header. */
  setMode(mode: StoreMode): void {
    this.persistMode(mode);
    switchModeInstantly(this.document.documentElement, () => {
      this.chosenMode.set(mode);
      this.paintMode();
    });
  }

  private persistMode(mode: StoreMode): void {
    try {
      localStorage.setItem(STORE_MODE_KEY, mode);
    } catch {
      // Sin almacenamiento el cambio dura lo que la página.
    }
    const secure = this.document.location?.protocol === 'https:' ? '; Secure' : '';
    try {
      this.document.cookie = `${STORE_MODE_KEY}=${mode}; Path=/; Max-Age=31536000; SameSite=Lax${secure}`;
    } catch {
      // La página actual aún puede cambiar de modo cuando las cookies de preferencia están bloqueadas.
    }
  }

  private storedMode(): StoreMode | null {
    try {
      const stored = localStorage.getItem(STORE_MODE_KEY);
      if (isMode(stored)) return stored;
    } catch {
      // Las cookies conservan la preferencia para el renderizado en servidor cuando el almacenamiento local está bloqueado.
    }
    try {
      return this.cookieMode(this.document.cookie);
    } catch {
      return null;
    }
  }

  private cookieMode(cookie: string): StoreMode | null {
    const mode = cookie.match(/(?:^|;\s*)store-mode=(light|dark)(?:;|$)/)?.[1];
    return isMode(mode) ? mode : null;
  }

  private paintMode(): void {
    const root = this.document.documentElement;
    const mode = this.mode();
    root.classList.toggle('dark', mode === 'dark');
    // Las variables de la aplicación que usan el tooltip, el popover y los paneles, para este mismo modo.
    this.theme.paintTokens(mode);
    root.style.colorScheme = mode;
    root.style.backgroundColor = this.background(mode);
    if (!this.onServer) return;
    root.setAttribute('data-store-mode', mode);
    root.toggleAttribute('data-visitor-switch', this.design().theme.visitorSwitch);
    root.toggleAttribute('data-store-system', this.design().theme.defaultMode === 'system');
    const preferred = this.design().theme.visitorSwitch ? this.chosenMode() : null;
    if (preferred) root.setAttribute('data-store-preferred-mode', preferred);
    else root.removeAttribute('data-store-preferred-mode');
    for (const each of ['light', 'dark'] as const) {
      root.setAttribute(`data-store-bg-${each}`, this.background(each));
    }
  }

  /** El fondo de la página en un modo: lo que se ve mientras la aplicación aún no pinta. */
  private background(mode: StoreMode): string {
    return storeVariables({ ...this.look(), mode })['--store-bg'] ?? '';
  }
}
