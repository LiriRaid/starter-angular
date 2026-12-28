import type { StoreSection } from './store-design';
import type { StorePage } from './store-pages';

/**
 * La carpeta de `site-images` donde va una imagen de esta sección: el logo del header o del footer y las portadas de
 * colecciones tienen la suya; las demás, la de la página donde está la sección (Inicio si la página ya no existe).
 */
export function mediaFolderFor(section: Pick<StoreSection, 'type' | 'pageId'>, pages: readonly StorePage[]): string {
  if (section.type === 'header' || section.type === 'footer' || section.type === 'chat') return 'logo';
  if (section.type === 'collection-list') return 'collections';
  return pages.find((page) => page.id === (section.pageId ?? 'home'))?.slug ?? 'home';
}
