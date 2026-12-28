import { InjectionToken, signal, type Signal } from '@angular/core';

/** Una página del sitio con carpeta propia en `site-images`. */
export interface MediaSitePage {
  readonly slug: string;
  readonly name: string;
}

/**
 * Las páginas del sitio, cada una con su carpeta de imágenes. Sin sitio publicado (un backoffice sin tienda) no hay
 * ninguna y quedan las carpetas fijas; el backoffice para ecommerce lo da con las páginas de su diseño.
 */
export const MEDIA_SITE_PAGES = new InjectionToken<Signal<readonly MediaSitePage[]>>('MEDIA_SITE_PAGES', {
  providedIn: 'root',
  factory: () => signal([]),
});

/** Una carpeta de `site-images` tal como se ofrece: su nombre en el sitio y su nombre de carpeta. */
export interface MediaFolderOption {
  readonly value: string;
  readonly label: string;
}

/** Las carpetas que no son una página. */
const FIXED_FOLDERS: readonly MediaFolderOption[] = [
  { value: 'logo', label: 'Logo' },
  { value: 'brands', label: 'Marcas' },
  { value: 'collections', label: 'Colecciones' },
];

/** La carpeta de una categoría en `product-images`: su nombre en minúsculas, sin tildes y con guiones; sin categoría, `library`. */
export function productFolder(category: string | null | undefined): string {
  const slug = (category ?? '')
    .normalize('NFD')
    .replace(/\p{Diacritic}/gu, '')
    .toLowerCase()
    .replace(/[^a-z0-9]+/g, '-')
    .replace(/^-+|-+$/g, '')
    .slice(0, 60);
  if (!slug) return 'library';
  // «library» es la de las fotos sin categoría: una categoría con ese nombre lleva otra.
  if (slug === 'library') return 'c-library';
  return /^[a-z]/.test(slug) ? slug : `c-${slug}`;
}

/** Las carpetas de `product-images`: una por categoría y la de las fotos sin categoría. */
export function productFolderOptions(categories: readonly string[]): readonly MediaFolderOption[] {
  // Categorías que solo difieren en tildes o signos comparten carpeta: un chip con los dos nombres.
  const folders = new Map<string, string>();
  for (const name of categories) {
    const value = productFolder(name);
    folders.set(value, folders.has(value) ? `${folders.get(value)} / ${name}` : name);
  }
  return [...[...folders].map(([value, label]) => ({ value, label })), { value: 'library', label: 'Sin categoría' }];
}

/** Las carpetas de `site-images`: las fijas y las páginas del diseño, en su orden y con su nombre. */
export function mediaFolderOptions(pages: readonly MediaSitePage[]): readonly MediaFolderOption[] {
  return [...FIXED_FOLDERS, ...pages.map((page) => ({ value: page.slug, label: page.name }))];
}
