import { createSection, sanitizeStoreDesign, type SectionTypeId, type StoreDesign, type StoreSection } from './store-design';
import { DEFAULT_PAGES } from './store-pages';

/** Qué bloques lleva cada página de fábrica; el header, el footer y el chat salen en todas. */
const PAGES: Readonly<Record<string, readonly SectionTypeId[]>> = {
  home: ['announcement', 'carousel', 'catalog', 'collection-list', 'image-with-text', 'product-carousel', 'benefits', 'split-banner'],
  news: ['text', 'product-carousel', 'catalog'],
  store: ['shop'],
  about: ['text', 'timeline', 'multicolumn', 'faq', 'contact'],
};

/** Un bloque con los valores de fábrica de su tipo, en una página y con la marca de la tienda donde la lleva. */
function section(type: SectionTypeId, id: string, pageId: string, brand: string): StoreSection {
  const created = createSection(type, id);
  const branded = 'brand' in created.settings ? { ...created, settings: { ...created.settings, brand } } : created;
  return pageId === 'home' ? branded : { ...branded, pageId };
}

/**
 * La tienda de ejemplo: las cuatro páginas de fábrica con bloques de cada clase y el botón de claro y oscuro. Es lo que
 * enseñan la tienda y el editor del backoffice mientras no hay un diseño publicado; lo que se guarde lo reemplaza.
 */
export function sampleStoreDesign(brand: string): StoreDesign {
  const sections = [
    section('header', 'header', 'home', brand),
    ...Object.entries(PAGES).flatMap(([pageId, types]) => types.map((type, index) => section(type, `${pageId}-${type}-${index}`, pageId, brand))),
    section('footer', 'footer', 'home', brand),
    section('chat', 'chat', 'home', brand),
  ];
  return sanitizeStoreDesign({ pages: DEFAULT_PAGES, theme: { visitorSwitch: true }, sections });
}
