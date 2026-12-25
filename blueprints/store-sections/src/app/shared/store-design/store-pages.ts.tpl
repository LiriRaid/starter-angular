import type { StoreDesign, StoreSection } from './store-design';

export interface StorePage {
  readonly id: string;
  readonly name: string;
  readonly slug: string;
  /** Lo que Google muestra bajo el título de la página; sin ella, la descripción general de la tienda. */
  readonly description?: string;
}
export const MAX_PAGES = 20;
/** Más de esto Google lo corta. */
export const MAX_PAGE_DESCRIPTION = 160;
const collapse = (value: string): string[] => Array.from(value.replace(/\s+/g, ' ').trim());
/** Cuántos caracteres tiene la descripción ya normalizada: lo que cuenta para el límite, un emoji es uno. */
export function pageDescriptionLength(value: unknown): number {
  return typeof value === 'string' ? collapse(value).length : 0;
}
/** La descripción de una página como se guarda: en una línea, sin espacios de más y dentro de su límite, sin partir un emoji; vacía si no es texto. */
export function sanitizePageDescription(value: unknown): string {
  return typeof value === 'string' ? collapse(value).slice(0, MAX_PAGE_DESCRIPTION).join('').trimEnd() : '';
}
export const HOME_PAGE: StorePage = { id: 'home', name: 'Inicio', slug: 'home' };
export const DEFAULT_PAGES: readonly StorePage[] = [
  HOME_PAGE,
  { id: 'news', name: 'Novedades', slug: 'new-arrivals' },
  { id: 'store', name: 'Tienda', slug: 'store' },
  { id: 'about', name: 'Nosotros', slug: 'about' },
];
/** La ruta que tenía la página de Novedades antes de llamarse `new-arrivals`. */
const LEGACY_NEWS_SLUG = 'news';
export const PAGE_SLUG = /^[a-z][a-z0-9]*(?:-[a-z0-9]+)*$/;
/** Nombres de las carpetas fijas de `site-images`: ninguna página puede llamarse así, o sus imágenes se mezclarían. */
export const RESERVED_PAGE_SLUGS: readonly string[] = ['logo', 'brands', 'collections'];
/** Las direcciones que la tienda ya usa para lo suyo: la cuenta del cliente, su pedido y la ficha de cada producto. */
export const STORE_APP_SLUGS: readonly string[] = ['sign-in', 'profile', 'orders', 'shopping-cart', 'product', 'brand', 'cuenta', 'pedido', 'producto', 'marca'];

export function sanitizePages(value: unknown): readonly StorePage[] {
  const pages: StorePage[] = DEFAULT_PAGES.map((page) => ({ ...page }));
  /** Los ids en el orden en que se guardaron: así el orden de las páginas (el de los enlaces del header) se conserva. */
  const saved: string[] = [];
  for (const entry of Array.isArray(value) ? value.slice(0, MAX_PAGES) : []) {
    if (!entry || typeof entry !== 'object') continue;
    const { id, name, slug, description: rawDescription } = entry as Record<string, unknown>;
    const description = sanitizePageDescription(rawDescription);
    if (typeof id !== 'string' || !/^[A-Za-z0-9_-]{1,64}$/.test(id) || typeof name !== 'string' || !name.trim() || typeof slug !== 'string' || slug.length > 64 || !PAGE_SLUG.test(slug) || RESERVED_PAGE_SLUGS.includes(slug) || STORE_APP_SLUGS.includes(slug)) continue;
    const defaultIndex = pages.findIndex((page) => page.id === id);
    if (defaultIndex >= 0) {
      // Novedades se guardaba con la ruta `news` (noticias): pasa a la de ahora. Una ruta que la persona eligió no se toca.
      const route = id === 'news' && slug === LEGACY_NEWS_SLUG ? DEFAULT_PAGES[1]!.slug : slug;
      if (pages.some((page, index) => index !== defaultIndex && page.slug === route)) continue;
      pages[defaultIndex] = { id, name: name.trim().slice(0, 100), slug: route, ...(description ? { description } : {}) };
      if (!saved.includes(id)) saved.push(id);
      continue;
    }
    if (pages.some((page) => page.id === id || page.slug === slug)) continue;
    if (pages.length >= MAX_PAGES) break;
    pages.push({ id, name: name.trim().slice(0, 100), slug, ...(description ? { description } : {}) });
    saved.push(id);
  }
  // Las de fábrica que no se guardaron van primero, como siempre; después, todas las demás en el orden guardado.
  const byId = new Map(pages.map((page) => [page.id, page]));
  return [...pages.filter((page) => !saved.includes(page.id)), ...saved.map((id) => byId.get(id) as StorePage)];
}

/** El header, el footer y el chat, que salen en todas las páginas, y los bloques de la página, conservando el orden de publicación. */
export function pageSections(design: StoreDesign, pageId: string): readonly StoreSection[] {
  if (!design.pages.some((page) => page.id === pageId)) return [];
  return design.sections.filter((section) => section.type === 'header' || section.type === 'footer' || section.type === 'chat' || (section.pageId ?? 'home') === pageId);
}
