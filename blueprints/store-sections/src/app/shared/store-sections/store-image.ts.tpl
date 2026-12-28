import { Directive, InjectionToken, booleanAttribute, computed, inject, input } from '@angular/core';

/** La dirección de una foto para verla a `width` px de ancho. */
export type StoreImage = (url: string, width: number) => string;

/** Sin quien la reduzca (la vista previa, en local), la foto tal como se guardó. */
export const STORE_IMAGE = new InjectionToken<StoreImage>('STORE_IMAGE', { factory: () => (url) => url });

/** Dónde se publica la tienda y qué fotos de tu almacenamiento son públicas: lo único que Cloudflare puede reducir. */
export interface CloudflareImagesOptions {
  readonly storeHost: string;
  readonly stored: RegExp;
}

/**
 * Si publicas la tienda detrás de Cloudflare con las transformaciones de imágenes activas, cada foto llega reducida a lo
 * que se va a ver y en WebP o AVIF. Dalo en la tienda:
 * `{ provide: STORE_IMAGE, useFactory: () => cloudflareImages(location.hostname, { storeHost: 'tu-tienda.com', stored: /^https:\/\/tu-almacenamiento\// }) }`.
 * En otro dominio (la vista previa, en local) y para lo que no es público, la foto tal como se guardó; `scale-down` nunca la agranda.
 */
export const cloudflareImages = (host: string, { storeHost, stored }: CloudflareImagesOptions): StoreImage => (url, width) =>
  host === storeHost && stored.test(url) ? `/cdn-cgi/image/width=${width},quality=80,format=auto,fit=scale-down/${url}` : url;

/** La sección que abre la página: sus fotos se piden ya. */
@Directive({ selector: '[appStoreFirst]' })
export class StoreFirst {
  readonly appStoreFirst = input(false, { transform: booleanAttribute });
}

/** Una foto que espera a estar cerca, salvo en la sección que abre la página. */
@Directive({ selector: 'img[appStoreLazy]', host: { '[attr.loading]': 'loading()' } })
export class StoreLazy {
  private readonly section = inject(StoreFirst, { optional: true });

  protected loading(): 'lazy' | null {
    return this.section?.appStoreFirst() ? null : 'lazy';
  }
}

/** Los dos anchos de una foto según cuánto ocupa en un teléfono: media pantalla o entera. En escritorio se pide el grande. */
const SHOWN = {
  half: { widths: [384, 640], sizes: '(max-width: 575px) 50vw, 640px' },
  full: { widths: [750, 1200], sizes: '(max-width: 575px) 100vw, 1200px' },
} as const;

/** La foto en dos anchos, para que el navegador pida el que corresponde a su pantalla. Sin quien la reduzca no hay entre qué elegir. */
@Directive({ selector: 'img[appStoreSet]', host: { '[attr.srcset]': 'srcset()', '[attr.sizes]': 'srcset() ? shownAt().sizes : null' } })
export class StoreSet {
  private readonly sized = inject(STORE_IMAGE);
  readonly appStoreSet = input.required<string>();
  readonly shown = input<keyof typeof SHOWN>('half');
  protected readonly shownAt = computed(() => SHOWN[this.shown()]);

  protected readonly srcset = computed(() => {
    const url = this.appStoreSet();
    const { widths } = this.shownAt();
    return !url || this.sized(url, widths[0]) === url ? null : widths.map((width) => `${this.sized(url, width)} ${width}w`).join(', ');
  });
}
