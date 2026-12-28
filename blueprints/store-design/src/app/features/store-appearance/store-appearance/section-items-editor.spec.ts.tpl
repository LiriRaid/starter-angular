import { signal } from '@angular/core';
import { TestBed, type ComponentFixture } from '@angular/core/testing';
import { StorePaletteService } from '@shared/store-design/store-palette.service';
import { DesignPreferencesService } from '@core/design-preferences/design-preferences.service';
import {
  DESIGN_PREFERENCES_STORE,
  type DesignPreferencesDocument,
  type DesignPreferencesStore,
} from '@core/design-preferences/design-preferences.store';
import { MEDIA_UPLOADER } from '@shared/media-library/media-uploader';
import { uploaded } from '@shared/media-library/media-uploader.testing';
import {
  createSection,
  sectionType,
  type ItemsField,
  type SectionItem,
} from '@shared/store-design/store-design';
import { StoreDesignService } from '@shared/store-design/store-design.service';
import { SaImageUpload } from '@shared/components';
import { SaSelect } from '@shared/components/sa-select/sa-select';
import { By } from '@angular/platform-browser';
import { LinkField } from './link-field';
import { SectionFields } from './section-fields';
import { SectionItemsEditor } from './section-items-editor';
import { StoreColorSelect } from './store-color-select';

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

const itemsField = (type: 'four-images' | 'carousel' | 'header' | 'faq', key: string): ItemsField =>
  sectionType(type)?.fields.find((field) => field.key === key) as ItemsField;

describe('los elementos de una sección', () => {
  let design: StoreDesignService;

  const setUp = async (includeHeader = false): Promise<void> => {
    const store = new FakeStore();
    store.document = {
      version: 'v0',
      preferences: {
        storeDesign: {
          sections: includeHeader
            ? [
                createSection('header', 'header'),
                createSection('four-images', 'grid'),
                createSection('carousel', 'slides'),
                createSection('text', 'news'),
              ]
            : [createSection('four-images', 'grid'), createSection('carousel', 'slides')],
        },
      },
    };
    await TestBed.configureTestingModule({
      providers: [{ provide: DESIGN_PREFERENCES_STORE, useValue: store }],
    }).compileComponents();
    await TestBed.inject(DesignPreferencesService).initialize();
    design = TestBed.inject(StoreDesignService);
  };

  const captions = (): string[] =>
    (design.sections()[0]?.settings['items'] as readonly SectionItem[]).map(
      (item) => item['caption'] ?? '',
    );

  describe('SectionFields', () => {
    it('lista los elementos en corto, con el botón que abre su editor', async () => {
      await setUp();
      const fixture = TestBed.createComponent(SectionFields);
      fixture.componentRef.setInput('section', design.sections()[0]);
      await fixture.whenStable();
      const element = fixture.nativeElement as HTMLElement;
      expect(
        Array.from(element.querySelectorAll('[data-item-summary]')).map((node) =>
          node.textContent?.trim(),
        ),
      ).toEqual(['Categoría 1', 'Categoría 2', 'Categoría 3', 'Categoría 4']);

      const open = Array.from(element.querySelectorAll('button')).find(
        (button) => button.textContent?.trim() === 'Editar imágenes',
      ) as HTMLButtonElement;
      open.click();
      await fixture.whenStable();
      expect(document.querySelector('[data-items-editor]')).not.toBeNull();
    });

    it('cambia la foto de un elemento desde su cuadro en la lista, sin abrir el editor', async () => {
      vi.stubGlobal(
        'createImageBitmap',
        vi.fn(async () => ({ width: 400, height: 300, close: vi.fn() })),
      );
      vi.spyOn(HTMLCanvasElement.prototype, 'getContext').mockReturnValue({
        drawImage: vi.fn(),
      } as unknown as RenderingContext);
      vi.spyOn(HTMLCanvasElement.prototype, 'toBlob').mockImplementation((callback, type) =>
        callback(new Blob(['x'], { type })),
      );
      TestBed.configureTestingModule({
        providers: [
          {
            provide: MEDIA_UPLOADER,
            useValue: { upload: async () => uploaded('https://cdn.test/nueva.webp') },
          },
        ],
      });
      await setUp();
      const fixture = TestBed.createComponent(SectionFields);
      fixture.componentRef.setInput('section', design.sections()[0]);
      await fixture.whenStable();
      const squares = fixture.debugElement.queryAll(By.directive(SaImageUpload));
      expect(squares).toHaveLength(4);
      const row = (fixture.nativeElement as HTMLElement).querySelectorAll('li')[1] as HTMLElement;
      expect(row.querySelector('[data-item-thumbnail] img')?.getAttribute('src')).toBe(
        (design.sections()[0]?.settings['items'] as readonly SectionItem[])[1]?.['imageUrl'],
      );
      expect(
        Array.from(row.querySelectorAll('button')).map((button) =>
          button.getAttribute('aria-label'),
        ),
      ).toEqual(['Subir imagen de Categoría 2', 'Quitar imagen de Categoría 2']);
      expect(row.querySelector('__PREFIX__-image-tile')?.contains(row.querySelector('button'))).toBe(true);
      expect(row.querySelector('button img')).toBeNull();

      (squares[1]?.componentInstance as SaImageUpload).fileSelected.emit(
        new File(['x'], 'foto', { type: 'image/jpeg' }),
      );
      const images = (): (string | undefined)[] =>
        (design.sections()[0]?.settings['items'] as readonly SectionItem[]).map(
          (item) => item['imageUrl'],
        );
      await vi.waitFor(() => expect(images()[1]).toBe('https://cdn.test/nueva.webp'));
      expect(images().filter((image) => image === 'https://cdn.test/nueva.webp')).toHaveLength(1);
      expect(document.querySelector('[data-items-editor]')).toBeNull();
      vi.unstubAllGlobals();
      vi.restoreAllMocks();
    });

    it('no tiene cuadro en una lista sin imágenes', async () => {
      await setUp();
      const fixture = TestBed.createComponent(SectionFields);
      fixture.componentRef.setInput('section', createSection('header', 'h'));
      await fixture.whenStable();
      expect(
        (fixture.nativeElement as HTMLElement).querySelector(
          'li :is(sa-image-upload, [data-item-thumbnail])',
        ),
      ).toBeNull();
    });
  });

  it('da a una imagen de la sección el mismo campo que a la de un elemento', async () => {
    await setUp();
    const fixture = TestBed.createComponent(SectionFields);
    fixture.componentRef.setInput('section', createSection('header', 'h'));
    await fixture.whenStable();
    const field = (fixture.nativeElement as HTMLElement).querySelector(
      '[data-image-field]',
    ) as HTMLElement;
    expect(field.querySelector('label')?.textContent).toContain('Logo');
    expect(field.querySelector('sa-image-upload button')?.getAttribute('aria-label')).toBe(
      'Subir logo',
    );
    expect(field.textContent).toContain('solo el logo');
  });

  it('ofrece los colores de la paleta para una sección, primero los de la tienda', async () => {
    await setUp();
    const fixture = TestBed.createComponent(SectionFields);
    fixture.componentRef.setInput('section', design.sections()[0]);
    await fixture.whenStable();
    const [, background] = fixture.debugElement
      .queryAll(By.directive(StoreColorSelect))
      .map((node) => node.componentInstance as StoreColorSelect);
    expect(background?.options()[0]?.label).toBe('El de la tienda');
    expect(background?.options().some((option) => option.value.startsWith('backoffice:'))).toBe(
      false,
    );
    // La tienda empieza con los colores de fábrica apagados: se enciende uno para poder elegirlo.
    TestBed.inject(StorePaletteService).toggle('surface', 'slate');
    await fixture.whenStable();
    background?.choose('surface:slate');
    expect(design.sections()[0]?.colors).toEqual({ background: 'surface:slate' });
    fixture.componentRef.setInput('section', design.sections()[0]);
    await fixture.whenStable();
    expect(background?.selected()).toBe('surface:slate');
    TestBed.inject(StorePaletteService).toggle('surface', 'slate');
    await fixture.whenStable();
    expect(
      background?.options().find((option) => option.value === 'surface:slate')?.label,
    ).toContain('(apagado)');
    expect(design.look().palette.surface.some((color) => color.key === 'slate')).toBe(true);
    background?.choose('auto');
    expect(design.sections()[0]?.colors).toBeUndefined();
  });

  it('deja bajar la intensidad de un color de la sección, solo cuando hay un color elegido', async () => {
    await setUp();
    const fixture = TestBed.createComponent(SectionFields);
    fixture.componentRef.setInput('section', design.sections()[0]);
    await fixture.whenStable();
    const sliders = (): HTMLInputElement[] => Array.from((fixture.nativeElement as HTMLElement).querySelectorAll<HTMLInputElement>('input[type="range"]'));
    expect(sliders()).toHaveLength(0);
    TestBed.inject(StorePaletteService).toggle('surface', 'slate');
    design.setSectionColor(design.sections()[0]!.id, 'background', 'surface:slate');
    fixture.componentRef.setInput('section', design.sections()[0]);
    await fixture.whenStable();
    expect(sliders()).toHaveLength(1);
    expect(sliders()[0]?.value).toBe('100');
    expect(sliders()[0]?.getAttribute('aria-label')).toContain('Intensidad de fondo');
    const slider = sliders()[0]!;
    slider.value = '60';
    slider.dispatchEvent(new Event('input'));
    expect(design.sections()[0]?.colors?.intensity).toEqual({ background: 60 });
    fixture.componentRef.setInput('section', design.sections()[0]);
    await fixture.whenStable();
    expect(sliders()[0]?.value).toBe('60');
    expect(sliders()[0]?.getAttribute('aria-valuetext')).toBe('60 %');
    expect((fixture.nativeElement as HTMLElement).textContent).toContain('60 %');
    // Un color con la referencia antigua del backoffice no se aplica: no se ofrece ajustarlo.
    design.setSectionColor(design.sections()[0]!.id, 'border', 'backoffice:surface:viejo');
    fixture.componentRef.setInput('section', design.sections()[0]);
    await fixture.whenStable();
    expect(sliders()).toHaveLength(1);
  });

  it('elige el destino de un botón entre las páginas de la tienda', async () => {
    await setUp();
    const section = design.add('image-banner')!;
    const fixture = TestBed.createComponent(SectionFields);
    fixture.componentRef.setInput('section', section);
    await fixture.whenStable();
    const link = fixture.debugElement.query(By.directive(LinkField)).componentInstance as LinkField;
    expect(link.label()).toBe('Enlace del botón');
    expect(link.value()).toBe('/store');
    link.valueChange.emit('/new-arrivals');
    expect(design.sections().find((item) => item.id === section.id)?.settings['buttonHref']).toBe('/new-arrivals');
  });

  it('toma el blanco de la paleta, en los principales y en las superficies', async () => {
    await setUp();
    const fixture = TestBed.createComponent(StoreColorSelect);
    fixture.componentRef.setInput('inputId', 'section-text');
    fixture.componentRef.setInput('label', 'Texto');
    for (const [place, value] of [['text', 'primary:blanco'], ['primary', 'primary:blanco'], ['sections', 'surface:blanco']] as const) {
      fixture.componentRef.setInput('place', place);
      await fixture.whenStable();
      expect(fixture.componentInstance.options().filter((option) => option.label.startsWith('Blanco')).map((option) => option.value)).toEqual([value]);
    }
    fixture.destroy();
  });

  it('sigue nombrando un texto blanco guardado antes de que el blanco viniera de la paleta', async () => {
    await setUp();
    const fixture = TestBed.createComponent(StoreColorSelect);
    fixture.componentRef.setInput('inputId', 'section-text');
    fixture.componentRef.setInput('label', 'Texto');
    fixture.componentRef.setInput('place', 'text');
    fixture.componentRef.setInput('value', 'fixed:white');
    await fixture.whenStable();
    expect(fixture.componentInstance.selected()).toBe('fixed:white');
    fixture.destroy();
  });

  it('deja que cada sección elija su propio principal', async () => {
    await setUp();
    const section = design.add('catalog')!;
    const fixture = TestBed.createComponent(SectionFields);
    fixture.componentRef.setInput('section', section);
    await fixture.whenStable();
    const labels = fixture.debugElement.queryAll(By.directive(StoreColorSelect)).map((entry) => (entry.componentInstance as StoreColorSelect).label());
    expect(labels).toEqual(['Principal', 'Fondo', 'Texto', 'Borde']);
    fixture.destroy();
  });

  it('usa solo la paleta de ecommerce también en los selectores de color de la tienda', async () => {
    await setUp();
    const fixture = TestBed.createComponent(StoreColorSelect);
    fixture.componentRef.setInput('inputId', 'store-primary');
    fixture.componentRef.setInput('label', 'Principal');
    fixture.componentRef.setInput('place', 'primary');
    await fixture.whenStable();
    expect(fixture.componentInstance.options()[0]?.label).toBe('El de la tienda');
    expect(
      fixture.componentInstance.options().some((option) => option.value.startsWith('backoffice:')),
    ).toBe(false);
    fixture.destroy();
  });

  it('ofrece solo superficies de ecommerce para fondo y borde, y principales para el texto y el principal de la sección', async () => {
    await setUp();
    const fixture = TestBed.createComponent(SectionFields);
    fixture.componentRef.setInput('section', createSection('catalog', 'catalog'));
    await fixture.whenStable();
    const controls = fixture.debugElement
      .queryAll(By.directive(StoreColorSelect))
      .map((node) => node.componentInstance as StoreColorSelect);
    expect(controls).toHaveLength(4);
    for (const index of [1, 3]) {
      expect(
        controls[index]
          ?.options()
          .some(
            (option) =>
              option.value.startsWith('primary:') || option.value.startsWith('backoffice:primary:'),
          ),
      ).toBe(false);
      expect(
        controls[index]
          ?.options()
          .some(
            (option) =>
              option.value.startsWith('surface:') || option.value.startsWith('backoffice:surface:'),
          ),
      ).toBe(true);
    }
    for (const index of [0, 2]) {
      expect(
        controls[index]
          ?.options()
          .some(
            (option) =>
              option.value.startsWith('surface:') || option.value.startsWith('backoffice:surface:'),
          ),
      ).toBe(false);
      expect(
        controls[index]
          ?.options()
          .some(
            (option) =>
              option.value.startsWith('primary:') || option.value.startsWith('backoffice:primary:'),
          ),
      ).toBe(true);
    }
    fixture.destroy();
  });

  describe('SectionItemsEditor', () => {
    let fixture: ComponentFixture<SectionItemsEditor>;
    const cards = (): HTMLElement[] =>
      Array.from(document.querySelectorAll<HTMLElement>('[data-item-index]'));

    const open = async (
      sectionIndex = 0,
      field = itemsField('four-images', 'items'),
      includeHeader = false,
    ): Promise<void> => {
      await setUp(includeHeader);
      fixture = TestBed.createComponent(SectionItemsEditor);
      fixture.componentRef.setInput('section', design.sections()[sectionIndex]);
      fixture.componentRef.setInput('field', field);
      fixture.componentRef.setInput('visible', true);
      await fixture.whenStable();
    };

    const follow = async (): Promise<void> => {
      fixture.componentRef.setInput(
        'section',
        design.sections().find((section) => section.id === fixture.componentInstance.section().id),
      );
      await fixture.whenStable();
    };

    it('escribe una respuesta larga en un área de texto', async () => {
      await setUp();
      const faq = design.add('faq')!;
      fixture = TestBed.createComponent(SectionItemsEditor);
      fixture.componentRef.setInput('section', faq);
      fixture.componentRef.setInput('field', itemsField('faq', 'questions'));
      fixture.componentRef.setInput('visible', true);
      await fixture.whenStable();
      for (const card of cards()) expect(card.querySelectorAll('sa-textarea')).toHaveLength(1);
      expect(cards()).toHaveLength(3);
    });

    it('muestra una tarjeta por elemento, cada una con su asa y sus campos, junto a la vista previa de la sección', async () => {
      await open();
      expect(cards()).toHaveLength(4);
      for (const card of cards()) {
        const grip = card.querySelector('article.store-section-card > button.store-section-grip');
        expect(grip).not.toBeNull();
        expect(card.querySelector('.store-section-card')?.contains(grip ?? null)).toBe(true);
        expect(card.classList.contains('pl-7')).toBe(false);
        expect(card.classList.contains('pl-5')).toBe(false);
        expect(
          grip?.getAttribute('aria-keyshortcuts'),
        ).toBe('ArrowUp ArrowDown');
        // Dos campos de texto y el enlace, que se elige entre las páginas de la tienda.
        expect(card.querySelectorAll('sa-input')).toHaveLength(2);
        expect(card.querySelectorAll('__PREFIX__-link-field')).toHaveLength(1);
      }
      expect(
        document.querySelector('[data-items-preview] [data-store-section="grid"]'),
      ).not.toBeNull();
    });

    it('ofrece como destinos rutas de página dinámicas en lugar de anclas de bloque', async () => {
      await open(0, itemsField('header', 'links'), true);

      const select = fixture.debugElement.query(By.directive(SaSelect));
      expect(select).not.toBeNull();
      expect(select.componentInstance.label()).toBe('Página de destino');
      expect(select.componentInstance.options()).toEqual(expect.arrayContaining([
        { label: 'Inicio', value: '/home' },
        { label: 'Tienda', value: '/store' },
      ]));

      expect(design.savePage('Catálogo', 'catalog')).toBeNull();
      await fixture.whenStable();
      expect(select.componentInstance.options()).toContainEqual({
        label: 'Catálogo',
        value: '/catalog',
      });

      fixture.componentInstance.setItem(0, 'href', '/catalog');
      await follow();
      expect(design.sections()[0]?.settings['links']).toEqual(
        expect.arrayContaining([expect.objectContaining({ href: '/catalog' })]),
      );
    });

    it('ordena las opciones de destino de página según los enlaces actuales de la cabecera', async () => {
      await open(0, itemsField('header', 'links'), true);
      const header = design.sections().find((section) => section.type === 'header')!;
      design.update(header.id, { links: [
        { label: 'Inicio', href: '/' },
        { label: 'Tienda', href: '/store' },
        { label: 'Novedades', href: '/new-arrivals' },
        { label: 'Nosotros', href: '/about' },
      ] });
      await fixture.whenStable();
      const select = fixture.debugElement.query(By.directive(SaSelect));
      expect(select.componentInstance.options().map((option: { value: string }) => option.value)).toEqual([
        '/home', '/store', '/new-arrivals', '/about',
      ]);
      for (let index = 0; index < 3; index++) {
        fixture.componentInstance.onGripKey(index, new KeyboardEvent('keydown', { key: 'ArrowDown' }));
      }
      await fixture.whenStable();
      expect(select.componentInstance.options().map((option: { value: string }) => option.value)).toEqual([
        '/store', '/new-arrivals', '/about', '/home',
      ]);
    });

    it('crea una página con ruta cuando se añade un enlace a la cabecera', async () => {
      await open(0, itemsField('header', 'links'), true);
      fixture.componentInstance.addItem();
      await follow();
      expect(design.pages().some((page) => page.name === 'Nueva página' && page.slug === 'page')).toBe(true);
      expect(design.sections()[0]?.settings['links']).toEqual(
        expect.arrayContaining([expect.objectContaining({ label: 'Nueva página', href: '/page' })]),
      );
    });

    it('mueve un elemento arrastrando su tarjeta por el asa, y la vista previa lo sigue', async () => {
      await open();
      const editor = fixture.componentInstance;
      editor.drag.armHandle('0');
      await fixture.whenStable();
      expect(cards()[0]?.getAttribute('draggable')).toBe('true');

      editor.onDragStart(0, dragEvent(0));
      editor.drag.onDragOver('2', dragEvent(80));
      editor.onDrop(2, dragEvent(80));
      editor.drag.onDragEnd();
      await follow();

      expect(captions()).toEqual(['Categoría 2', 'Categoría 3', 'Categoría 1', 'Categoría 4']);
      const tiles = Array.from(document.querySelectorAll('[data-items-preview] figcaption')).map(
        (node) => node.textContent?.trim(),
      );
      expect(tiles).toEqual(['Categoría 2', 'Categoría 3', 'Categoría 1', 'Categoría 4']);
    });

    it('activa y desactiva el arrastre desde el asa reutilizable', async () => {
      await open();
      const grip = cards()[0]?.querySelector<HTMLButtonElement>(
        'article.store-section-card > button.store-section-grip',
      );
      expect(grip).not.toBeNull();
      grip?.dispatchEvent(new MouseEvent('mousedown', { bubbles: true, button: 0 }));
      expect(fixture.componentInstance.drag.armedId()).toBe('0');
      grip?.dispatchEvent(new MouseEvent('mouseup', { bubbles: true, button: 0 }));
      expect(fixture.componentInstance.drag.armedId()).toBeNull();
    });

    it('mueve un elemento un puesto con las flechas sobre su asa', async () => {
      await open();
      const grip = cards()[0]?.querySelector('.store-section-grip') as HTMLButtonElement;
      grip.dispatchEvent(new KeyboardEvent('keydown', { key: 'ArrowDown', bubbles: true }));
      await follow();
      expect(captions()).toEqual(['Categoría 2', 'Categoría 1', 'Categoría 3', 'Categoría 4']);
    });

    it('da a la imagen de un elemento su propio campo, y dice una vez que la foto aún no se guarda', async () => {
      await open();
      expect(cards().map((card) => card.querySelectorAll('[data-image-field]').length)).toEqual([
        1, 1, 1, 1,
      ]);
      expect(document.querySelectorAll('[data-upload-notice]')).toHaveLength(0);
      fixture.componentInstance.setItem(1, 'imageUrl', 'blob:http://localhost/a');
      fixture.componentInstance.setItem(2, 'imageUrl', 'blob:http://localhost/b');
      await follow();
      expect(document.querySelectorAll('[data-upload-notice]')).toHaveLength(1);
    });

    it('mantiene los elementos en su sitio mientras sube una foto, para que caiga en el suyo', async () => {
      TestBed.configureTestingModule({
        providers: [{ provide: MEDIA_UPLOADER, useValue: { upload: async () => uploaded('') } }],
      });
      await open(1, itemsField('carousel', 'slides'));
      const blocked = (): boolean[] =>
        Array.from(
          document.querySelectorAll<HTMLButtonElement>(
            '.store-section-grip, [aria-label^="Quitar diapositiva"]',
          ),
        ).map((button) => button.disabled);
      expect(blocked()).toEqual([false, false, false, false]);
      fixture.componentInstance.onUploading(true);
      await fixture.whenStable();
      expect(blocked()).toEqual([true, true, true, true]);
      document.dispatchEvent(new KeyboardEvent('keydown', { key: 'Escape' }));
      expect(fixture.componentInstance.visible()).toBe(true);
      fixture.componentInstance.onUploading(false);
      await fixture.whenStable();
      expect(blocked()).toEqual([false, false, false, false]);
    });

    it('edita un campo de un elemento', async () => {
      await open();
      fixture.componentInstance.setItem(1, 'caption', 'Bolsos');
      await follow();
      expect(captions()[1]).toBe('Bolsos');
    });

    it('añade y quita elementos dentro de los límites de la lista', async () => {
      await open(1, itemsField('carousel', 'slides'));
      const editor = fixture.componentInstance;
      expect(cards()).toHaveLength(2);
      editor.addItem();
      await follow();
      expect(cards()).toHaveLength(3);
      editor.removeItem(0);
      editor.removeItem(0);
      await follow();
      expect(cards()).toHaveLength(1);
      expect(
        Array.from(cards()[0]?.querySelectorAll('button') ?? []).some((button) =>
          button.getAttribute('aria-label')?.startsWith('Quitar diapositiva'),
        ),
      ).toBe(false);
    });
  });
});
