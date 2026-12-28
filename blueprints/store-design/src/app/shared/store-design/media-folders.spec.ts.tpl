import { DEFAULT_PAGES } from './store-pages';
import { mediaFolderFor } from './media-folders';

describe('mediaFolderFor', () => {
  const pages = [...DEFAULT_PAGES, { id: 'p1', name: 'Ofertas', slug: 'ofertas' }];

  it('puts the images of a section in the folder of the page it is on', () => {
    expect(mediaFolderFor({ type: 'image-banner' }, pages)).toBe('home');
    expect(mediaFolderFor({ type: 'gallery', pageId: 'store' }, pages)).toBe('store');
    expect(mediaFolderFor({ type: 'multicolumn', pageId: 'p1' }, pages)).toBe('ofertas');
  });

  it('keeps the logo of the header apart, whatever page it is on', () => {
    expect(mediaFolderFor({ type: 'header' }, pages)).toBe('logo');
  });

  it('keeps collection covers in their own folder', () => {
    expect(mediaFolderFor({ type: 'collection-list', pageId: 'store' }, pages)).toBe('collections');
  });

  it('falls back to Inicio when the page of the section no longer exists', () => {
    expect(mediaFolderFor({ type: 'text', pageId: 'borrada' }, pages)).toBe('home');
  });
});
