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

  it('shows an empty state with the way to add the first section', async () => {
    await render([]);
    expect(element().textContent).toContain('La portada aún no tiene secciones');
    expect(button('Agregar la primera')).toBeDefined();
    expect(button('Agregar sección')).toBeUndefined();
  });

  it('offers to add another section, with the same button, once there is one', async () => {
    await render();
    expect(button('Agregar la primera')).toBeUndefined();
    const classes = button('Agregar sección')?.classList;
    expect(['sa-btn-outlined', 'sa-btn-small'].every((name) => classes?.contains(name))).toBe(true);
  });

  it('creates and edits a page with two icon buttons beside the page list', async () => {
    await render();
    for (const label of ['Nueva página', 'Editar página']) {
      const action = button(label);
      expect(action?.textContent?.trim()).toBe('');
      expect(action?.classList.contains('sa-btn-medium')).toBe(true);
      expect(action?.closest('[data-page-toolbar]')?.querySelector('sa-select')).not.toBeNull();
    }
  });

  it('lists every section in order, each with its drag handle and its chevron', async () => {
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

  it('chooses a type with a click, which marks it, and adds it with the button of the catalog', async () => {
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

  it('starts with nothing chosen every time the catalog opens', async () => {
    await render([]);
    const option = await openCatalog();
    option('carousel').click();
    fixture.componentInstance.catalogOpen.set(false);
    await openCatalog();
    expect(fixture.componentInstance.selected()).toBeNull();
  });

  it('offers the header once, and keeps its card first, with no handle nor copy', async () => {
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

  it('draws the header of the store with what its section says', async () => {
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

  describe('the colours of the store', () => {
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

    it('are edited in their own panel, for light and for dark, and are seen at once', async () => {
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

    it('paints a section from edge to edge with its own colour, and the others stay on the page', async () => {
      await render([createSection('text', 'a'), createSection('text', 'b')]);
      design.setSectionColor('a', 'background', 'surface:slate');
      await fixture.whenStable();
      expect(variable('[data-store-section="a"]', '--store-bg')).toBe('#f1f5f9');
      expect(element().querySelector('[data-store-section="a"]')?.classList).toContain('is-filled');
      expect(element().querySelector('[data-store-section="b"]')?.classList).not.toContain(
        'is-filled',
      );
    });

    it('gives the visitor the button of the mode unless the store turns it off', async () => {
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

  it('moves the row of products with an arrow at each side', async () => {
    await render([createSection('product-carousel', 'p')]);
    const row = element().querySelector('[data-store-section="p"]') as HTMLElement;
    expect(button('Productos anteriores', row)).toBeDefined();
    expect(button('Productos siguientes', row)).toBeDefined();
  });

  it('groups the catalog by kind of section, each group with its types under it', async () => {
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

  it('offers the space above and below only to a full width section', async () => {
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

  it('names the button of a list shortly, and says which one to a screen reader', async () => {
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

  it('keeps the card of the footer last, with no handle nor copy', async () => {
    await render([createSection('footer', 'f'), createSection('text', 'a')]);
    expect(cards().map((card) => card.dataset['sectionId'])).toEqual(['a', 'f', 'chat']);
    const footer = cards()[1]!;
    expect(footer.textContent).toContain('Siempre abajo');
    expect(footer.querySelector('.store-section-grip')).toBeNull();
    expect(button('Duplicar sección', footer)).toBeUndefined();
  });

  it('shows the real preview of the option that is pointed at, and goes back to the chosen one', async () => {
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

  it('moves a section one place with the arrow keys on its handle', async () => {
    await render();
    const grip = cards()[0]?.querySelector('.store-section-grip') as HTMLButtonElement;
    grip.dispatchEvent(new KeyboardEvent('keydown', { key: 'ArrowDown', bubbles: true }));
    await fixture.whenStable();
    expect(design.sections().map((section) => section.id)).toEqual(['b', 'a', 'c']);
    grip.dispatchEvent(new KeyboardEvent('keydown', { key: 'ArrowUp', bubbles: true }));
    await fixture.whenStable();
    expect(design.sections().map((section) => section.id)).toEqual(['a', 'b', 'c']);
  });

  it('draws every type of section in the preview of the store', async () => {
    await render(SECTION_TYPES.map((type, index) => createSection(type.id, `s${index}`)));
    for (const [index, type] of SECTION_TYPES.entries()) {
      // El chat flota: no es un bloque de la página.
      if (type.id === 'chat') continue;
      const drawn = element().querySelector<HTMLElement>(`[data-store-section="s${index}"]`);
      expect(drawn?.children.length, type.id).toBeGreaterThan(0);
    }
  });

  it('expands and collapses a card with its chevron, one at a time', async () => {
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

  it('reorders the sections by dragging a card by its handle', async () => {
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

  it('drags a single card: the ghost is a clone of the dragged card, not the list around it', async () => {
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

  it('turns a section on and off with the switch of its card', async () => {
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

  it('duplicates and removes a section from its card', async () => {
    await render();

    button('Duplicar sección', cards()[1])?.click();
    await fixture.whenStable();
    expect(design.sections()).toHaveLength(4);

    button('Eliminar sección', cards()[0])?.click();
    await fixture.whenStable();
    expect(design.sections().map((section) => section.id)).not.toContain('a');
  });

  it('draws the visible sections in the preview of the store, in order, and follows every change', async () => {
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

  it('selects the clicked preview page and shows only its blocks without changing the admin URL', async () => {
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

  it('gives the scrollbar frame the same background and color scheme as the preview in both modes', async () => {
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

  it('switches the preview between desktop and mobile', async () => {
    await render();
    const frame = () => element().querySelector('.store-preview-frame') as HTMLElement;
    expect(frame().classList.contains('is-mobile')).toBe(false);
    button('Móvil')?.click();
    await fixture.whenStable();
    expect(frame().classList.contains('is-mobile')).toBe(true);
  });

  it('separates the two columns with a vertical divider and gives both the height left in the viewport', async () => {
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
    it('is what is left of the scroller once the content above and below the tab is placed', () => {
      expect(remainingHeight({ viewport: 690, top: 270, below: 90 })).toBe(330);
    });

    it('never goes under the minimum, so a short window scrolls the page instead of squashing the columns', () => {
      expect(remainingHeight({ viewport: 400, top: 270, below: 90 })).toBe(MIN_PANE_HEIGHT);
    });
  });
});
