import { signal } from '@angular/core';
import { TestBed } from '@angular/core/testing';
import {
  DesignPreferencesService,
  type DesignPreferences,
} from '@core/design-preferences/design-preferences.service';
import {
  DESIGN_PREFERENCES_STORE,
  type DesignPreferencesDocument,
  type DesignPreferencesStore,
} from '@core/design-preferences/design-preferences.store';
import { MAX_SECTIONS, createSection } from './store-design';
import { StoreDesignService } from './store-design.service';

class FakeStore implements DesignPreferencesStore {
  readonly canSave = signal(true);
  document: DesignPreferencesDocument | null = null;
  readonly saves: DesignPreferences[] = [];
  load = vi.fn(async () => this.document);
  save = vi.fn(async (preferences: DesignPreferences) => {
    this.saves.push(preferences);
    return { version: `v${this.saves.length}`, preferences };
  });
}

describe('StoreDesignService', () => {
  let store: FakeStore;
  let preferences: DesignPreferencesService;

  const start = async (
    document: DesignPreferencesDocument | null = null,
  ): Promise<StoreDesignService> => {
    store = new FakeStore();
    store.document = document;
    TestBed.configureTestingModule({
      providers: [{ provide: DESIGN_PREFERENCES_STORE, useValue: store }],
    });
    preferences = TestBed.inject(DesignPreferencesService);
    await preferences.initialize();
    return TestBed.inject(StoreDesignService);
  };

  const ids = (service: StoreDesignService): string[] =>
    service.sections().map((section) => section.id);

  it('guarda la descripción de una página para Google, recortada, y rechaza una más larga que el límite', async () => {
    const service = await start();
    expect(service.savePage('Ofertas', 'ofertas', undefined, '  Lo más barato  ')).toBeNull();
    const id = service.activePageId();
    expect(service.value().pages.find((page) => page.id === id)?.description).toBe('Lo más barato');

    expect(service.savePage('Ofertas', 'ofertas', id, 'x'.repeat(161))).toMatch(/160/);
    expect(service.value().pages.find((page) => page.id === id)?.description).toBe('Lo más barato');

    const spaced = `${'x'.repeat(80)}${' '.repeat(100)}${'y'.repeat(70)}`;
    expect(service.savePage('Ofertas', 'ofertas', id, spaced)).toBeNull();
    expect(service.value().pages.find((page) => page.id === id)?.description).toBe(`${'x'.repeat(80)} ${'y'.repeat(70)}`);

    expect(service.savePage('Ofertas', 'ofertas', id, '')).toBeNull();
    expect(service.value().pages.find((page) => page.id === id)).not.toHaveProperty('description');
  });

  it('crea páginas independientes, guarda a cuál pertenece cada cosa y conserva la cabecera y navegación compartidas', async () => {
    const service = await start();
    service.add('header');
    const intro = service.add('text')!;
    expect(service.savePage('Catálogo', 'catalog')).toBeNull();
    const catalogId = service.activePageId();
    const products = service.add('catalog')!;
    expect(service.pageSections().map(section => section.id)).toEqual([service.sections()[0]!.id, products.id, 'chat']);
    expect(service.value().pages.find(page => page.id === catalogId)?.slug).toBe('catalog');
    service.selectPage('home');
    expect(service.pageSections().map(section => section.id)).toContain(intro.id);
    expect(service.pageSections().map(section => section.id)).not.toContain(products.id);
    expect(service.savePage('Duplicada', 'catalog')).toBeTruthy();
    service.setTheme({ visitorSwitch: true });
    expect(service.value().pages).toHaveLength(5);
    const reloaded = service.value();
    service.load(reloaded);
    service.selectPage(catalogId);
    expect(service.pageSections().map(section => section.id)).toContain(products.id);
  });

  it('mantiene el pie al final y en todas las páginas, y lo empieza con la marca de la cabecera', async () => {
    const service = await start();
    service.add('header');
    const header = service.sections()[0]!;
    service.update(header.id, { brand: 'MI TIENDA', logoUrl: '/logo.png' });
    expect(service.savePage('Catálogo', 'catalog')).toBeNull();
    const footer = service.add('footer')!;
    expect(footer).not.toHaveProperty('pageId');
    expect(footer.settings).toMatchObject({ brand: 'MI TIENDA', logoUrl: '/logo.png' });
    const block = service.add('text')!;
    expect(service.pageSections().map((section) => section.id)).toEqual([header.id, block.id, footer.id, 'chat']);
    service.reorderPage([header.id, footer.id, block.id]);
    expect(service.pageSections().at(-2)?.id).toBe(footer.id);
    service.selectPage('home');
    expect(service.pageSections().map((section) => section.id)).toEqual([header.id, footer.id, 'chat']);
    expect(service.duplicate(footer.id)?.id).toBe(footer.id);
    expect(service.add('footer')?.id).toBe(footer.id);
  });

  it('conserva los enlaces reordenados a mano de la cabecera cuando se guarda el nombre o la dirección de una página', async () => {
    const service = await start();
    service.add('header');
    const header = service.sections().find((section) => section.type === 'header')!;
    service.update(header.id, { links: [
      { label: 'Inicio', href: '/home' },
      { label: 'Tienda', href: '/store' },
      { label: 'Novedades', href: '/new-arrivals' },
      { label: 'Nosotros', href: '/about' },
    ] });
    expect(service.savePage('Catálogo', 'catalog')).toBeNull();
    const links = service.sections().find((section) => section.type === 'header')?.settings['links'];
    expect(links).toEqual([
      { label: 'Inicio', href: '/home' },
      { label: 'Tienda', href: '/store' },
      { label: 'Novedades', href: '/new-arrivals' },
      { label: 'Nosotros', href: '/about' },
      { label: 'Catálogo', href: '/catalog' },
    ]);
  });

  it('ordena las páginas como están ordenados los enlaces de la cabecera, dejando al final las que no tienen', async () => {
    const service = await start();
    service.add('header');
    const header = service.sections().find((section) => section.type === 'header')!;
    service.update(header.id, { links: [
      { label: 'Inicio', href: '/home' },
      { label: 'Tienda', href: '/store' },
      { label: 'Novedades', href: '/new-arrivals' },
    ] });
    expect(service.pages().map((page) => page.slug)).toEqual(['home', 'store', 'new-arrivals', 'about']);
    service.update(header.id, { links: [
      { label: 'Nosotros', href: '/about' },
      { label: 'Inicio', href: '/home' },
    ] });
    expect(service.pages().map((page) => page.slug)).toEqual(['about', 'home', 'store', 'new-arrivals']);
  });

  it('sigue un enlace aunque lleve barra final, consulta o ancla', async () => {
    const service = await start();
    service.add('header');
    const header = service.sections().find((section) => section.type === 'header')!;
    service.update(header.id, { links: [
      { label: 'Nosotros', href: '/about/' },
      { label: 'Tienda', href: '/store?x=1' },
      { label: 'Novedades', href: '/new-arrivals#ofertas' },
    ] });
    expect(service.pages().map((page) => page.slug)).toEqual(['about', 'store', 'new-arrivals', 'home']);
  });

  it('hace que el enlace de una página renombrada tome el nombre nuevo, aunque tuviera texto propio', async () => {
    const service = await start();
    service.add('header');
    const header = service.sections().find((section) => section.type === 'header')!;
    service.update(header.id, { links: [
      { label: 'Casa', href: '/home' },
      { label: 'Novedades', href: '/new-arrivals' },
    ] });
    const news = service.pages().find((page) => page.slug === 'new-arrivals')!;
    const home = service.pages().find((page) => page.slug === 'home')!;
    expect(service.savePage('Ofertas', 'new-arrivals', news.id)).toBeNull();
    expect(service.savePage('Principal', 'home', home.id)).toBeNull();
    const links = service.sections().find((section) => section.type === 'header')?.settings['links'];
    expect(links).toEqual([
      { label: 'Principal', href: '/home' },
      { label: 'Ofertas', href: '/new-arrivals' },
    ]);
  });

  it('comparte el espacio entre dos secciones: al quitarlo en una se quita en la vecina', async () => {
    const service = await start();
    const [first, second, third] = (['image-banner', 'two-images', 'carousel'] as const).map((type) => service.add(type)!);
    for (const section of [first!, second!, third!]) service.update(section.id, { width: 'full' });
    const stored = (id: string) => service.sections().find((section) => section.id === id)!.settings;
    // El carrusel nace pegado arriba: la de encima lo dice.
    expect(service.spaced(second!.id, 'spaceBottom')).toBe(false);
    service.setSpace(second!.id, 'spaceTop', false);
    expect(service.spaced(first!.id, 'spaceBottom')).toBe(false);
    expect(stored(first!.id)['spaceBottom']).toBe(false);
    service.setSpace(first!.id, 'spaceBottom', true);
    expect(service.spaced(second!.id, 'spaceTop')).toBe(true);
    expect(stored(second!.id)['spaceTop']).toBe(true);
    // Una vecina con márgenes no quita la separación, diga lo que diga lo que tiene guardado.
    service.update(third!.id, { width: 'contained' });
    expect(service.spaced(second!.id, 'spaceBottom')).toBe(true);
  });

  it('mantiene los enlaces del pie apuntando a una página cuya dirección cambia', async () => {
    const service = await start();
    service.add('footer');
    const news = service.pages().find((page) => page.slug === 'new-arrivals')!;
    expect(service.savePage('Ofertas', 'sale', news.id)).toBeNull();
    const footer = service.sections().find((section) => section.type === 'footer')!;
    expect(footer.settings['infoLinks']).toContainEqual({ label: 'Novedades', href: '/sale' });
  });

  it('apunta los enlaces de fábrica del pie y del anuncio a donde están hoy esas páginas', async () => {
    const service = await start();
    service.add('announcement');
    const news = service.pages().find((page) => page.id === 'news')!;
    expect(service.savePage('Ofertas', 'sale', news.id)).toBeNull();
    service.selectPage('home');
    const settings = (type: string) => service.sections().find((section) => section.type === type)!.settings;
    const announced = () => (settings('announcement')['messages'] as Record<string, string>[])[0]!['linkHref'];
    expect(announced()).toBe('/sale');
    service.add('footer');
    expect(settings('footer')['infoLinks']).toContainEqual({ label: 'Novedades', href: '/sale' });
    service.remove(service.sections().find((section) => section.type === 'announcement')!.id);
    service.add('announcement');
    expect(announced()).toBe('/sale');
  });

  it('pone y quita lo fuerte que es un color de una sección, y lo olvida al quitar el color', async () => {
    const service = await start();
    const section = service.add('text')!;
    const colors = () => service.sections().find((item) => item.id === section.id)?.colors;
    service.setSectionColor(section.id, 'background', 'surface:beige');
    service.setSectionIntensity(section.id, 'background', 60);
    expect(colors()).toEqual({ background: 'surface:beige', intensity: { background: 60 } });
    service.setSectionIntensity(section.id, 'background', 100);
    expect(colors()).toEqual({ background: 'surface:beige' });
    service.setSectionIntensity(section.id, 'background', 40);
    service.setSectionColor(section.id, 'background', undefined);
    expect(colors()).toBeUndefined();
  });

  it('deshace un cambio de intensidad', async () => {
    const service = await start();
    const section = service.add('text')!;
    service.setSectionColor(section.id, 'border', 'surface:beige');
    service.setSectionIntensity(section.id, 'border', 50);
    expect(service.undo()).toBe('Cambiar la intensidad de un color');
    expect(service.sections().find((item) => item.id === section.id)?.colors).toEqual({ border: 'surface:beige' });
  });

  it('empieza vacío cuando la plataforma no tiene diseño de la tienda', async () => {
    const service = await start();
    expect(service.sections()).toEqual([]);
    expect(service.pages().map(({ name, slug }) => [name, slug])).toEqual([
      ['Inicio', 'home'], ['Novedades', 'new-arrivals'], ['Tienda', 'store'], ['Nosotros', 'about'],
    ]);
    expect(preferences.hasChanges()).toBe(false);
  });

  it('lee las secciones guardadas en el documento de las preferencias de diseño, depuradas', async () => {
    const service = await start({
      version: 'v0',
      preferences: {
        storeDesign: { sections: [createSection('text', 'a'), { id: 'b', type: 'unknown' }] },
      },
    });
    expect(ids(service)).toEqual(['a']);
  });

  it('añade al final una sección de un tipo y la abre', async () => {
    const service = await start();
    const added = service.add('carousel');
    expect(service.sections().at(-1)?.id).toBe(added?.id);
    expect(service.sections().at(-1)?.type).toBe('carousel');
    expect(service.openId()).toBe(added?.id);
    expect(preferences.hasChanges()).toBe(true);
  });

  it('mueve, duplica, oculta y elimina secciones', async () => {
    const service = await start({
      version: 'v0',
      preferences: {
        storeDesign: { sections: ['a', 'b', 'c'].map((id) => createSection('text', id)) },
      },
    });
    service.reorder(['c', 'a', 'b']);
    expect(ids(service)).toEqual(['c', 'a', 'b']);
    const copy = service.duplicate('a');
    expect(ids(service)).toEqual(['c', 'a', copy?.id, 'b']);
    service.toggleVisible('b');
    expect(service.sections().find((section) => section.id === 'b')?.visible).toBe(false);
    service.remove('c');
    expect(ids(service)).toEqual(['a', copy?.id, 'b']);
  });

  it('tiene como mucho una cabecera, siempre primera: al añadirla otra vez la abre, y no se duplica ni se mueve', async () => {
    const service = await start({
      version: 'v0',
      preferences: { storeDesign: { sections: [createSection('text', 'a')] } },
    });
    const header = service.add('header');
    expect(ids(service)).toEqual([header?.id, 'a', 'chat']);
    service.openId.set(null);
    expect(service.add('header')?.id).toBe(header?.id);
    expect(service.openId()).toBe(header?.id);
    expect(service.duplicate(String(header?.id))?.id).toBe(header?.id);
    service.reorder(['a', String(header?.id)]);
    expect(ids(service)).toEqual([header?.id, 'a', 'chat']);
  });

  it('no añade ni duplica nada en el límite, en lugar de descartar la última sección', async () => {
    const sections = Array.from({ length: MAX_SECTIONS }, (_, index) =>
      createSection('text', `s${index}`),
    );
    const service = await start({ version: 'v0', preferences: { storeDesign: { sections } } });
    const before = ids(service);
    expect(service.isFull()).toBe(true);
    expect(service.add('header')).toBeUndefined();
    expect(service.duplicate('s0')).toBeUndefined();
    expect(ids(service)).toEqual(before);
  });

  it('ignora un orden que no tiene las mismas secciones', async () => {
    const service = await start({
      version: 'v0',
      preferences: { storeDesign: { sections: ['a', 'b'].map((id) => createSection('text', id)) } },
    });
    service.reorder(['b']);
    expect(ids(service)).toEqual(['a', 'b']);
  });

  it('actualiza un ajuste de una sección y lo mantiene válido', async () => {
    const service = await start({
      version: 'v0',
      preferences: { storeDesign: { sections: [createSection('catalog', 'a')] } },
    });
    service.update('a', { heading: 'Nuevos', limit: 500 });
    expect(service.sections()[0]?.settings).toMatchObject({ heading: 'Nuevos', limit: 24 });
  });

  it('guarda las secciones con las preferencias de diseño y las restablece a ninguna', async () => {
    const service = await start();
    service.add('text');
    await preferences.save();
    expect(store.saves[0]).toMatchObject({
      storeDesign: { version: 1, sections: [{ type: 'text' }] },
    });
    expect(preferences.hasChanges()).toBe(false);
    await preferences.reset();
    expect(service.sections()).toEqual([]);
  });

  it('dice que no queda nada por guardar cuando ya se guardó', async () => {
    const service = await start();
    expect(preferences.hasChanges()).toBe(false);
    service.add('text');
    expect(preferences.hasChanges()).toBe(true);
    await preferences.save();
    expect(preferences.hasChanges()).toBe(false);
  });

  it('conserva los colores de la tienda y de una sección, los guarda y los restablece', async () => {
    const service = await start({
      version: 'v0',
      preferences: {
        storeDesign: { sections: [createSection('text', 'a'), createSection('text', 'b')] },
      },
    });
    service.setPartColor('light', 'background', 'surface:slate');
    service.setPartColor('dark', 'primary', 'primary:blue');
    service.setTheme({ defaultMode: 'dark', visitorSwitch: false });
    service.setSectionColor('a', 'background', 'surface:zinc');
    service.setSectionColor('a', 'text', 'surface:slate');
    service.setSectionColor('a', 'text', undefined);
    service.toggleVisible('b');
    expect(service.theme()).toEqual({
      defaultMode: 'dark',
      visitorSwitch: false,
      light: { background: 'surface:slate' },
      dark: { primary: 'primary:blue' },
    });
    expect(service.sections().map((section) => section.colors)).toEqual([
      { background: 'surface:zinc' },
      undefined,
    ]);
    await preferences.save();
    expect(store.saves[0]).toMatchObject({
      storeDesign: {
        theme: { defaultMode: 'dark', visitorSwitch: false },
        sections: [{ colors: { background: 'surface:zinc' } }, {}],
      },
    });
    service.setSectionColor('a', 'background', undefined);
    service.setPartColor('light', 'background', undefined);
    expect(service.sections()[0]?.colors).toBeUndefined();
    expect(service.theme().light).toEqual({});
    await preferences.reset('store-appearance');
    expect(service.theme()).toEqual({
      defaultMode: 'system',
      visitorSwitch: true,
      light: {},
      dark: {},
    });
  });

  it('conserva el tamaño elegido para un rol de una sección, y lo guarda', async () => {
    const service = await start({
      version: 'v0',
      preferences: { storeDesign: { sections: [createSection('header', 'h')] } },
    });
    service.setSectionSize('h', 'links', 'body-2');
    service.setSectionSize('h', 'buttons', 'large');
    service.setSectionSize('h', 'heading', 'tittle-1');
    expect(service.sections()[0]?.sizes).toEqual({ links: 'body-2', buttons: 'large' });
    await preferences.save();
    expect(store.saves[0]).toMatchObject({
      storeDesign: { sections: [{ sizes: { links: 'body-2', buttons: 'large' } }, { type: 'chat' }] },
    });
  });

  it('guarda el tamaño de móvil aparte del de escritorio, y automático lo quita', async () => {
    const service = await start({
      version: 'v0',
      preferences: { storeDesign: { sections: [createSection('header', 'h')] } },
    });
    service.setSectionSize('h', 'links', 'body-2');
    service.setSectionSize('h', 'links', 'caption-2', 'mobile');
    service.setSectionSize('h', 'brand', 'body-2', 'mobile');
    expect(service.sections()[0]?.sizes).toEqual({ links: 'body-2' });
    expect(service.sections()[0]?.mobileSizes).toEqual({ links: 'caption-2', brand: 'body-2' });
    service.setSectionSize('h', 'links', '', 'mobile');
    service.setSectionSize('h', 'brand', '', 'mobile');
    expect(service.sections()[0]?.mobileSizes).toBeUndefined();
  });

  it('guarda con el diseño el encuadre de imagen aparte para escritorio y móvil', async () => {
    const section = createSection('image-banner', 'hero');
    const service = await start({
      version: 'v0',
      preferences: { storeDesign: { sections: [section] } },
    });
    const image = String(service.sections()[0]?.settings['imageUrl']);
    service.setImageFocus('hero', image, 'desktop', { x: 20, y: 70 });
    service.setImageFocus('hero', image, 'mobile', { x: 80, y: 30 });
    await preferences.save();
    expect(store.saves[0]).toMatchObject({
      storeDesign: {
        sections: [
          { framing: { [image]: { desktop: { x: 20, y: 70 }, mobile: { x: 80, y: 30 } } } },
        ],
      },
    });
  });

  it('muestra el modo con el que abre la tienda hasta que se mira otro', async () => {
    const service = await start();
    service.setTheme({ defaultMode: 'dark' });
    expect(service.look().mode).toBe('dark');
    service.showMode('light');
    expect(service.look().mode).toBe('light');
    // La vista previa cambia en un fotograma: las transiciones de color quedan en 0 s mientras tanto.
    expect(document.documentElement.classList.contains('theme-switching')).toBe(true);
    expect(service.theme().defaultMode).toBe('dark');
    service.setTheme({ defaultMode: 'light' });
    expect(service.look().mode).toBe('light');
    service.showMode('dark');
    service.setTheme({ defaultMode: 'dark' });
    expect(service.look().mode).toBe('dark');
  });

  it('muestra el modo de este navegador mientras la tienda sigue al sistema', async () => {
    const dark = vi
      .spyOn(window, 'matchMedia')
      .mockReturnValue({
        matches: true,
        addEventListener: vi.fn(),
        removeEventListener: vi.fn(),
      } as unknown as MediaQueryList);
    const service = await start();
    expect(service.theme().defaultMode).toBe('system');
    expect(service.look().mode).toBe('dark');
    service.setTheme({ defaultMode: 'light' });
    expect(service.look().mode).toBe('light');
    service.showMode('light');
    service.setTheme({ defaultMode: 'system' });
    expect(service.look().mode).toBe('dark');
    dark.mockRestore();
  });

  describe('una foto que aún no está en un almacenamiento', () => {
    const slide = (imageUrl: string, heading: string) => ({ imageUrl, mobileImageUrl: '', heading, body: '' });
    const savedSettings = (save: number, section: number): Record<string, unknown> | undefined =>
      (
        store.saves[save] as unknown as {
          storeDesign: { sections: { settings: Record<string, unknown> }[] };
        }
      ).storeDesign.sections[section]?.settings;
    const banner = {
      ...createSection('image-banner', 'a'),
      settings: { imageUrl: 'https://cdn.test/a.webp' },
    };

    it('conserva el encuadre guardado cuando un reemplazo temporal no se puede persistir', async () => {
      const original = {
        ...banner,
        framing: { 'https://cdn.test/a.webp': { desktop: { x: 20, y: 80 } } },
      };
      const service = await start({
        version: 'v0',
        preferences: { storeDesign: { sections: [original] } },
      });
      service.update('a', { imageUrl: 'blob:http://localhost/temporary' });
      service.setImageFocus('a', 'blob:http://localhost/temporary', 'desktop', { x: 75, y: 25 });
      await preferences.save();
      expect(store.saves[0]).toMatchObject({
        storeDesign: {
          sections: [
            {
              settings: { imageUrl: 'https://cdn.test/a.webp' },
              framing: { 'https://cdn.test/a.webp': { desktop: { x: 20, y: 80 } } },
            },
          ],
        },
      });
    });

    it('se muestra, pero se guarda la imagen que reemplazó, por muchas veces que cambie', async () => {
      const service = await start({
        version: 'v0',
        preferences: { storeDesign: { sections: [banner] } },
      });
      service.update('a', { imageUrl: 'blob:http://localhost/1' });
      await preferences.save();
      expect(service.sections()[0]?.settings['imageUrl']).toBe('blob:http://localhost/1');
      expect(preferences.hasChanges()).toBe(false);
      service.update('a', { imageUrl: 'blob:http://localhost/2' });
      await preferences.save();
      expect([0, 1].map((save) => savedSettings(save, 0)?.['imageUrl'])).toEqual([
        'https://cdn.test/a.webp',
        'https://cdn.test/a.webp',
      ]);
    });

    it('conserva la imagen de su propio elemento cuando se reordena la lista', async () => {
      const carousel = {
        ...createSection('carousel', 'b'),
        settings: { slides: [slide('/uno.webp', 'Uno'), slide('/dos.webp', 'Dos')] },
      };
      const service = await start({
        version: 'v0',
        preferences: { storeDesign: { sections: [carousel] } },
      });
      service.update('b', {
        slides: [slide('blob:http://localhost/1', 'Uno'), slide('/dos.webp', 'Dos')],
      });
      service.update('b', {
        slides: [slide('/dos.webp', 'Dos'), slide('blob:http://localhost/1', 'Uno')],
      });
      await preferences.save();
      expect(savedSettings(0, 0)?.['slides']).toEqual([
        slide('/dos.webp', 'Dos'),
        slide('/uno.webp', 'Uno'),
      ]);
    });

    it('no deja imagen donde no la había, y quitarla quita también la anterior', async () => {
      const service = await start({
        version: 'v0',
        preferences: { storeDesign: { sections: [createSection('header', 'h'), banner] } },
      });
      service.update('h', { logoUrl: 'blob:http://localhost/logo' });
      service.update('a', { imageUrl: 'blob:http://localhost/1' });
      service.update('a', { imageUrl: '' });
      await preferences.save();
      expect(savedSettings(0, 0)?.['logoUrl']).toBe('');
      expect(savedSettings(0, 1)?.['imageUrl']).toBe('');
    });
  });
});
