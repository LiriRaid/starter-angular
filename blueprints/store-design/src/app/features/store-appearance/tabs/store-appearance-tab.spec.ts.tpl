import { signal } from '@angular/core';
import { TestBed, type ComponentFixture } from '@angular/core/testing';
import { DesignPreferencesService } from '@core/design-preferences/design-preferences.service';
import {
  DESIGN_PREFERENCES_STORE,
  type DesignPreferencesDocument,
  type DesignPreferencesStore,
} from '@core/design-preferences/design-preferences.store';
import { SECTION_GROUPS, SECTION_TYPES, createSection } from '@shared/store-design/store-design';
import { StoreDesignService } from '@shared/store-design/store-design.service';
import { MIN_PANE_HEIGHT, StoreAppearanceTab, remainingHeight } from './store-appearance-tab';

class FakeStore implements DesignPreferencesStore {
  readonly canSave = signal(true);
  document: DesignPreferencesDocument | null = null;
  load = vi.fn(async () => this.document);
  save = vi.fn(async (preferences: unknown) => ({ version: 'v1', preferences }));
}

/** Un `DragEvent` sobre una tarjeta de 300×100 en (0, 0). */
const dragEvent = (clientY: number): DragEvent =>
  ({
    clientX: 10,
    clientY,
    preventDefault: vi.fn(),
    dataTransfer: null,
    currentTarget: { getBoundingClientRect: () => ({ left: 0, top: 0, width: 300, height: 100 }) },
  }) as unknown as DragEvent;

/** Dibujar todas las secciones es lento en un equipo cargado: los 5 s por defecto no bastan. */
const SLOW_RENDER_MS = 20_000;

describe('StoreAppearanceTab', () => {
  let fixture: ComponentFixture<StoreAppearanceTab>;
  let design: StoreDesignService;

  const element = (): HTMLElement => fixture.nativeElement as HTMLElement;
  const cards = (): HTMLElement[] =>
    Array.from(element().querySelectorAll<HTMLElement>('[data-section-id]'));
  const button = (label: string, scope: ParentNode = element()): HTMLButtonElement | undefined =>
    Array.from(scope.querySelectorAll<HTMLButtonElement>('button')).find(
      (candidate) =>
        candidate.getAttribute('aria-label') === label || candidate.textContent?.trim() === label,
    );

  const render = async (
    sections = ['a', 'b', 'c'].map((id) => createSection('text', id)),
  ): Promise<void> => {
    const store = new FakeStore();
    store.document = { version: 'v0', preferences: { storeDesign: { sections } } };
    await TestBed.configureTestingModule({
      imports: [StoreAppearanceTab],
      providers: [{ provide: DESIGN_PREFERENCES_STORE, useValue: store }],
    }).compileComponents();
    await TestBed.inject(DesignPreferencesService).initialize();
    design = TestBed.inject(StoreDesignService);
    fixture = TestBed.createComponent(StoreAppearanceTab);
    await fixture.whenStable();
  };

  it('muestra un estado vacío con la forma de añadir la primera sección', async () => {
    await render([]);
    expect(element().textContent).toContain('La portada aún no tiene secciones');
    expect(button('Agregar la primera')).toBeDefined();
    expect(button('Agregar sección')).toBeUndefined();
  });

  it('ofrece añadir otra sección, con el mismo botón, cuando ya hay una', async () => {
    await render();
    expect(button('Agregar la primera')).toBeUndefined();
    const classes = button('Agregar sección')?.classList;
    expect(['sa-btn-outlined', 'sa-btn-small'].every((name) => classes?.contains(name))).toBe(true);
  });

  it('crea y edita una página con dos botones de icono junto a la lista de páginas', async () => {
    await render();
    for (const label of ['Nueva página', 'Editar página']) {
      const action = button(label);
      expect(action?.textContent?.trim()).toBe('');
      expect(action?.classList.contains('sa-btn-medium')).toBe(true);
      expect(action?.closest('[data-page-toolbar]')?.querySelector('sa-select')).not.toBeNull();
    }
  });

  it('lista todas las secciones en orden, cada una con su asa de arrastre y su flecha', async () => {
    await render();
    expect(cards().map((card) => card.dataset['sectionId'])).toEqual(['a', 'b', 'c']);
    for (const card of cards()) {
      expect(card.querySelector('.store-section-grip')).not.toBeNull();
      expect(card.querySelector('.store-section-card')?.contains(card.querySelector('.store-section-grip'))).toBe(true);
      expect(card.classList.contains('pl-7')).toBe(false);
      expect(card.querySelector('[aria-expanded]')).not.toBeNull();
    }
  });

  const openCatalog = async (): Promise<(id: string) => HTMLButtonElement> => {
    fixture.componentInstance.openCatalog();
    await fixture.whenStable();
    return (id) =>
      document.querySelector<HTMLButtonElement>(`[data-section-type="${id}"]`) as HTMLButtonElement;
  };
  const catalogPreview = (): HTMLElement =>
    document.querySelector<HTMLElement>('[data-catalog-preview]') as HTMLElement;

  it('elige un tipo con un clic, que lo marca, y lo añade con el botón del catálogo', async () => {
    await render([]);
    const option = await openCatalog();
    expect(
      Array.from(document.querySelectorAll<HTMLElement>('[data-section-type]')).map(
        (element) => element.dataset['sectionType'],
      ),
    ).toEqual(SECTION_TYPES.map((type) => type.id));
    expect(button('Agregar', catalogPreview())?.disabled).toBe(true);

    option('text').click();
    option('carousel').click();
    await fixture.whenStable();
    expect(design.sections()).toHaveLength(0);
    expect(option('carousel').getAttribute('aria-pressed')).toBe('true');
    expect(
      Array.from(document.querySelectorAll('[data-selected-check]')).map(
        (check) => check.closest<HTMLElement>('[data-section-type]')?.dataset['sectionType'],
      ),
    ).toEqual(['carousel']);

    button('Agregar', catalogPreview())?.click();
    await fixture.whenStable();
    expect(design.sections().map((section) => section.type)).toEqual(['carousel']);
    expect(fixture.componentInstance.catalogOpen()).toBe(false);
  });

  it('empieza sin nada elegido cada vez que se abre el catálogo', async () => {
    await render([]);
    const option = await openCatalog();
    option('carousel').click();
    fixture.componentInstance.catalogOpen.set(false);
    await openCatalog();
    expect(fixture.componentInstance.selected()).toBeNull();
  });

  it('ofrece la cabecera una sola vez, y deja su tarjeta primera, sin asa ni copia', async () => {
    await render();
    const option = await openCatalog();
    option('header').click();
    await fixture.whenStable();
    expect(catalogPreview().querySelectorAll('[data-store-section]').length).toBeGreaterThan(1);
    button('Agregar', catalogPreview())?.click();
    await fixture.whenStable();

    const card = cards()[0] as HTMLElement;
    expect(design.sections()[0]?.type).toBe('header');
    expect(card.querySelector('.store-section-grip')).toBeNull();
    expect(button('Duplicar sección', card)).toBeUndefined();
    expect(card.textContent).toContain('Siempre arriba');

    expect((await openCatalog())('header').disabled).toBe(true);
  });

  it('dibuja la cabecera de la tienda con lo que dice su sección', async () => {
    const header = createSection('header', 'h');
    await render([
      {
        ...header,
        settings: {
          ...header.settings,
          brand: 'Cuero y Sal',
          mode: 'fixed',
          showAccount: false,
          links: [
            { label: 'Bolsos', href: '/bolsos' },
            { label: '', href: '/x' },
          ],
        },
      },
    ]);
    const drawn = element().querySelector('[data-store-section="h"] sa-site-header') as HTMLElement;
    expect(drawn.querySelector('.sa-site-header-brand')?.textContent?.trim()).toBe('Cuero y Sal');
    expect(drawn.querySelector('.sa-site-header-pill')).toBeNull();
    expect(
      Array.from(drawn.querySelectorAll('.sa-site-header-nav a')).map((link) =>
        link.textContent?.trim(),
      ),
    ).toEqual(['Bolsos']);
    expect(button('Buscar', drawn)).toBeDefined();
    expect(button('Tu cuenta', drawn)).toBeUndefined();
  });

  describe('los colores de la tienda', () => {
    const openPanel = async (name: string): Promise<void> => {
      (
        Array.from(element().querySelectorAll('[role="tab"]')).find(
          (tab) => tab.textContent?.trim() === name,
        ) as HTMLButtonElement
      ).click();
      await fixture.whenStable();
    };
    const variable = (selector: string, name: string): string =>
      (element().querySelector(selector) as HTMLElement).style.getPropertyValue(name);

    // jsdom no tiene `scrollTo` en los elementos, y las pestañas lo usan para dejar la elegida a la vista.
    beforeEach(() => (Element.prototype.scrollTo ??= () => undefined));

    it('se editan en su propio panel, para claro y para oscuro, y se ven al momento', async () => {
      await render([createSection('text', 'a')]);
      await openPanel('Colores');
      expect(cards()).toHaveLength(0);
      design.setPartColor('light', 'background', 'surface:slate');
      design.setPartColor('dark', 'background', 'surface:zinc');
      await fixture.whenStable();
      expect(variable('.store-page', '--store-bg')).toBe('#f8fafc');
      await openPanel('Oscuro');
      expect(variable('.store-page', '--store-bg')).toBe('#09090b');
    });

    it('pinta una sección de borde a borde con su propio color, y las demás siguen sobre la página', async () => {
      await render([createSection('text', 'a'), createSection('text', 'b')]);
      design.setSectionColor('a', 'background', 'surface:slate');
      await fixture.whenStable();
      expect(variable('[data-store-section="a"]', '--store-bg')).toBe('#f1f5f9');
      expect(element().querySelector('[data-store-section="a"]')?.classList).toContain('is-filled');
      expect(element().querySelector('[data-store-section="b"]')?.classList).not.toContain(
        'is-filled',
      );
    });

    it('da al visitante el botón del modo salvo que la tienda lo apague', async () => {
      await render([createSection('header', 'h')]);
      const header = element().querySelector('[data-store-section="h"]') as HTMLElement;
      button('Modo oscuro', header)?.click();
      await fixture.whenStable();
      expect(design.mode()).toBe('dark');
      expect(button('Modo claro', header)).toBeDefined();
      design.setTheme({ visitorSwitch: false });
      await fixture.whenStable();
      expect(button('Modo claro', header)).toBeUndefined();
    });
  });

  it('mueve la fila de productos con una flecha a cada lado', async () => {
    await render([createSection('product-carousel', 'p')]);
    const row = element().querySelector('[data-store-section="p"]') as HTMLElement;
    expect(button('Productos anteriores', row)).toBeDefined();
    expect(button('Productos siguientes', row)).toBeDefined();
  });

  it('agrupa el catálogo por clase de sección, cada grupo con sus tipos debajo', async () => {
    await render([]);
    fixture.componentInstance.catalogOpen.set(true);
    await fixture.whenStable();
    const groups = Array.from(document.querySelectorAll<HTMLElement>('[data-section-group]'));
    expect(groups.map((group) => group.dataset['sectionGroup'])).toEqual(
      SECTION_GROUPS.map((group) => group.id),
    );
    const textGroup = groups.find(
      (group) => group.dataset['sectionGroup'] === 'text',
    ) as HTMLElement;
    expect(textGroup.querySelector('h3')?.textContent?.trim()).toBe('Texto');
    expect(
      Array.from(textGroup.querySelectorAll<HTMLElement>('[data-section-type]')).map(
        (option) => option.dataset['sectionType'],
      ),
    ).toEqual(['text', 'multicolumn', 'timeline', 'benefits', 'faq']);
  });

  it('ofrece el espacio de arriba y de abajo solo en una sección de ancho completo', async () => {
    await render([createSection('text', 'a')]);
    design.toggleOpen('a');
    await fixture.whenStable();
    const labels = (): string => cards()[0]!.textContent ?? '';
    expect(labels()).not.toContain('Separación arriba');
    design.update('a', { width: 'full' });
    await fixture.whenStable();
    expect(labels()).toContain('Separación arriba');
    expect(labels()).toContain('Separación abajo');
  });

  it('nombra en corto el botón de una lista, y dice cuál es a un lector de pantalla', async () => {
    await render([createSection('footer', 'f')]);
    design.toggleOpen('f');
    await fixture.whenStable();
    const buttons = Array.from(cards()[0]!.querySelectorAll('button')).filter((candidate) => candidate.textContent?.trim() === 'Editar enlaces');
    expect(buttons.map((candidate) => candidate.getAttribute('aria-label'))).toEqual([
      'Editar enlaces de la 1.ª columna',
      'Editar enlaces de la 2.ª columna',
      'Editar enlaces de la 3.ª columna',
    ]);
  });

  it('deja última la tarjeta del pie, sin asa ni copia', async () => {
    await render([createSection('footer', 'f'), createSection('text', 'a')]);
    expect(cards().map((card) => card.dataset['sectionId'])).toEqual(['a', 'f', 'chat']);
    const footer = cards()[1]!;
    expect(footer.textContent).toContain('Siempre abajo');
    expect(footer.querySelector('.store-section-grip')).toBeNull();
    expect(button('Duplicar sección', footer)).toBeUndefined();
  });

  it('muestra la vista previa real de la opción señalada, y vuelve a la elegida', async () => {
    await render([]);
    const option = await openCatalog();
    option('footer').click();
    option('timeline').dispatchEvent(new Event('mouseenter'));
    await fixture.whenStable();
    expect(catalogPreview().querySelector('sa-timeline')).not.toBeNull();
    expect(catalogPreview().textContent).toContain('Nuestra historia');

    document.querySelector('.store-catalog-list')?.dispatchEvent(new Event('mouseleave'));
    await fixture.whenStable();
    expect(catalogPreview().textContent).toContain('Suscríbete a nuestro boletín');

    option('carousel').dispatchEvent(new Event('focus'));
    await fixture.whenStable();
    expect(catalogPreview().querySelector('sa-carousel')).not.toBeNull();
    expect(design.sections()).toHaveLength(0);
  });

  it('mueve una sección un puesto con las flechas sobre su asa', async () => {
    await render();
    const grip = cards()[0]?.querySelector('.store-section-grip') as HTMLButtonElement;
    grip.dispatchEvent(new KeyboardEvent('keydown', { key: 'ArrowDown', bubbles: true }));
    await fixture.whenStable();
    expect(design.sections().map((section) => section.id)).toEqual(['b', 'a', 'c']);
    grip.dispatchEvent(new KeyboardEvent('keydown', { key: 'ArrowUp', bubbles: true }));
    await fixture.whenStable();
    expect(design.sections().map((section) => section.id)).toEqual(['a', 'b', 'c']);
  });

  it('dibuja cada tipo de sección en la vista previa de la tienda', async () => {
    await render(SECTION_TYPES.map((type, index) => createSection(type.id, `s${index}`)));
    for (const [index, type] of SECTION_TYPES.entries()) {
      // El chat flota: no es un bloque de la página.
      if (type.id === 'chat') continue;
      const drawn = element().querySelector<HTMLElement>(`[data-store-section="s${index}"]`);
      expect(drawn?.children.length, type.id).toBeGreaterThan(0);
    }
  }, SLOW_RENDER_MS);

  it('expande y contrae una tarjeta con su flecha, una cada vez', async () => {
    await render();
    const grid = (index: number) =>
      cards()[index]?.querySelector('.sa-collapse-grid') as HTMLElement;
    expect(grid(0).classList.contains('is-collapsed')).toBe(true);
    expect(grid(0).hasAttribute('inert')).toBe(true);

    (
      cards()[0]?.querySelector(
        '[aria-expanded] button, button[aria-expanded]',
      ) as HTMLButtonElement
    ).click();
    await fixture.whenStable();
    expect(grid(0).classList.contains('is-collapsed')).toBe(false);

    (
      cards()[1]?.querySelector(
        '[aria-expanded] button, button[aria-expanded]',
      ) as HTMLButtonElement
    ).click();
    await fixture.whenStable();
    expect(grid(0).classList.contains('is-collapsed')).toBe(true);
    expect(grid(1).classList.contains('is-collapsed')).toBe(false);
  });

  it('reordena las secciones arrastrando una tarjeta por su asa', async () => {
    await render();
    const tab = fixture.componentInstance;
    tab.drag.armHandle('a');
    await fixture.whenStable();
    expect(cards()[0]?.getAttribute('draggable')).toBe('true');
    expect(cards()[1]?.getAttribute('draggable')).toBe('false');

    tab.onDragStart('a', dragEvent(0));
    await fixture.whenStable();
    expect(cards()[0]?.classList.contains('is-dragging')).toBe(true);

    tab.drag.onDragOver('c', dragEvent(80));
    await fixture.whenStable();
    expect(cards()[2]?.querySelector('.store-section-drop-line--after')).not.toBeNull();

    tab.onDrop('c', dragEvent(80));
    tab.drag.onDragEnd();
    await fixture.whenStable();
    expect(design.sections().map((section) => section.id)).toEqual(['b', 'c', 'a']);
    expect(cards().map((card) => card.dataset['sectionId'])).toEqual(['b', 'c', 'a']);
  });

  it('arrastra una sola tarjeta: el fantasma es una copia de la tarjeta arrastrada, no de la lista que la rodea', async () => {
    await render();
    const setDragImage = vi.fn();
    const slot = cards()[1] as HTMLElement;
    fixture.componentInstance.onDragStart('b', {
      clientX: 0,
      clientY: 0,
      currentTarget: slot,
      dataTransfer: { setData: vi.fn(), setDragImage },
    } as unknown as DragEvent);

    const ghost = setDragImage.mock.calls[0]?.[0] as HTMLElement;
    expect(ghost.tagName).toBe('ARTICLE');
    expect(ghost.querySelectorAll('h3')).toHaveLength(1);
    expect(ghost.textContent).toContain(fixture.componentInstance.summary(design.sections()[1]!));
    expect(ghost.querySelector('[data-section-id]')).toBeNull();
  });

  it('activa y desactiva una sección con el interruptor de su tarjeta', async () => {
    await render();
    const toggle = (): HTMLButtonElement =>
      cards()[0]?.querySelector('sa-toggle button') as HTMLButtonElement;
    expect(toggle().getAttribute('aria-checked')).toBe('true');
    expect(toggle().getAttribute('aria-label')).toContain('Hecho para durar');
    expect(
      cards()[0]?.querySelector('.store-section-actions')?.previousElementSibling?.tagName,
    ).toBe('SA-TOGGLE');

    toggle().click();
    await fixture.whenStable();
    expect(design.sections()[0]?.visible).toBe(false);
    expect(toggle().getAttribute('aria-checked')).toBe('false');
    expect(cards()[0]?.textContent).toContain('Oculta');

    toggle().click();
    await fixture.whenStable();
    expect(design.sections()[0]?.visible).toBe(true);
  });

  it('duplica y elimina una sección desde su tarjeta', async () => {
    await render();

    button('Duplicar sección', cards()[1])?.click();
    await fixture.whenStable();
    expect(design.sections()).toHaveLength(4);

    button('Eliminar sección', cards()[0])?.click();
    await fixture.whenStable();
    expect(design.sections().map((section) => section.id)).not.toContain('a');
  });

  it('dibuja en la vista previa de la tienda las secciones visibles, en orden, y sigue cada cambio', async () => {
    await render([
      createSection('text', 'a'),
      createSection('gallery', 'b'),
      createSection('catalog', 'c'),
    ]);
    const previewed = () =>
      Array.from(element().querySelectorAll<HTMLElement>('[data-store-section]')).map(
        (node) => node.dataset['storeSection'],
      );
    expect(previewed()).toEqual(['a', 'b', 'c']);

    design.toggleVisible('b');
    design.update('a', { heading: 'Rebajas de invierno' });
    await fixture.whenStable();
    expect(previewed()).toEqual(['a', 'c']);
    expect(element().querySelector('[data-store-section="a"]')?.textContent).toContain(
      'Rebajas de invierno',
    );
  });

  it('selecciona la página pulsada en la vista previa y muestra solo sus bloques sin cambiar la URL de administración', async () => {
    await render([createSection('header', 'header'), createSection('text', 'intro')]);
    const before = window.location.href;
    const link = element().querySelector<HTMLAnchorElement>('.store-preview-frame .sa-site-header-nav a[href="/store"]');
    expect(link).not.toBeNull();
    link?.dispatchEvent(new MouseEvent('click', { bubbles: true, cancelable: true }));
    await fixture.whenStable();
    expect(design.activePageId()).toBe('store');
    expect(cards().map((card) => card.dataset['sectionId'])).toEqual(['header', 'chat']);
    expect(window.location.href).toBe(before);
    fixture.componentInstance.add('catalog');
    expect(design.pageSections().some((section) => section.type === 'catalog')).toBe(true);
    design.selectPage('home');
    expect(design.pageSections().some((section) => section.type === 'catalog')).toBe(false);
  });

  it('da al marco del desplazamiento el mismo fondo y esquema de color que la vista previa en ambos modos', async () => {
    await render();
    const frame = element().querySelector('.store-preview-frame') as HTMLElement;
    design.showMode('light');
    await fixture.whenStable();
    expect(frame.style.backgroundColor).toBe('rgb(251, 250, 248)');
    expect(frame.style.colorScheme).toBe('light');
    expect(frame.style.getPropertyValue('--app-scrollbar-thumb')).toBe('#1f1d1a');
    design.showMode('dark');
    await fixture.whenStable();
    expect(frame.style.backgroundColor).toBe('rgb(22, 20, 18)');
    expect(frame.style.colorScheme).toBe('dark');
    expect(frame.style.getPropertyValue('--app-scrollbar-thumb')).toBe('#f5f1ea');
  });

  it('alterna la vista previa entre escritorio y móvil', async () => {
    await render();
    const frame = () => element().querySelector('.store-preview-frame') as HTMLElement;
    expect(frame().classList.contains('is-mobile')).toBe(false);
    button('Móvil')?.click();
    await fixture.whenStable();
    expect(frame().classList.contains('is-mobile')).toBe(true);
  });

  it('separa las dos columnas con un divisor vertical y da a ambas el alto que queda en la ventana', async () => {
    await render();
    expect(element().querySelector('sa-divider[aria-orientation="vertical"]')).not.toBeNull();
    fixture.componentInstance.paneHeight.set(540);
    await fixture.whenStable();
    expect(
      (element().querySelector('.store-appearance') as HTMLElement).style.getPropertyValue(
        '--store-pane-height',
      ),
    ).toBe('540px');
    expect(element().querySelectorAll('.store-pane-scroll')).toHaveLength(2);
  });

  describe('remainingHeight', () => {
    it('es lo que queda del desplazamiento una vez colocado el contenido de encima y de debajo de la pestaña', () => {
      expect(remainingHeight({ viewport: 690, top: 270, below: 90 })).toBe(330);
    });

    it('nunca baja del mínimo, así una ventana baja desplaza la página en lugar de aplastar las columnas', () => {
      expect(remainingHeight({ viewport: 400, top: 270, below: 90 })).toBe(MIN_PANE_HEIGHT);
    });
  });
});
