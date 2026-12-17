import { signal } from '@angular/core';
import { TestBed, type ComponentFixture } from '@angular/core/testing';
import { DesignPreferencesService } from '@core/design-preferences/design-preferences.service';
import { DESIGN_PREFERENCES_STORE, type DesignPreferencesDocument, type DesignPreferencesStore } from '@core/design-preferences/design-preferences.store';
import { SECTION_GROUPS, SECTION_TYPES, createSection } from '@core/store-design/store-design';
import { StoreDesignService } from '@core/store-design/store-design.service';
import { MIN_PANE_HEIGHT, StoreAppearanceTab, remainingHeight } from './store-appearance-tab';

class FakeStore implements DesignPreferencesStore {
  readonly canSave = signal(true);
  document: DesignPreferencesDocument | null = null;
  load = vi.fn(async () => this.document);
  save = vi.fn(async (preferences: unknown) => ({ version: 'v1', preferences }));
}

/** Un `DragEvent` sobre una tarjeta de 300×100 en (0, 0). */
const dragEvent = (clientY: number): DragEvent =>
  ({ clientX: 10, clientY, preventDefault: vi.fn(), dataTransfer: null, currentTarget: { getBoundingClientRect: () => ({ left: 0, top: 0, width: 300, height: 100 }) } }) as unknown as DragEvent;

describe('StoreAppearanceTab', () => {
  let fixture: ComponentFixture<StoreAppearanceTab>;
  let design: StoreDesignService;

  const element = (): HTMLElement => fixture.nativeElement as HTMLElement;
  const cards = (): HTMLElement[] => Array.from(element().querySelectorAll<HTMLElement>('[data-section-id]'));
  const button = (label: string, scope: ParentNode = element()): HTMLButtonElement | undefined =>
    Array.from(scope.querySelectorAll<HTMLButtonElement>('button')).find((candidate) => candidate.getAttribute('aria-label') === label || candidate.textContent?.trim() === label);

  const render = async (sections = ['a', 'b', 'c'].map((id) => createSection('text', id))): Promise<void> => {
    const store = new FakeStore();
    store.document = { version: 'v0', preferences: { storeDesign: { sections } } };
    await TestBed.configureTestingModule({ imports: [StoreAppearanceTab], providers: [{ provide: DESIGN_PREFERENCES_STORE, useValue: store }] }).compileComponents();
    await TestBed.inject(DesignPreferencesService).initialize();
    design = TestBed.inject(StoreDesignService);
    fixture = TestBed.createComponent(StoreAppearanceTab);
    await fixture.whenStable();
  };

  it('shows an empty state with the way to add the first section', async () => {
    await render([]);
    expect(element().textContent).toContain('La portada aún no tiene secciones');
    expect(button('Agregar sección')).toBeDefined();
  });

  it('lists every section in order, each with its drag handle and its chevron', async () => {
    await render();
    expect(cards().map((card) => card.dataset['sectionId'])).toEqual(['a', 'b', 'c']);
    for (const card of cards()) {
      expect(card.querySelector('.store-section-grip')).not.toBeNull();
      expect(card.querySelector('[aria-expanded]')).not.toBeNull();
    }
  });

  it('adds a section from the catalog of types', async () => {
    await render([]);
    fixture.componentInstance.catalogOpen.set(true);
    await fixture.whenStable();
    const options = Array.from(document.querySelectorAll<HTMLButtonElement>('[data-section-type]'));
    expect(options.map((option) => option.dataset['sectionType'])).toEqual(SECTION_TYPES.map((type) => type.id));
    options.find((option) => option.dataset['sectionType'] === 'carousel')?.click();
    await fixture.whenStable();
    expect(design.sections().map((section) => section.type)).toEqual(['carousel']);
    expect(fixture.componentInstance.catalogOpen()).toBe(false);
  });

  it('groups the catalog by kind of section, each group with its types under it', async () => {
    await render([]);
    fixture.componentInstance.catalogOpen.set(true);
    await fixture.whenStable();
    const groups = Array.from(document.querySelectorAll<HTMLElement>('[data-section-group]'));
    expect(groups.map((group) => group.dataset['sectionGroup'])).toEqual(SECTION_GROUPS.map((group) => group.id));
    const textGroup = groups.find((group) => group.dataset['sectionGroup'] === 'text') as HTMLElement;
    expect(textGroup.querySelector('h3')?.textContent?.trim()).toBe('Texto');
    expect(Array.from(textGroup.querySelectorAll<HTMLElement>('[data-section-type]')).map((option) => option.dataset['sectionType'])).toEqual(['text', 'multicolumn', 'timeline']);
  });

  it('shows the real preview of an option, with its defaults, when it is hovered or focused, before adding it', async () => {
    await render([]);
    const tab = fixture.componentInstance;
    tab.catalogOpen.set(true);
    await fixture.whenStable();
    const preview = () => document.querySelector<HTMLElement>('[data-catalog-preview]');
    expect(preview()?.querySelector('[data-preview-section]')).not.toBeNull();

    const option = (id: string) => document.querySelector<HTMLButtonElement>(`[data-section-type="${id}"]`) as HTMLButtonElement;
    option('timeline').dispatchEvent(new Event('mouseenter'));
    await fixture.whenStable();
    expect(preview()?.querySelector('sa-timeline')).not.toBeNull();
    expect(preview()?.textContent).toContain('Nuestra historia');
    expect(option('timeline').getAttribute('aria-current')).toBe('true');

    option('newsletter').dispatchEvent(new Event('focus'));
    await fixture.whenStable();
    expect(preview()?.textContent).toContain('Únete a la lista');
    expect(design.sections()).toHaveLength(0);
  });

  it('on a touch screen, the first tap on an option only previews it and the button of the preview adds it', async () => {
    await render([]);
    const tab = fixture.componentInstance;
    tab.catalogOpen.set(true);
    await fixture.whenStable();
    const option = document.querySelector<HTMLButtonElement>('[data-section-type="newsletter"]') as HTMLButtonElement;
    option.dispatchEvent(Object.assign(new MouseEvent('pointerdown', { bubbles: true }), { pointerType: 'touch' }));
    option.click();
    await fixture.whenStable();
    expect(design.sections()).toHaveLength(0);
    expect(tab.previewType()).toBe('newsletter');

    option.dispatchEvent(Object.assign(new MouseEvent('pointerdown', { bubbles: true }), { pointerType: 'touch' }));
    option.click();
    await fixture.whenStable();
    expect(design.sections().map((section) => section.type)).toEqual(['newsletter']);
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
      const drawn = element().querySelector<HTMLElement>(`[data-preview-section="s${index}"]`);
      expect(drawn?.children.length, type.id).toBeGreaterThan(0);
    }
  });

  it('expands and collapses a card with its chevron, one at a time', async () => {
    await render();
    const grid = (index: number) => cards()[index]?.querySelector('.sa-collapse-grid') as HTMLElement;
    expect(grid(0).classList.contains('is-collapsed')).toBe(true);
    expect(grid(0).hasAttribute('inert')).toBe(true);

    (cards()[0]?.querySelector('[aria-expanded] button, button[aria-expanded]') as HTMLButtonElement).click();
    await fixture.whenStable();
    expect(grid(0).classList.contains('is-collapsed')).toBe(false);

    (cards()[1]?.querySelector('[aria-expanded] button, button[aria-expanded]') as HTMLButtonElement).click();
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
    fixture.componentInstance.onDragStart('b', { clientX: 0, clientY: 0, currentTarget: slot, dataTransfer: { setData: vi.fn(), setDragImage } } as unknown as DragEvent);

    const ghost = setDragImage.mock.calls[0]?.[0] as HTMLElement;
    expect(ghost.tagName).toBe('ARTICLE');
    expect(ghost.querySelectorAll('h3')).toHaveLength(1);
    expect(ghost.textContent).toContain(fixture.componentInstance.summary(design.sections()[1]!));
    expect(ghost.querySelector('[data-section-id]')).toBeNull();
  });

  it('hides, duplicates and removes a section from its card', async () => {
    await render();
    button('Ocultar sección', cards()[0])?.click();
    await fixture.whenStable();
    expect(design.sections()[0]?.visible).toBe(false);

    button('Duplicar sección', cards()[1])?.click();
    await fixture.whenStable();
    expect(design.sections()).toHaveLength(4);

    button('Eliminar sección', cards()[0])?.click();
    await fixture.whenStable();
    expect(design.sections().map((section) => section.id)).not.toContain('a');
  });

  it('draws the visible sections in the preview of the store, in order, and follows every change', async () => {
    await render([createSection('text', 'a'), createSection('gallery', 'b'), createSection('catalog', 'c')]);
    const previewed = () => Array.from(element().querySelectorAll<HTMLElement>('[data-preview-section]')).map((node) => node.dataset['previewSection']);
    expect(previewed()).toEqual(['a', 'b', 'c']);

    design.toggleVisible('b');
    design.update('a', { heading: 'Rebajas de invierno' });
    await fixture.whenStable();
    expect(previewed()).toEqual(['a', 'c']);
    expect(element().querySelector('[data-preview-section="a"]')?.textContent).toContain('Rebajas de invierno');
  });

  it('switches the preview between desktop and mobile', async () => {
    await render();
    const frame = () => element().querySelector('.store-preview-frame') as HTMLElement;
    expect(frame().classList.contains('is-mobile')).toBe(false);
    button('Móvil')?.click();
    await fixture.whenStable();
    expect(frame().classList.contains('is-mobile')).toBe(true);
    expect(frame().querySelector('.store-preview')?.classList.contains('is-mobile')).toBe(true);
  });

  it('separates the two columns with a vertical divider and gives both the height left in the viewport', async () => {
    await render();
    expect(element().querySelector('sa-divider[aria-orientation="vertical"]')).not.toBeNull();
    fixture.componentInstance.paneHeight.set(540);
    await fixture.whenStable();
    expect((element().querySelector('.store-appearance') as HTMLElement).style.getPropertyValue('--store-pane-height')).toBe('540px');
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
