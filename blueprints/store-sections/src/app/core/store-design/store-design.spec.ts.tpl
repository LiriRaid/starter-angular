import { LucideIcons } from '@core/common/icons/lucide-icons';
import { MAX_SECTIONS, SECTION_GROUPS, SECTION_TYPES, SIZE_ROLES, STORE_DESIGN_VERSION, createSection, sanitizeStoreDesign, sectionSize, sectionSizeVariables, sectionSummary, sectionType, withoutTemporaryImages, type SizeRole, type StoreSection } from './store-design';
import { DEFAULT_STORE_THEME } from './store-theme';

describe('store design contract', () => {
  it('keeps separate framing identities when identical gallery images are reordered', () => {
    const section = createSection('gallery', 'gallery');
    const initial = sanitizeStoreDesign({ sections: [{ ...section, settings: { ...section.settings, images: [{ imageUrl: '/same.jpg', alt: 'A' }, { imageUrl: '/same.jpg', alt: 'B' }] } }] }).sections[0]!;
    const images = initial.settings['images'] as readonly Record<string, string>[];
    expect(images[0]?.['__frameId']).toBeTruthy();
    expect(images[0]?.['__frameId']).not.toBe(images[1]?.['__frameId']);
    const key = `item:images:${images[0]!['__frameId']}:imageUrl`;
    const saved = sanitizeStoreDesign({ sections: [{ ...initial, settings: { ...initial.settings, images: [images[1], images[0]] }, framing: { [key]: { desktop: { x: 25, y: 70 } } } }] }).sections[0]!;
    expect((saved.settings['images'] as readonly Record<string, string>[])[1]?.['__frameId']).toBe(images[0]?.['__frameId']);
    expect(saved.framing?.[key]?.desktop).toEqual({ x: 25, y: 70 });
  });
  it('does not save framing for a temporary gallery image', () => {
    const section = createSection('gallery', 'gallery');
    const source = (section.settings['images'] as readonly Record<string, string>[])[0]!;
    const key = `item:images:${source['__frameId']}:imageUrl`;
    const imageUrl = 'blob:http://localhost/temp';
    const design = sanitizeStoreDesign({ sections: [{ ...section, settings: { ...section.settings, images: [{ ...source, imageUrl }] }, framing: { [key]: { desktop: { x: 25, y: 70 } } } }] });
    const saved = withoutTemporaryImages(design, new Map([[imageUrl, '/previous.jpg']]));
    expect(saved.sections[0]?.framing?.[key]).toBeUndefined();
  });
  it('has a closed registry of section types, each with a label, an icon and its fields', () => {
    expect(SECTION_TYPES.map((type) => type.id)).toEqual([
      'header',
      'text',
      'multicolumn',
      'timeline',
      'carousel',
      'image-banner',
      'image-with-text',
      'split-banner',
      'two-images',
      'four-images',
      'gallery',
      'catalog',
      'product-carousel',
      'collection-list',
      'featured-product',
      'newsletter',
    ]);
    for (const type of SECTION_TYPES) {
      expect(type.label.length, type.id).toBeGreaterThan(0);
      expect(Object.keys(LucideIcons), type.id).toContain(type.icon);
      expect(type.fields.length, type.id).toBeGreaterThan(0);
      const keys = type.fields.map((field) => field.key);
      expect(new Set(keys).size, type.id).toBe(keys.length);
    }
  });

  it('puts every type in one group of the catalog, in the order of the groups, with three kinds of text', () => {
    expect(SECTION_GROUPS.map((group) => group.id)).toEqual(['navigation', 'text', 'media', 'products', 'other']);
    for (const type of SECTION_TYPES) expect(SECTION_GROUPS.map((group) => group.id), type.id).toContain(type.group);
    expect(SECTION_TYPES.filter((type) => type.group === 'text').map((type) => type.id)).toEqual(['text', 'multicolumn', 'timeline']);
    const order = SECTION_TYPES.map((type) => SECTION_GROUPS.findIndex((group) => group.id === type.group));
    expect(order).toEqual([...order].sort((a, b) => a - b));
  });

  it('gives every type defaults that already pass the contract, so a new section is saved as it is shown', () => {
    for (const type of SECTION_TYPES) {
      const section = createSection(type.id, 'a');
      expect(sanitizeStoreDesign({ sections: [section] }).sections, type.id).toEqual([section]);
      for (const field of type.fields) expect(section.settings, `${type.id}.${field.key}`).toHaveProperty(field.key);
    }
  });

  it('clamps the darkness of a banner and keeps the position of its text among its options', () => {
    const design = sanitizeStoreDesign({ sections: [{ id: 'a', type: 'image-banner', visible: true, settings: { overlay: 300, contentPosition: 'top-right' } }] });
    const settings = design.sections[0]?.settings ?? {};
    expect(settings['overlay']).toBe(80);
    expect(settings['contentPosition']).toBe('top-right');
  });

  it('offers the nine positions for image-banner content without changing horizontal-only controls', () => {
    const positions = sectionType('image-banner')?.fields.find((field) => field.key === 'contentPosition');
    expect(positions?.kind === 'select' ? positions.options.map(({ value }) => value) : []).toEqual([
      'top-left', 'top-center', 'top-right',
      'center-left', 'center', 'center-right',
      'bottom-left', 'bottom-center', 'bottom-right',
    ]);

    const textAlignment = sectionType('text')?.fields.find((field) => field.key === 'alignment');
    expect(textAlignment?.kind === 'select' ? textAlignment.options.map(({ value }) => value) : []).toEqual([
      'left', 'center', 'right',
    ]);
  });

  it('labels button and text sizes in Spanish with their actual measurements', () => {
    expect(SIZE_ROLES.buttons.options.map(({ label }) => label)).toEqual([
      'Extrapequeño · 28 px de alto',
      'Pequeño · 38 px de alto',
      'Mediano · 40 px de alto',
      'Grande · 42 px de alto',
      'Extra grande · 44 px de alto',
    ]);
    expect(SIZE_ROLES.heading.options[0]?.label).toBe('Título 1 · 48 px');
    expect(SIZE_ROLES.text.options.map(({ label }) => label)).toEqual([
      'Cuerpo 1 · 18 px',
      'Cuerpo 2 · 16 px',
      'Pie 1 · 14 px',
      'Pie 2 · 12 px',
    ]);
  });

  it('offers a configurable search width in rem with the existing default', () => {
    const header = sectionType('header');
    expect(header?.fields.find((field) => field.key === 'searchWidth')).toMatchObject({ kind: 'number', min: 1, max: 40 });
    expect(header?.defaults()['searchWidth']).toBe(16);
    for (const width of [2, 20]) {
      const design = sanitizeStoreDesign({ sections: [{ id: 'header', type: 'header', settings: { searchWidth: width } }] });
      expect(design.sections[0]?.settings['searchWidth']).toBe(width);
    }
  });

  it('includes a home link in new headers while keeping saved links', () => {
    const header = sectionType('header');
    expect(header?.defaults()['links']).toContainEqual({ label: 'Inicio', href: '/' });
    const saved = sanitizeStoreDesign({ sections: [{ id: 'header', type: 'header', settings: { links: [{ label: 'Colección', href: '/coleccion' }] } }] });
    expect(saved.sections[0]?.settings['links']).toEqual([{ label: 'Colección', href: '/coleccion' }]);
  });

  it('keeps the product of a featured product only when it is a valid id, or empty', () => {
    const stored = (productId: unknown) => sanitizeStoreDesign({ sections: [{ id: 'a', type: 'featured-product', visible: true, settings: { productId } }] }).sections[0]?.settings['productId'];
    expect(stored('bolso-cuero_01')).toBe('bolso-cuero_01');
    expect(stored('')).toBe('');
    expect(stored('../../admin?x=1')).toBe('');
    expect(stored('x'.repeat(65))).toBe('');
  });

  it('keeps a safe sample image for the featured product', () => {
    const stored = (imageUrl: string) => sanitizeStoreDesign({ sections: [{ id: 'a', type: 'featured-product', settings: { imageUrl } }] }).sections[0]?.settings['imageUrl'];
    expect(stored('https://example.com/product.webp')).toBe('https://example.com/product.webp');
    expect(stored('javascript:alert(1)')).toBe('');
  });

  it('sanitizes editable catalog names and non-negative prices within the section limit', () => {
    const products = Array.from({ length: 26 }, (_, index) => ({ name: `Producto ${index}`, price: index === 0 ? '-1' : index === 1 ? '1.999' : `${index}.50` }));
    const design = sanitizeStoreDesign({ sections: [{ id: 'catalog', type: 'catalog', settings: { limit: 3, products } }] });
    expect(design.sections[0]?.settings['products']).toEqual([
      { name: 'Producto 0', price: '0.00' },
      { name: 'Producto 1', price: '0.00' },
      { name: 'Producto 2', price: '2.50' },
      ...products.slice(3, 24).map((product) => ({ ...product, price: product.price })),
    ]);
  });

  it('creates a section with the defaults of its type, visible and with the id it is given', () => {
    const section = createSection('text', 'a1');
    expect(section).toMatchObject({ id: 'a1', type: 'text', visible: true });
    expect(section.settings['heading']).toBe(sectionType('text')?.defaults()['heading']);
  });

  it('keeps bounded image framing separately for desktop and mobile', () => {
    const imageUrl = 'https://example.com/a.webp';
    const section = createSection('image-banner', 'hero');
    const design = sanitizeStoreDesign({ sections: [{ ...section, settings: { ...section.settings, imageUrl }, framing: { [imageUrl]: { desktop: { x: 12, y: 75 }, mobile: { x: 120, y: -3 } } } }] });
    expect(design.sections[0]?.framing).toEqual({ [imageUrl]: { desktop: { x: 12, y: 75 }, mobile: { x: 100, y: 0 } } });
  });

  it('does not save framing indexed by a temporary blob URL', () => {
    const imageUrl = 'blob:http://localhost/temp';
    const section = createSection('image-banner', 'hero');
    const design = sanitizeStoreDesign({ sections: [{ ...section, settings: { ...section.settings, imageUrl }, framing: { [imageUrl]: { desktop: { x: 20, y: 70 } } } }] });
    expect(design.sections[0]?.framing?.[imageUrl]?.desktop).toEqual({ x: 20, y: 70 });
    const saved = withoutTemporaryImages(design, new Map([[imageUrl, 'https://example.com/old.webp']]));
    expect(saved.sections[0]?.settings['imageUrl']).toBe('https://example.com/old.webp');
    expect(saved.sections[0]?.framing?.[imageUrl]).toBeUndefined();
  });

  it('keeps a valid document as it is', () => {
    const sections = [createSection('text', 'a'), createSection('carousel', 'b'), createSection('catalog', 'c')];
    const design = sanitizeStoreDesign({ version: STORE_DESIGN_VERSION, sections });
    expect(design).toEqual({ version: STORE_DESIGN_VERSION, theme: DEFAULT_STORE_THEME, sections });
  });

  it('starts empty from nothing, or from what is not a document', () => {
    for (const stored of [undefined, null, 'x', 3, { sections: 'no' }]) {
      expect(sanitizeStoreDesign(stored)).toEqual({ version: STORE_DESIGN_VERSION, theme: DEFAULT_STORE_THEME, sections: [] });
    }
  });

  it('skips the sections of a type it does not know, so the store and the backoffice can be updated apart', () => {
    const design = sanitizeStoreDesign({ sections: [{ id: 'x', type: 'video-wall', visible: true, settings: {} }, createSection('text', 'a')] });
    expect(design.sections.map((section) => section.id)).toEqual(['a']);
  });

  it('drops the keys a type does not have and fills the missing ones with its defaults', () => {
    const design = sanitizeStoreDesign({ sections: [{ id: 'a', type: 'text', visible: true, settings: { heading: 'Hola', script: '<b>x</b>' } }] });
    const settings = design.sections[0]?.settings ?? {};
    expect(settings['heading']).toBe('Hola');
    expect(settings).not.toHaveProperty('script');
    expect(settings['body']).toBe(sectionType('text')?.defaults()['body']);
  });

  it('cuts texts, clamps numbers and keeps only the options of a select', () => {
    const design = sanitizeStoreDesign({
      sections: [{ id: 'a', type: 'catalog', visible: true, settings: { heading: 'x'.repeat(500), limit: 999, source: 'secret' } }],
    });
    const settings = design.sections[0]?.settings ?? {};
    expect(String(settings['heading'])).toHaveLength(200);
    expect(settings['limit']).toBe(24);
    expect(settings['source']).toBe(sectionType('catalog')?.defaults()['source']);
  });

  it('aligns a text to the left, the centre or the right', () => {
    const alignment = (value: string): unknown => sanitizeStoreDesign({ sections: [{ id: 'a', type: 'text', settings: { alignment: value } }] }).sections[0]?.settings['alignment'];
    expect(['left', 'center', 'right'].map(alignment)).toEqual(['left', 'center', 'right']);
    expect(alignment('justify')).toBe('center');
  });

  it('keeps the name of the store empty when it is left empty, and gives the usual one only when it is missing', () => {
    const brand = (settings: Record<string, unknown>): unknown => sanitizeStoreDesign({ sections: [{ id: 'h', type: 'header', settings }] }).sections[0]?.settings['brand'];
    expect(brand({ brand: '', logoUrl: '/logo.svg' })).toBe('');
    expect(brand({})).toBe('Tu tienda');
  });

  it('accepts only safe addresses for images and links', () => {
    const design = sanitizeStoreDesign({
      sections: [
        {
          id: 'a',
          type: 'two-images',
          visible: true,
          settings: {
            items: [
              { imageUrl: 'javascript:alert(1)', heading: 'A', href: '//evil.example' },
              { imageUrl: 'https://cdn.example/b.webp', heading: 'B', href: '/coleccion/b' },
            ],
          },
        },
      ],
    });
    const items = design.sections[0]?.settings['items'] as readonly Record<string, string>[];
    expect(items[0]).toEqual({ imageUrl: '', heading: 'A', href: '', __frameId: 'f0' });
    expect(items[1]).toEqual({ imageUrl: 'https://cdn.example/b.webp', heading: 'B', href: '/coleccion/b', __frameId: 'f1' });
  });

  it('keeps the number of items of a list between its limits', () => {
    const many = Array.from({ length: 20 }, () => ({ imageUrl: '/a.webp', heading: '', body: '' }));
    const design = sanitizeStoreDesign({ sections: [{ id: 'a', type: 'carousel', visible: true, settings: { slides: many } }] });
    expect((design.sections[0]?.settings['slides'] as unknown[]).length).toBe(6);
    const none = sanitizeStoreDesign({ sections: [{ id: 'b', type: 'carousel', visible: true, settings: { slides: [] } }] });
    expect((none.sections[0]?.settings['slides'] as unknown[]).length).toBe(1);
  });

  it('drops sections with an id that is not valid or repeated, and keeps at most the limit', () => {
    const repeated = sanitizeStoreDesign({ sections: [createSection('text', 'a'), createSection('text', 'a'), createSection('text', 'bad id!')] });
    expect(repeated.sections.map((section) => section.id)).toEqual(['a']);
    const sections: StoreSection[] = Array.from({ length: MAX_SECTIONS + 5 }, (_, index) => createSection('text', `s${index}`));
    expect(sanitizeStoreDesign({ sections }).sections).toHaveLength(MAX_SECTIONS);
  });

  it('keeps a single header, always first, wherever the document has it', () => {
    const design = sanitizeStoreDesign({ sections: [createSection('text', 'a'), createSection('header', 'h1'), createSection('text', 'b'), createSection('header', 'h2')] });
    expect(design.sections.map((section) => section.id)).toEqual(['h1', 'a', 'b']);
    const full = Array.from({ length: MAX_SECTIONS }, (_, index) => createSection('text', `s${index}`));
    const crowded = sanitizeStoreDesign({ sections: [...full, createSection('header', 'h')] }).sections;
    expect(crowded).toHaveLength(MAX_SECTIONS);
    expect(crowded[0]?.id).toBe('h');
  });

  it('gives every type sizes from the typography tokens and the sizes of sa-button, each default among its options', () => {
    const tokens = /^(tittle-[1-4]|subtitle-[1-3]|body-[12]|caption-[12])$/;
    for (const type of SECTION_TYPES) {
      for (const [role, size] of Object.entries(type.sizes) as [SizeRole, string][]) {
        expect(SIZE_ROLES[role].options.map((option) => option.value), `${type.id} ${role}`).toContain(size);
        if (role !== 'buttons') for (const option of SIZE_ROLES[role].options) expect(option.value).toMatch(tokens);
      }
    }
    expect(SIZE_ROLES.buttons.options.map((option) => option.value)).toEqual(['xsmall', 'small', 'medium', 'high', 'large']);
    expect(Object.keys(sectionType('header')?.sizes ?? {})).toEqual(['brand', 'links', 'buttons']);
  });

  it('keeps only the sizes of its type that are among their options', () => {
    const design = sanitizeStoreDesign({ sections: [{ ...createSection('text', 'a'), sizes: { heading: 'tittle-1', text: 'huge', brand: 'body-1', buttons: 'large' } }, { ...createSection('gallery', 'b'), sizes: 'big' }] });
    expect(design.sections[0]?.sizes).toEqual({ heading: 'tittle-1', buttons: 'large' });
    expect(design.sections[1]?.sizes).toBeUndefined();
  });

  it('turns the sizes of a section into variables, with the default of its type for what was not chosen', () => {
    const section = { type: 'text' as const, sizes: { heading: 'tittle-2', buttons: 'small' } };
    expect(sectionSize(section, 'text')).toBe('caption-1');
    expect(sectionSizeVariables(section)).toEqual({
      '--store-heading-size': 'var(--font-size-tittle-2)',
      '--store-text-size': 'var(--font-size-caption-1)',
      '--store-button-height': 'calc(2.375rem * var(--sa-ui-button-scale, 1))',
    });
    expect(sectionSizeVariables({ type: 'gallery' })).toEqual({ '--store-title-size': 'var(--font-size-body-1)' });
  });

  it('summarises a section by its heading, or by its type when it has none', () => {
    expect(sectionSummary(createSection('text', 'a'))).toBe(String(sectionType('text')?.defaults()['heading']));
    const empty = { ...createSection('gallery', 'b'), settings: { ...createSection('gallery', 'b').settings, heading: '' } };
    expect(sectionSummary(empty)).toBe('Galería');
  });
});
