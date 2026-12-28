import { DEFAULT_PAGES } from './store-pages';
import { mediaFolderFor } from './media-folders';

describe('mediaFolderFor', () => {
  const pages = [...DEFAULT_PAGES, { id: 'p1', name: 'Ofertas', slug: 'ofertas' }];

  it('pone las imágenes de una sección en la carpeta de la página en la que está', () => {
    expect(mediaFolderFor({ type: 'image-banner' }, pages)).toBe('home');
    expect(mediaFolderFor({ type: 'gallery', pageId: 'store' }, pages)).toBe('store');
    expect(mediaFolderFor({ type: 'multicolumn', pageId: 'p1' }, pages)).toBe('ofertas');
  });

  it('guarda aparte el logotipo de la cabecera, esté en la página que esté', () => {
    expect(mediaFolderFor({ type: 'header' }, pages)).toBe('logo');
  });

  it('guarda las portadas de colección en su propia carpeta', () => {
    expect(mediaFolderFor({ type: 'collection-list', pageId: 'store' }, pages)).toBe('collections');
  });

  it('recurre a Inicio cuando la página de la sección ya no existe', () => {
    expect(mediaFolderFor({ type: 'text', pageId: 'borrada' }, pages)).toBe('home');
  });
});
