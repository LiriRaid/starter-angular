import { createSection, sanitizeStoreDesign } from './store-design';
import { DEFAULT_PAGES, RESERVED_PAGE_SLUGS, pageDescriptionLength, pageSections, sanitizePageDescription, sanitizePages } from './store-pages';

describe('dynamic store pages', () => {
  it('preserves an old design as Home without losing its blocks', () => {
    const block = createSection('text', 'intro');
    const design = sanitizeStoreDesign({ sections: [block] });
    expect(design.pages.map(({ id, slug }) => [id, slug])).toEqual([
      ['home', 'home'], ['news', 'new-arrivals'], ['store', 'store'], ['about', 'about'],
    ]);
    expect(pageSections(design, 'home').map((s) => s.id)).toEqual(['intro']);
  });
  it('publishes the initial navigation pages with English route slugs', () => {
    const design = sanitizeStoreDesign({ sections: [createSection('header', 'header')] });
    expect(design.pages.map((page) => page.slug)).toEqual(['home', 'new-arrivals', 'store', 'about']);
    expect((design.sections[0]?.settings['links'] as readonly { href: string }[]).map((link) => link.href)).toEqual([
      '/home', '/new-arrivals', '/store', '/about',
    ]);
  });
  it('upgrades the old Spanish links to the new route slugs', () => {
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
  it('sends the old Spanish links of Novedades to the page of Novedades, whatever route it has now', () => {
    const header = createSection('header', 'header');
    const design = sanitizeStoreDesign({
      pages: [{ id: 'news', name: 'Novedades', slug: 'ofertas' }],
      sections: [{ ...header, settings: { ...header.settings, links: [{ label: 'Novedades', href: '/novedades' }, { label: 'Novedades', href: '' }] } }],
    });
    expect((design.sections[0]?.settings['links'] as readonly { href: string }[]).map((link) => link.href)).toEqual(['/ofertas', '/ofertas']);
  });
  it('moves a design saved with the old route of Novedades (news) to the new one, in the page and in the header links', () => {
    const header = createSection('header', 'header');
    const design = sanitizeStoreDesign({
      pages: [{ id: 'news', name: 'Novedades', slug: 'news' }],
      sections: [{ ...header, settings: { ...header.settings, links: [{ label: 'Inicio', href: '/home' }, { label: 'Novedades', href: '/news' }] } }],
    });
    expect(design.pages.find((page) => page.id === 'news')?.slug).toBe('new-arrivals');
    expect((design.sections[0]?.settings['links'] as readonly { href: string }[]).map((link) => link.href)).toEqual(['/home', '/new-arrivals']);
  });
  it('leaves alone a page of the person that is called news on purpose, and its link', () => {
    const header = createSection('header', 'header');
    const design = sanitizeStoreDesign({
      pages: [{ id: 'noticias', name: 'Noticias', slug: 'news' }],
      sections: [{ ...header, settings: { ...header.settings, links: [{ label: 'Noticias', href: '/news' }] } }],
    });
    expect(design.pages.find((page) => page.id === 'noticias')?.slug).toBe('news');
    expect(design.pages.find((page) => page.id === 'news')?.slug).toBe('new-arrivals');
    expect((design.sections[0]?.settings['links'] as readonly { href: string }[]).map((link) => link.href)).toEqual(['/news']);
  });
  it('keeps the addresses of the account and the order away from the pages of the design', () => {
    const pages = sanitizePages([{ id: 'mine', name: 'Mía', slug: 'profile' }, { id: 'other', name: 'Otra', slug: 'orders' }]);
    expect(pages.map((page) => page.slug)).not.toContain('profile');
    expect(pages.map((page) => page.slug)).not.toContain('orders');
  });

  it('renders the shared header and only blocks assigned to the requested page', () => {
    const design = sanitizeStoreDesign({
      pages: [{ id: 'catalog', name: 'Catálogo', slug: 'catalog' }],
      sections: [createSection('header', 'header'), createSection('text', 'intro'), { ...createSection('catalog', 'products'), pageId: 'catalog' }],
    });
    expect(pageSections(design, 'home').map((s) => s.id)).toEqual(['header', 'intro', 'chat']);
    expect(pageSections(design, 'catalog').map((s) => s.id)).toEqual(['header', 'products', 'chat']);
    expect(pageSections(design, 'missing')).toEqual([]);
  });
  it('keeps the order in which the pages were saved, the factory ones and the created ones together', () => {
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
  it('puts the factory pages that were not saved before the saved ones', () => {
    const design = sanitizeStoreDesign({ pages: [{ id: 'about', name: 'Nosotros', slug: 'about' }, { id: 'c', name: 'Catálogo', slug: 'catalog' }] });
    expect(design.pages.map((page) => page.id)).toEqual(['home', 'news', 'store', 'about', 'c']);
  });
  it('rejects duplicate and unsafe routes and falls back to Home for orphan blocks', () => {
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

describe('the description of a page for search engines', () => {
  it('keeps it on one line and within 160 characters, and leaves it out when it is empty or not text', () => {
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

  it('counts what is saved, and cuts without splitting an emoji or leaving a space at the end', () => {
    expect(pageDescriptionLength('  a   b  ')).toBe(3);
    expect(pageDescriptionLength(7)).toBe(0);
    const cut = sanitizePageDescription('😀'.repeat(161));
    expect(Array.from(cut)).toHaveLength(160);
    expect(cut).not.toMatch(/[\uD800-\uDBFF]$/);
    expect(sanitizePageDescription(`${'a'.repeat(159)} bbb`)).toBe('a'.repeat(159));
  });
});

describe('reserved page slugs', () => {
  it('lists the fixed image folders, which no page can be called', () => {
    expect([...RESERVED_PAGE_SLUGS].sort()).toEqual(['brands', 'collections', 'logo']);
  });

  it('never become a page, even when a stored document asks for them', () => {
    const pages = sanitizePages([
      { id: 'a', name: 'Logo', slug: 'logo' },
      { id: 'b', name: 'Marcas', slug: 'brands' },
      { id: 'c', name: 'Colecciones', slug: 'collections' },
      { id: 'd', name: 'Ofertas', slug: 'ofertas' },
    ]);
    expect(pages.map((page) => page.slug)).toEqual([...DEFAULT_PAGES.map((page) => page.slug), 'ofertas']);
  });
});
