import { LucideIcons } from '@core/common/icons/lucide-icons';
import {
  MAX_SECTIONS,
  SECTION_GROUPS,
  SECTION_TYPES,
  SIZE_ROLES,
  STORE_DESIGN_VERSION,
  createSection,
  sanitizeStoreDesign,
  sectionSize,
  sectionSizeVariables,
  sectionSummary,
  sectionType,
  withoutTemporaryImages,
  type SizeRole,
  type StoreSection,
} from './store-design';
import { DEFAULT_PAGES } from './store-pages';
import { DEFAULT_STORE_THEME } from './store-theme';

describe('contrato del diseño de la tienda', () => {
  it('conserva identidades de encuadre distintas cuando se reordenan imágenes iguales de la galería', () => {
    const section = createSection('gallery', 'gallery');
    const initial = sanitizeStoreDesign({
      sections: [
        {
          ...section,
          settings: {
            ...section.settings,
            images: [
              { imageUrl: '/same.jpg', alt: 'A' },
              { imageUrl: '/same.jpg', alt: 'B' },
            ],
          },
        },
      ],
    }).sections[0]!;
    const images = initial.settings['images'] as readonly Record<string, string>[];
    expect(images[0]?.['__frameId']).toBeTruthy();
    expect(images[0]?.['__frameId']).not.toBe(images[1]?.['__frameId']);
    const key = `item:images:${images[0]!['__frameId']}:imageUrl`;
    const saved = sanitizeStoreDesign({
      sections: [
        {
          ...initial,
          settings: { ...initial.settings, images: [images[1], images[0]] },
          framing: { [key]: { desktop: { x: 25, y: 70 } } },
        },
      ],
    }).sections[0]!;
    expect((saved.settings['images'] as readonly Record<string, string>[])[1]?.['__frameId']).toBe(
      images[0]?.['__frameId'],
    );
    expect(saved.framing?.[key]?.desktop).toEqual({ x: 25, y: 70 });
  });
  it('no guarda encuadre de una imagen temporal de la galería', () => {
    const section = createSection('gallery', 'gallery');
    const source = (section.settings['images'] as readonly Record<string, string>[])[0]!;
    const key = `item:images:${source['__frameId']}:imageUrl`;
    const imageUrl = 'blob:http://localhost/temp';
    const design = sanitizeStoreDesign({
      sections: [
        {
          ...section,
          settings: { ...section.settings, images: [{ ...source, imageUrl }] },
          framing: { [key]: { desktop: { x: 25, y: 70 } } },
        },
      ],
    });
    const saved = withoutTemporaryImages(design, new Map([[imageUrl, '/previous.jpg']]));
    expect(saved.sections[0]?.framing?.[key]).toBeUndefined();
  });
  it('tiene un registro cerrado de tipos de sección, cada uno con etiqueta, icono y campos', () => {
    expect(SECTION_TYPES.map((type) => type.id)).toEqual([
      'header',
      'announcement',
      'footer',
      'chat',
      'text',
      'multicolumn',
      'timeline',
      'benefits',
      'faq',
      'carousel',
      'image-banner',
      'image-with-text',
      'split-banner',
      'two-images',
      'four-images',
      'gallery',
      'catalog',
      'shop',
      'product-carousel',
      'collection-list',
      'featured-product',
      'contact',
    ]);
    for (const type of SECTION_TYPES) {
      expect(type.label.length, type.id).toBeGreaterThan(0);
      expect(Object.keys(LucideIcons), type.id).toContain(type.icon);
      expect(type.fields.length, type.id).toBeGreaterThan(0);
      const keys = type.fields.map((field) => field.key);
      expect(new Set(keys).size, type.id).toBe(keys.length);
    }
  });

  it('pone cada tipo en un grupo del catálogo, en el orden de los grupos, con tres clases de texto', () => {
    expect(SECTION_GROUPS.map((group) => group.id)).toEqual([
      'navigation',
      'text',
      'media',
      'products',
      'other',
    ]);
    for (const type of SECTION_TYPES)
      expect(
        SECTION_GROUPS.map((group) => group.id),
        type.id,
      ).toContain(type.group);
    expect(SECTION_TYPES.filter((type) => type.group === 'text').map((type) => type.id)).toEqual([
      'text',
      'multicolumn',
      'timeline',
      'benefits',
      'faq',
    ]);
    const order = SECTION_TYPES.map((type) =>
      SECTION_GROUPS.findIndex((group) => group.id === type.group),
    );
    expect(order).toEqual([...order].sort((a, b) => a - b));
  });

  it('da a cada tipo valores por defecto que ya cumplen el contrato, así una sección nueva se guarda como se muestra', () => {
    for (const type of SECTION_TYPES) {
      const section = createSection(type.id, 'a');
      // Con un header o un footer entra además la del chat.
      expect(sanitizeStoreDesign({ sections: [section] }).sections.filter((each) => each.type !== 'chat' || type.id === 'chat'), type.id).toEqual([section]);
      for (const field of type.fields)
        expect(section.settings, `${type.id}.${field.key}`).toHaveProperty(field.key);
    }
  });

  it('limita la oscuridad de un banner y mantiene la posición de su texto entre sus opciones', () => {
    const design = sanitizeStoreDesign({
      sections: [
        {
          id: 'a',
          type: 'image-banner',
          visible: true,
          settings: { overlay: 300, contentPosition: 'top-right' },
        },
      ],
    });
    const settings = design.sections[0]?.settings ?? {};
    expect(settings['overlay']).toBe(80);
    expect(settings['contentPosition']).toBe('top-right');
  });

  it('ofrece las nueve posiciones para el contenido del banner sin cambiar los controles solo horizontales', () => {
    const positions = sectionType('image-banner')?.fields.find(
      (field) => field.key === 'contentPosition',
    );
    expect(positions?.kind === 'select' ? positions.options.map(({ value }) => value) : []).toEqual(
      [
        'top-left',
        'top-center',
        'top-right',
        'center-left',
        'center',
        'center-right',
        'bottom-left',
        'bottom-center',
        'bottom-right',
      ],
    );

    const textAlignment = sectionType('text')?.fields.find((field) => field.key === 'alignment');
    expect(
      textAlignment?.kind === 'select' ? textAlignment.options.map(({ value }) => value) : [],
    ).toEqual(['left', 'center', 'right', 'column']);
  });

  it('etiqueta los tamaños de botón y texto en español con sus medidas reales', () => {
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

  it('ofrece un ancho de buscador configurable en rem con el valor por defecto actual', () => {
    const header = sectionType('header');
    expect(header?.fields.find((field) => field.key === 'searchWidth')).toMatchObject({
      kind: 'number',
      min: 1,
      max: 40,
    });
    expect(header?.defaults()['searchWidth']).toBe(16);
    for (const width of [2, 20]) {
      const design = sanitizeStoreDesign({
        sections: [{ id: 'header', type: 'header', settings: { searchWidth: width } }],
      });
      expect(design.sections[0]?.settings['searchWidth']).toBe(width);
    }
  });

  it('incluye un enlace al inicio en las cabeceras nuevas, conservando los enlaces guardados', () => {
    const header = sectionType('header');
    expect(header?.defaults()['links']).toContainEqual({ label: 'Inicio', href: '/home' });
    const saved = sanitizeStoreDesign({
      sections: [
        {
          id: 'header',
          type: 'header',
          settings: { links: [{ label: 'Colección', href: '/coleccion' }] },
        },
      ],
    });
    expect(saved.sections[0]?.settings['links']).toEqual([
      { label: 'Colección', href: '/coleccion' },
    ]);
  });

  it('conserva el producto de un producto destacado solo cuando es un id válido, o vacío', () => {
    const stored = (productId: unknown) =>
      sanitizeStoreDesign({
        sections: [{ id: 'a', type: 'featured-product', visible: true, settings: { productId } }],
      }).sections[0]?.settings['productId'];
    expect(stored('bolso-cuero_01')).toBe('bolso-cuero_01');
    expect(stored('')).toBe('');
    expect(stored('../../admin?x=1')).toBe('');
    expect(stored('x'.repeat(65))).toBe('');
  });

  it('conserva una imagen de ejemplo segura para el producto destacado', () => {
    const stored = (imageUrl: string) =>
      sanitizeStoreDesign({
        sections: [{ id: 'a', type: 'featured-product', settings: { imageUrl } }],
      }).sections[0]?.settings['imageUrl'];
    expect(stored('https://example.com/product.webp')).toBe('https://example.com/product.webp');
    expect(stored('javascript:alert(1)')).toBe('');
  });

  it('depura los nombres editables del catálogo y los precios no negativos dentro del límite de la sección', () => {
    const products = Array.from({ length: 26 }, (_, index) => ({
      name: `Producto ${index}`,
      price: index === 0 ? '-1' : index === 1 ? '1.999' : `${index}.50`,
    }));
    const design = sanitizeStoreDesign({
      sections: [{ id: 'catalog', type: 'catalog', settings: { limit: 3, products } }],
    });
    expect(design.sections[0]?.settings['products']).toEqual([
      { name: 'Producto 0', price: '0.00' },
      { name: 'Producto 1', price: '0.00' },
      { name: 'Producto 2', price: '2.50' },
      ...products.slice(3, 24).map((product) => ({ ...product, price: product.price })),
    ]);
  });

  it('crea una sección con los valores de su tipo, visible y con el id que se le da', () => {
    const section = createSection('text', 'a1');
    expect(section).toMatchObject({ id: 'a1', type: 'text', visible: true });
    expect(section.settings['heading']).toBe(sectionType('text')?.defaults()['heading']);
  });

  it('guarda un encuadre de imagen acotado aparte para escritorio y móvil', () => {
    const imageUrl = 'https://example.com/a.webp';
    const section = createSection('image-banner', 'hero');
    const design = sanitizeStoreDesign({
      sections: [
        {
          ...section,
          settings: { ...section.settings, imageUrl },
          framing: { [imageUrl]: { desktop: { x: 12, y: 75 }, mobile: { x: 120, y: -3 } } },
        },
      ],
    });
    expect(design.sections[0]?.framing).toEqual({
      [imageUrl]: { desktop: { x: 12, y: 75 }, mobile: { x: 100, y: 0 } },
    });
  });

  it('no guarda encuadres indexados por una URL temporal de blob', () => {
    const imageUrl = 'blob:http://localhost/temp';
    const section = createSection('image-banner', 'hero');
    const design = sanitizeStoreDesign({
      sections: [
        {
          ...section,
          settings: { ...section.settings, imageUrl },
          framing: { [imageUrl]: { desktop: { x: 20, y: 70 } } },
        },
      ],
    });
    expect(design.sections[0]?.framing?.[imageUrl]?.desktop).toEqual({ x: 20, y: 70 });
    const saved = withoutTemporaryImages(
      design,
      new Map([[imageUrl, 'https://example.com/old.webp']]),
    );
    expect(saved.sections[0]?.settings['imageUrl']).toBe('https://example.com/old.webp');
    expect(saved.sections[0]?.framing?.[imageUrl]).toBeUndefined();
  });

  it('deja como está un documento válido', () => {
    const sections = [
      createSection('text', 'a'),
      createSection('carousel', 'b'),
      createSection('catalog', 'c'),
    ];
    const design = sanitizeStoreDesign({ version: STORE_DESIGN_VERSION, sections });
    expect(design).toEqual({ version: STORE_DESIGN_VERSION, pages: DEFAULT_PAGES, theme: DEFAULT_STORE_THEME, sections });
  });

  it('empieza vacío a partir de nada, o de lo que no es un documento', () => {
    for (const stored of [undefined, null, 'x', 3, { sections: 'no' }]) {
      expect(sanitizeStoreDesign(stored)).toEqual({
        version: STORE_DESIGN_VERSION,
        pages: DEFAULT_PAGES,
        theme: DEFAULT_STORE_THEME,
        sections: [],
      });
    }
  });

  it('omite las secciones de un tipo que no conoce, para que la tienda y el backoffice se puedan actualizar por separado', () => {
    const design = sanitizeStoreDesign({
      sections: [
        { id: 'x', type: 'video-wall', visible: true, settings: {} },
        createSection('text', 'a'),
      ],
    });
    expect(design.sections.map((section) => section.id)).toEqual(['a']);
  });

  it('descarta las claves que un tipo no tiene y rellena las que faltan con sus valores por defecto', () => {
    const design = sanitizeStoreDesign({
      sections: [
        { id: 'a', type: 'text', visible: true, settings: { heading: 'Hola', script: '<b>x</b>' } },
      ],
    });
    const settings = design.sections[0]?.settings ?? {};
    expect(settings['heading']).toBe('Hola');
    expect(settings).not.toHaveProperty('script');
    expect(settings['body']).toBe(sectionType('text')?.defaults()['body']);
  });

  it('recorta textos, limita números y conserva solo las opciones de una lista', () => {
    const design = sanitizeStoreDesign({
      sections: [
        {
          id: 'a',
          type: 'catalog',
          visible: true,
          settings: { heading: 'x'.repeat(500), limit: 999, source: 'secret' },
        },
      ],
    });
    const settings = design.sections[0]?.settings ?? {};
    expect(String(settings['heading'])).toHaveLength(200);
    expect(settings['limit']).toBe(24);
    expect(settings['source']).toBe(sectionType('catalog')?.defaults()['source']);
  });

  it('alinea un texto a la izquierda, al centro o a la derecha', () => {
    const alignment = (value: string): unknown =>
      sanitizeStoreDesign({ sections: [{ id: 'a', type: 'text', settings: { alignment: value } }] })
        .sections[0]?.settings['alignment'];
    expect(['left', 'center', 'right'].map(alignment)).toEqual(['left', 'center', 'right']);
    expect(alignment('justify')).toBe('center');
  });

  it('deja vacío el nombre de la tienda cuando se deja vacío, y pone el habitual solo cuando falta', () => {
    const brand = (settings: Record<string, unknown>): unknown =>
      sanitizeStoreDesign({ sections: [{ id: 'h', type: 'header', settings }] }).sections[0]
        ?.settings['brand'];
    expect(brand({ brand: '', logoUrl: '/logo.svg' })).toBe('');
    expect(brand({})).toBe('Tu tienda');
  });

  it('acepta solo direcciones seguras para imágenes y enlaces', () => {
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
    expect(items[0]).toEqual({ imageUrl: '', mobileImageUrl: '', heading: 'A', href: '', __frameId: 'f0' });
    expect(items[1]).toEqual({
      imageUrl: 'https://cdn.example/b.webp',
      mobileImageUrl: '',
      heading: 'B',
      href: '/coleccion/b',
      __frameId: 'f1',
    });
  });

  it('mantiene el número de elementos de una lista entre sus límites', () => {
    const many = Array.from({ length: 20 }, () => ({ imageUrl: '/a.webp', heading: '', body: '' }));
    const design = sanitizeStoreDesign({
      sections: [{ id: 'a', type: 'carousel', visible: true, settings: { slides: many } }],
    });
    expect((design.sections[0]?.settings['slides'] as unknown[]).length).toBe(6);
    const none = sanitizeStoreDesign({
      sections: [{ id: 'b', type: 'carousel', visible: true, settings: { slides: [] } }],
    });
    expect((none.sections[0]?.settings['slides'] as unknown[]).length).toBe(1);
  });

  it('descarta secciones con un id inválido o repetido, y conserva como mucho el límite', () => {
    const repeated = sanitizeStoreDesign({
      sections: [
        createSection('text', 'a'),
        createSection('text', 'a'),
        createSection('text', 'bad id!'),
      ],
    });
    expect(repeated.sections.map((section) => section.id)).toEqual(['a']);
    const sections: StoreSection[] = Array.from({ length: MAX_SECTIONS + 5 }, (_, index) =>
      createSection('text', `s${index}`),
    );
    expect(sanitizeStoreDesign({ sections }).sections).toHaveLength(MAX_SECTIONS);
  });

  it('conserva una sola cabecera, siempre primera, esté donde esté en el documento', () => {
    const design = sanitizeStoreDesign({
      sections: [
        createSection('text', 'a'),
        createSection('header', 'h1'),
        createSection('text', 'b'),
        createSection('header', 'h2'),
      ],
    });
    expect(design.sections.map((section) => section.id)).toEqual(['h1', 'a', 'b', 'chat']);
    const full = Array.from({ length: MAX_SECTIONS }, (_, index) =>
      createSection('text', `s${index}`),
    );
    const crowded = sanitizeStoreDesign({
      sections: [...full, createSection('header', 'h')],
    }).sections;
    expect(crowded).toHaveLength(MAX_SECTIONS);
    expect(crowded[0]?.id).toBe('h');
  });

  it('conserva un solo pie, siempre último y en todas las páginas', () => {
    const design = sanitizeStoreDesign({
      sections: [
        createSection('footer', 'f1'),
        createSection('text', 'a'),
        { ...createSection('footer', 'f2'), pageId: 'news' },
        createSection('header', 'h'),
      ],
    });
    expect(design.sections.map((section) => section.id)).toEqual(['h', 'a', 'f1', 'chat']);
    expect(design.sections.at(-2)).not.toHaveProperty('pageId');
    const full = Array.from({ length: MAX_SECTIONS }, (_, index) => createSection('text', `s${index}`));
    const crowded = sanitizeStoreDesign({ sections: [...full, createSection('footer', 'f')] }).sections;
    expect(crowded).toHaveLength(MAX_SECTIONS);
    expect(crowded.at(-1)?.id).toBe('f');
  });

  it('da al pie su boletín, sus redes, sus tres columnas y la línea de derechos, sin ancho que elegir', () => {
    const footer = createSection('footer', 'f');
    expect(sectionType('footer')?.fields.map((field) => field.key)).not.toContain('width');
    expect(footer.settings).toMatchObject({
      heading: 'Boletín',
      body: 'Suscríbete a nuestro boletín',
      infoTitle: 'Información',
      aboutTitle: 'Nosotros',
      policyTitle: 'Políticas',
      legal: 'Todos los derechos reservados.',
    });
    // «Síguenos» viene apagado y sin redes: se encienden cuando haya a dónde ir.
    expect(footer.settings).toMatchObject({ showSocial: false, socialLinks: [] });
  });

  it('lista las redes sociales a seguir, solo las que la tienda conoce', () => {
    const footer = (settings: Record<string, unknown>) => sanitizeStoreDesign({ sections: [{ id: 'f', type: 'footer', settings }] }).sections.find((section) => section.type === 'footer')!.settings;
    expect(footer({ showSocial: true, socialLinks: [{ network: 'youtube', href: 'https://youtube.com/@mitienda' }, { network: 'myspace', href: 'javascript:alert(1)' }] })).toMatchObject({
      showSocial: true,
      socialLinks: [{ network: 'youtube', href: 'https://youtube.com/@mitienda' }, { network: '', href: '' }],
    });
    // Lo guardado con un campo por red pasa a la lista, encendido porque ya se veía.
    expect(footer({ instagram: 'https://instagram.com/mitienda', facebook: '', whatsapp: 'https://wa.me/155599999999' })).toMatchObject({
      showSocial: true,
      socialLinks: [{ network: 'instagram', href: 'https://instagram.com/mitienda' }, { network: 'whatsapp', href: 'https://wa.me/155599999999' }],
    });
    expect(footer({ instagram: '', facebook: '' })).toMatchObject({ showSocial: false, socialLinks: [] });
  });

  it('lee un boletín antiguo como el pie, conservando sus textos y tomando la marca de la cabecera', () => {
    const design = sanitizeStoreDesign({
      sections: [
        { id: 'n', type: 'newsletter', pageId: 'news', settings: { heading: 'Suscríbete', width: 'full' } },
        { id: 'h', type: 'header', settings: { brand: 'MI TIENDA', logoUrl: '/logo.png' } },
        createSection('text', 't'),
      ],
    });
    expect(design.sections.map((section) => section.type)).toEqual(['header', 'text', 'footer', 'chat']);
    const footer = design.sections.at(-2)!;
    expect(footer).toMatchObject({ id: 'n', settings: { heading: 'Suscríbete', brand: 'MI TIENDA', logoUrl: '/logo.png' } });
    expect(footer).not.toHaveProperty('pageId');
    expect(footer.settings).not.toHaveProperty('width');
    const both = sanitizeStoreDesign({ sections: [{ id: 'n', type: 'newsletter', settings: {} }, createSection('footer', 'f')] });
    expect(both.sections.map((section) => section.id)).toEqual(['f', 'chat']);
  });

  it('da a un boletín convertido enlaces a donde están hoy las páginas', () => {
    const design = sanitizeStoreDesign({
      pages: [{ id: 'news', name: 'Ofertas', slug: 'sale' }],
      sections: [{ id: 'n', type: 'newsletter', settings: {} }],
    });
    expect(design.sections[0]?.settings['infoLinks']).toContainEqual({ label: 'Novedades', href: '/sale' });
  });

  it('da a un boletín antiguo los textos del pie, salvo que se hubieran escrito a mano', () => {
    const read = (settings: Record<string, string>) => sanitizeStoreDesign({ sections: [{ id: 'n', type: 'newsletter', settings }] }).sections[0]?.settings;
    expect(read({ heading: 'Únete a la lista', body: 'Novedades y descuentos, una vez al mes.' })).toMatchObject({ heading: 'Boletín', body: 'Suscríbete a nuestro boletín' });
    expect(read({ heading: 'Ofertas', body: 'Solo para ti.' })).toMatchObject({ heading: 'Ofertas', body: 'Solo para ti.' });
  });

  it('deja que una sección de ancho completo elija el espacio de arriba y de abajo', () => {
    const fields = sectionType('image-banner')!.fields.slice(0, 3);
    expect(fields.map((field) => field.key)).toEqual(['width', 'spaceTop', 'spaceBottom']);
    for (const field of fields.slice(1)) expect(field).toMatchObject({ kind: 'toggle', showWhen: { key: 'width', equals: 'full' } });
    expect(createSection('image-banner', 'b').settings).toMatchObject({ spaceTop: true, spaceBottom: true });
    for (const type of ['carousel', 'announcement'] as const) expect(createSection(type, type).settings).toMatchObject({ spaceTop: false, spaceBottom: true });
  });

  it('deja que el pie elija el tamaño de su marca, logotipo, texto y botón', () => {
    expect(sectionType('footer')?.sizes).toEqual({ brand: 'subtitle-3', logo: 'xl', text: 'caption-1', buttons: 'medium' });
  });

  it('empieza el pie con las dos políticas que pide Google, sin las de envíos y devoluciones', () => {
    const footer = createSection('footer', 'f');
    expect((footer.settings['policyLinks'] as { label: string }[]).map((link) => link.label)).toEqual(['Privacidad', 'Términos y condiciones']);
  });

  it('deja que cada bloque elija cómo aparece, y el anuncio corra como marquesina', () => {
    const options = (type: string) => {
      const field = sectionType(type)!.fields.find((entry) => entry.key === 'animation');
      return field?.kind === 'select' ? field.options.map((option) => option.value) : [];
    };
    expect(options('gallery')).toEqual(['none', 'fade', 'up', 'zoom']);
    expect(options('announcement')).toEqual(['marquee', 'none', 'fade', 'up', 'zoom']);
    expect([createSection('gallery', 'g').settings['animation'], createSection('announcement', 'a').settings['animation'], createSection('carousel', 'c').settings['animation']]).toEqual(['up', 'marquee', 'none']);
    expect(options('footer')).toEqual([]);
  });

  it('admite una respuesta larga en una lista de preguntas', () => {
    const answer = 'a'.repeat(600);
    const [faq] = sanitizeStoreDesign({
      sections: [{ id: 'q', type: 'faq', settings: { questions: [{ question: '¿Hacen envíos?', answer }] } }],
    }).sections;
    expect((faq?.settings['questions'] as { answer: string }[])[0]?.answer).toBe(answer);
  });

  it('da a cada tipo tamaños de los valores tipográficos, los de sa-button y las alturas del logotipo, cada valor por defecto entre sus opciones', () => {
    const tokens = /^(tittle-[1-4]|subtitle-[1-3]|body-[12]|caption-[12])$/;
    for (const type of SECTION_TYPES) {
      for (const [role, size] of Object.entries(type.sizes) as [SizeRole, string][]) {
        expect(
          SIZE_ROLES[role].options.map((option) => option.value),
          `${type.id} ${role}`,
        ).toContain(size);
        if (role !== 'buttons' && role !== 'logo')
          for (const option of SIZE_ROLES[role].options) expect(option.value).toMatch(tokens);
      }
    }
    expect(SIZE_ROLES.buttons.options.map((option) => option.value)).toEqual([
      'xsmall',
      'small',
      'medium',
      'high',
      'large',
    ]);
    expect(Object.keys(sectionType('header')?.sizes ?? {})).toEqual(['brand', 'logo', 'links', 'buttons']);
  });

  it('conserva solo los tamaños de su tipo que estén entre sus opciones', () => {
    const design = sanitizeStoreDesign({
      sections: [
        {
          ...createSection('text', 'a'),
          sizes: { heading: 'tittle-1', text: 'huge', brand: 'body-1', buttons: 'large' },
        },
        { ...createSection('gallery', 'b'), sizes: 'big' },
      ],
    });
    expect(design.sections[0]?.sizes).toEqual({ heading: 'tittle-1', buttons: 'large' });
    expect(design.sections[1]?.sizes).toBeUndefined();
  });

  it('convierte los tamaños de una sección en variables, con el valor de su tipo para lo que no se eligió', () => {
    const section = { type: 'text' as const, sizes: { heading: 'tittle-2', buttons: 'small' } };
    expect(sectionSize(section, 'text')).toBe('caption-1');
    expect(sectionSizeVariables(section)).toEqual({
      '--store-heading-size': 'var(--font-size-tittle-2)',
      '--store-text-size': 'var(--font-size-caption-1)',
      '--store-button-height': 'calc(2.375rem * var(--sa-ui-button-scale, 1))',
    });
    expect(sectionSizeVariables({ type: 'gallery' })).toEqual({
      '--store-title-size': 'var(--font-size-body-1)',
    });
  });

  it('da al logotipo de la cabecera un rol de tamaño: grande por defecto, y el elegido cuando es válido', () => {
    expect(sectionSize({ type: 'header' }, 'logo')).toBe('lg');
    expect(sectionSizeVariables({ type: 'header' })['--store-logo-height']).toBe('2.75rem');
    expect(
      sectionSizeVariables({ type: 'header', sizes: { logo: '2xl' } })['--store-logo-height'],
    ).toBe('5rem');
    expect(sectionSizeVariables({ type: 'header', sizes: { logo: 'xl' } })['--store-logo-height']).toBe('3.5rem');
    expect(sectionSizeVariables({ type: 'text' })['--store-logo-height']).toBeUndefined();
  });

  it('resume una sección por su encabezado, o por su tipo cuando no tiene', () => {
    expect(sectionSummary(createSection('text', 'a'))).toBe(
      String(sectionType('text')?.defaults()['heading']),
    );
    const empty = {
      ...createSection('gallery', 'b'),
      settings: { ...createSection('gallery', 'b').settings, heading: '' },
    };
    expect(sectionSummary(empty)).toBe('Galería');
  });
});

describe('las rutas de los enlaces de una sección', () => {
  const ROUTES = ['/home', '/new-arrivals', '/store', '/about'];
  const links = (value: unknown): string[] =>
    JSON.stringify(value)
      .match(/"(\/[a-z-]*)"/g)
      ?.map((match) => match.slice(1, -1))
      .filter((route) => !route.startsWith('/assets')) ?? [];

  it('van por defecto a una página de la tienda, por su ruta en inglés, nunca a una en español', () => {
    for (const type of SECTION_TYPES) {
      for (const route of links(createSection(type.id, 'x').settings)) expect(ROUTES, type.id + ' → ' + route).toContain(route);
    }
  });

  it('se corrigen al leer un diseño guardado con las rutas antiguas en español', () => {
    const banner = createSection('image-banner', 'banner');
    const design = sanitizeStoreDesign({
      sections: [{ ...banner, settings: { ...banner.settings, buttonHref: '/tienda' } }],
    });
    expect(design.sections[0]?.settings['buttonHref']).toBe('/store');
    const text = createSection('image-with-text', 'text');
    const other = sanitizeStoreDesign({ sections: [{ ...text, settings: { ...text.settings, buttonHref: '/nosotros' } }] });
    expect(other.sections[0]?.settings['buttonHref']).toBe('/about');
    const kept = sanitizeStoreDesign({ sections: [{ ...banner, settings: { ...banner.settings, buttonHref: 'https://ejemplo.com/tienda' } }] });
    expect(kept.sections[0]?.settings['buttonHref']).toBe('https://ejemplo.com/tienda');
  });
});
