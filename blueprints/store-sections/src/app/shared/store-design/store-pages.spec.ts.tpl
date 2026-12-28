import { createSection, sanitizeStoreDesign } from './store-design';
import { DEFAULT_PAGES, RESERVED_PAGE_SLUGS, pageDescriptionLength, pageSections, sanitizePageDescription, sanitizePages } from './store-pages';

describe('páginas dinámicas de la tienda', () => {
  it('conserva un diseño antiguo como Inicio sin perder sus bloques', () => {
    const block = createSection('text', 'intro');
    const design = sanitizeStoreDesign({ sections: [block] });
    expect(design.pages.map(({ id, slug }) => [id, slug])).toEqual([
      ['home', 'home'], ['news', 'new-arrivals'], ['store', 'store'], ['about', 'about'],
    ]);
    expect(pageSections(design, 'home').map((s) => s.id)).toEqual(['intro']);
  });
  it('publica las páginas iniciales de navegación con rutas en inglés', () => {
    const design = sanitizeStoreDesign({ sections: [createSection('header', 'header')] });
    expect(design.pages.map((page) => page.slug)).toEqual(['home', 'new-arrivals', 'store', 'about']);
    expect((design.sections[0]?.settings['links'] as readonly { href: string }[]).map((link) => link.href)).toEqual([
      '/home', '/new-arrivals', '/store', '/about',
    ]);
  });
  it('actualiza los enlaces antiguos en español a las rutas nuevas', () => {
    const header = createSection('header', 'header');
    const design = sanitizeStoreDesign({
      sections: [{
        ...header,
        settings: { ...header.settings, links: [
          { label: 'Inicio', href: '/home' }, { label: 'Novedades', href: '/novedades' },
          { label: 'Tienda', href: '/tienda' }, { label: 'Nosotros', href: '/nosotros' },
        ] },
      }],
    });
    expect((design.sections[0]?.settings['links'] as readonly { href: string }[]).map((link) => link.href)).toEqual([
      '/home', '/new-arrivals', '/store', '/about',
    ]);
  });
  it('envía los enlaces antiguos en español de Novedades a la página de Novedades, tenga la ruta que tenga ahora', () => {
    const header = createSection('header', 'header');
    const design = sanitizeStoreDesign({
      pages: [{ id: 'news', name: 'Novedades', slug: 'ofertas' }],
      sections: [{ ...header, settings: { ...header.settings, links: [{ label: 'Novedades', href: '/novedades' }, { label: 'Novedades', href: '' }] } }],
    });
    expect((design.sections[0]?.settings['links'] as readonly { href: string }[]).map((link) => link.href)).toEqual(['/ofertas', '/ofertas']);
  });
  it('pasa un diseño guardado con la ruta antigua de Novedades (news) a la nueva, en la página y en los enlaces de la cabecera', () => {
    const header = createSection('header', 'header');
    const design = sanitizeStoreDesign({
      pages: [{ id: 'news', name: 'Novedades', slug: 'news' }],
      sections: [{ ...header, settings: { ...header.settings, links: [{ label: 'Inicio', href: '/home' }, { label: 'Novedades', href: '/news' }] } }],
    });
    expect(design.pages.find((page) => page.id === 'news')?.slug).toBe('new-arrivals');
    expect((design.sections[0]?.settings['links'] as readonly { href: string }[]).map((link) => link.href)).toEqual(['/home', '/new-arrivals']);
  });
  it('deja en paz una página de la persona llamada news a propósito, y su enlace', () => {
    const header = createSection('header', 'header');
    const design = sanitizeStoreDesign({
      pages: [{ id: 'noticias', name: 'Noticias', slug: 'news' }],
      sections: [{ ...header, settings: { ...header.settings, links: [{ label: 'Noticias', href: '/news' }] } }],
    });
    expect(design.pages.find((page) => page.id === 'noticias')?.slug).toBe('news');
    expect(design.pages.find((page) => page.id === 'news')?.slug).toBe('new-arrivals');
    expect((design.sections[0]?.settings['links'] as readonly { href: string }[]).map((link) => link.href)).toEqual(['/news']);
  });
  it('mantiene las direcciones de la cuenta y del pedido fuera de las páginas del diseño', () => {
    const pages = sanitizePages([{ id: 'mine', name: 'Mía', slug: 'profile' }, { id: 'other', name: 'Otra', slug: 'orders' }]);
    expect(pages.map((page) => page.slug)).not.toContain('profile');
    expect(pages.map((page) => page.slug)).not.toContain('orders');
  });

  it('dibuja la cabecera compartida y solo los bloques asignados a la página pedida', () => {
    const design = sanitizeStoreDesign({
      pages: [{ id: 'catalog', name: 'Catálogo', slug: 'catalog' }],
      sections: [createSection('header', 'header'), createSection('text', 'intro'), { ...createSection('catalog', 'products'), pageId: 'catalog' }],
    });
    expect(pageSections(design, 'home').map((s) => s.id)).toEqual(['header', 'intro', 'chat']);
    expect(pageSections(design, 'catalog').map((s) => s.id)).toEqual(['header', 'products', 'chat']);
    expect(pageSections(design, 'missing')).toEqual([]);
  });
  it('conserva el orden en que se guardaron las páginas, las de fábrica y las creadas juntas', () => {
    const design = sanitizeStoreDesign({
      pages: [
        { id: 'home', name: 'Inicio', slug: 'home' },
        { id: 'store', name: 'Tienda', slug: 'store' },
        { id: 'c', name: 'Catálogo', slug: 'catalog' },
        { id: 'news', name: 'Ofertas', slug: 'new-arrivals' },
        { id: 'about', name: 'Nosotros', slug: 'about' },
      ],
    });
    expect(design.pages.map((page) => [page.id, page.name])).toEqual([
      ['home', 'Inicio'], ['store', 'Tienda'], ['c', 'Catálogo'], ['news', 'Ofertas'], ['about', 'Nosotros'],
    ]);
  });
  it('pone las páginas de fábrica que no se habían guardado antes de las guardadas', () => {
    const design = sanitizeStoreDesign({ pages: [{ id: 'about', name: 'Nosotros', slug: 'about' }, { id: 'c', name: 'Catálogo', slug: 'catalog' }] });
    expect(design.pages.map((page) => page.id)).toEqual(['home', 'news', 'store', 'about', 'c']);
  });
  it('rechaza rutas duplicadas e inseguras y recurre a Inicio para los bloques huérfanos', () => {
    const design = sanitizeStoreDesign({
      pages: [
        { id: 'c', name: 'Catálogo', slug: 'catalog' },
        { id: 'd', name: 'Duplicado', slug: 'catalog' },
        { id: 'x', name: 'Unsafe', slug: '../admin' },
      ],
      sections: [{ ...createSection('text', 'intro'), pageId: 'missing' }],
    });
    expect(design.pages.map((p) => p.slug)).toEqual(['home', 'new-arrivals', 'store', 'about', 'catalog']);
    expect(pageSections(design, 'home').map((s) => s.id)).toEqual(['intro']);
  });
});

describe('la descripción de una página para los buscadores', () => {
  it('la mantiene en una línea y dentro de 160 caracteres, y la omite cuando está vacía o no es texto', () => {
    const long = 'a'.repeat(200);
    const pages = sanitizePages([
      { id: 'home', name: 'Inicio', slug: 'home', description: '  Ropa   y\naccesorios  ' },
      { id: 'a1', name: 'Ofertas', slug: 'ofertas', description: long },
      { id: 'a2', name: 'Otra', slug: 'otra', description: '   ' },
      { id: 'a3', name: 'Mas', slug: 'mas', description: 7 },
    ]);
    expect(pages.find((page) => page.id === 'home')?.description).toBe('Ropa y accesorios');
    expect(pages.find((page) => page.id === 'a1')?.description).toHaveLength(160);
    expect(pages.find((page) => page.id === 'a2')).not.toHaveProperty('description');
    expect(pages.find((page) => page.id === 'a3')).not.toHaveProperty('description');
    expect(sanitizePageDescription(null)).toBe('');
  });

  it('cuenta lo que se guarda, y recorta sin partir un emoji ni dejar un espacio al final', () => {
    expect(pageDescriptionLength('  a   b  ')).toBe(3);
    expect(pageDescriptionLength(7)).toBe(0);
    const cut = sanitizePageDescription('😀'.repeat(161));
    expect(Array.from(cut)).toHaveLength(160);
    expect(cut).not.toMatch(/[\uD800-\uDBFF]$/);
    expect(sanitizePageDescription(`${'a'.repeat(159)} bbb`)).toBe('a'.repeat(159));
  });
});

describe('rutas de página reservadas', () => {
  it('lista las carpetas fijas de imágenes, que ninguna página puede llamarse así', () => {
    expect([...RESERVED_PAGE_SLUGS].sort()).toEqual(['brands', 'collections', 'logo']);
  });

  it('nunca llegan a ser una página, aunque un documento guardado las pida', () => {
    const pages = sanitizePages([
      { id: 'a', name: 'Logo', slug: 'logo' },
      { id: 'b', name: 'Marcas', slug: 'brands' },
      { id: 'c', name: 'Colecciones', slug: 'collections' },
      { id: 'd', name: 'Ofertas', slug: 'ofertas' },
    ]);
    expect(pages.map((page) => page.slug)).toEqual([...DEFAULT_PAGES.map((page) => page.slug), 'ofertas']);
  });
});
