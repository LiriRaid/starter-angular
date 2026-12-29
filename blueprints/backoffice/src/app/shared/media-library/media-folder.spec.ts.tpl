import { mediaFolderOptions, productFolderOptions } from './media-folder';

describe('productFolderOptions', () => {
  it('tiene una carpeta por categoría y una para las fotos sin ella', () => {
    expect(productFolderOptions(['Blusas', 'Niño y niña'])).toEqual([
      { value: 'blusas', label: 'Blusas' },
      { value: 'nino-y-nina', label: 'Niño y niña' },
      { value: 'library', label: 'Sin categoría' },
    ]);
  });

  it('ofrece una etiqueta por carpeta, aunque dos categorías la compartan, y nunca mezcla una con las fotos sueltas', () => {
    expect(productFolderOptions(['Niño', 'Nino', 'Library'])).toEqual([
      { value: 'nino', label: 'Niño / Nino' },
      { value: 'c-library', label: 'Library' },
      { value: 'library', label: 'Sin categoría' },
    ]);
  });
});

describe('mediaFolderOptions', () => {
  it('lista primero las carpetas fijas y luego las páginas en su orden, con los nombres que les da el diseño', () => {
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
