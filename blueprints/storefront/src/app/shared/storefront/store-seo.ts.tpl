import { Injectable, DOCUMENT, inject } from '@angular/core';
import { Meta, Title } from '@angular/platform-browser';

import { sanitizePageDescription, type StorePage } from '@shared/store-design/store-pages';
import { SITE_LOCALE, SITE_NAME, SITE_ORIGIN } from './store-site';

/** El título de la portada: el nombre de la tienda, que es lo que Google enseña como enlace. Agrégale lo que la gente busca. */
const HOME_TITLE = SITE_NAME;
/** La descripción de la tienda: la de una página que no tiene la suya. */
export const DEFAULT_DESCRIPTION = `${SITE_NAME}: descubre la nueva colección y compra en línea.`;
/** La imagen que sale al compartir el enlace (WhatsApp, Facebook): reemplaza `public/assets/share.png` por una captura de tu portada, de 1200×630. */
const SHARE_IMAGE = '/assets/share.png';

/**
 * La foto de un producto para compartir. Las redes leen mejor un JPG de unos 800 px: si tu servidor de imágenes las
 * transforma, pide aquí esa versión.
 */
const shared = (photo: string): string => photo;

/** Lo que Google y las redes leen de la cabecera de cada página: descripción, dirección canónica y Open Graph. */
@Injectable({ providedIn: 'root' })
export class StoreSeo {
  private readonly meta = inject(Meta);
  private readonly title = inject(Title);
  private readonly document = inject(DOCUMENT);

  /** Pone la cabecera de una página de la tienda; sin página (una ruta que no existe) pide que no se indexe. */
  apply(page: StorePage | undefined, photo?: string): void {
    if (!page) {
      this.meta.updateTag({ name: 'robots', content: 'noindex' });
      this.removeCanonical();
      return;
    }
    this.meta.removeTag('name="robots"');
    const description = sanitizePageDescription(page.description) || DEFAULT_DESCRIPTION;
    const url = `${SITE_ORIGIN}/${page.slug}`;
    if (page.id === 'home') this.title.setTitle(HOME_TITLE);
    const title = this.title.getTitle() || SITE_NAME;
    const image = photo ? shared(photo) : `${SITE_ORIGIN}${SHARE_IMAGE}`;

    this.meta.updateTag({ name: 'description', content: description });
    this.setCanonical(url);
    this.meta.updateTag({ property: 'og:type', content: 'website' });
    this.meta.updateTag({ property: 'og:site_name', content: SITE_NAME });
    this.meta.updateTag({ property: 'og:locale', content: SITE_LOCALE });
    this.meta.updateTag({ property: 'og:title', content: title });
    this.meta.updateTag({ property: 'og:description', content: description });
    this.meta.updateTag({ property: 'og:url', content: url });
    this.meta.updateTag({ name: 'twitter:card', content: 'summary_large_image' });
    this.meta.updateTag({ name: 'twitter:title', content: title });
    this.meta.updateTag({ name: 'twitter:description', content: description });
    this.meta.updateTag({ property: 'og:image', content: image });
    this.meta.updateTag({ name: 'twitter:image', content: image });
    // El tamaño se sabe solo el de la portada; el de cada foto, no.
    for (const [property, content] of [['og:image:width', '1200'], ['og:image:height', '630']] as const) {
      if (photo) this.meta.removeTag(`property="${property}"`);
      else this.meta.updateTag({ property, content });
    }
  }

  private setCanonical(url: string): void {
    let link = this.document.head.querySelector<HTMLLinkElement>('link[rel="canonical"]');
    if (!link) {
      link = this.document.createElement('link');
      link.setAttribute('rel', 'canonical');
      this.document.head.appendChild(link);
    }
    link.setAttribute('href', url);
  }

  private removeCanonical(): void {
    this.document.head.querySelector('link[rel="canonical"]')?.remove();
  }
}
