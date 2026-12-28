import { mediaFolderOptions, productFolderOptions } from './media-folder';

describe('productFolderOptions', () => {
  it('has one folder per category and one for the photos without it', () => {
    expect(productFolderOptions(['Blusas', 'Niño y niña'])).toEqual([
      { value: 'blusas', label: 'Blusas' },
      { value: 'nino-y-nina', label: 'Niño y niña' },
      { value: 'library', label: 'Sin categoría' },
    ]);
  });

  it('offers one chip per folder, even when two categories share it, and never mixes one with the loose photos', () => {
    expect(productFolderOptions(['Niño', 'Nino', 'Library'])).toEqual([
      { value: 'nino', label: 'Niño / Nino' },
      { value: 'c-library', label: 'Library' },
      { value: 'library', label: 'Sin categoría' },
    ]);
  });
});

describe('mediaFolderOptions', () => {
  it('lists the fixed folders first and then the pages in their order, named as the design names them', () => {
    const pages = [
      { name: 'Inicio', slug: 'home' },
      { name: 'Tienda', slug: 'store' },
      { name: 'Ofertas', slug: 'ofertas' },
    ];
    expect(mediaFolderOptions(pages)).toEqual([
      { value: 'logo', label: 'Logo' },
      { value: 'brands', label: 'Marcas' },
      { value: 'collections', label: 'Colecciones' },
      { value: 'home', label: 'Inicio' },
      { value: 'store', label: 'Tienda' },
      { value: 'ofertas', label: 'Ofertas' },
    ]);
  });
});
