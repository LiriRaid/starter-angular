import { signal } from '@angular/core';
import { TestBed, type ComponentFixture } from '@angular/core/testing';
import { StorePaletteService } from '@core/store-design/store-palette.service';
import { DesignPreferencesService } from '@core/design-preferences/design-preferences.service';
import { DESIGN_PREFERENCES_STORE, type DesignPreferencesDocument, type DesignPreferencesStore } from '@core/design-preferences/design-preferences.store';
import { MEDIA_UPLOADER } from '@core/media/media-uploader';
import { createSection, sectionType, type ItemsField, type SectionItem } from '@core/store-design/store-design';
import { StoreDesignService } from '@core/store-design/store-design.service';
import { SaImageUpload } from '@shared/components';
import { By } from '@angular/platform-browser';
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
  ({ clientX: 10, clientY, preventDefault: vi.fn(), dataTransfer: null, currentTarget: { getBoundingClientRect: () => ({ left: 0, top: 0, width: 300, height: 100 }) } }) as unknown as DragEvent;

const itemsField = (type: 'four-images' | 'carousel', key: string): ItemsField => sectionType(type)?.fields.find((field) => field.key === key) as ItemsField;

describe('the items of a section', () => {
  let design: StoreDesignService;

  const setUp = async (): Promise<void> => {
    const store = new FakeStore();
    store.document = { version: 'v0', preferences: { storeDesign: { sections: [createSection('four-images', 'grid'), createSection('carousel', 'slides')] } } };
    await TestBed.configureTestingModule({ providers: [{ provide: DESIGN_PREFERENCES_STORE, useValue: store }] }).compileComponents();
    await TestBed.inject(DesignPreferencesService).initialize();
    design = TestBed.inject(StoreDesignService);
  };

  const captions = (): string[] => (design.sections()[0]?.settings['items'] as readonly SectionItem[]).map((item) => item['caption'] ?? '');

  describe('SectionFields', () => {
    it('lists the items in short, with the button that opens their editor', async () => {
      await setUp();
      const fixture = TestBed.createComponent(SectionFields);
      fixture.componentRef.setInput('section', design.sections()[0]);
      await fixture.whenStable();
      const element = fixture.nativeElement as HTMLElement;
      expect(Array.from(element.querySelectorAll('[data-item-summary]')).map((node) => node.textContent?.trim())).toEqual(['Categoría 1', 'Categoría 2', 'Categoría 3', 'Categoría 4']);

      const open = Array.from(element.querySelectorAll('button')).find((button) => button.textContent?.trim() === 'Editar imágenes') as HTMLButtonElement;
      open.click();
      await fixture.whenStable();
      expect(document.querySelector('[data-items-editor]')).not.toBeNull();
    });

    it('changes the photo of an item from its square in the list, without opening the editor', async () => {
      vi.stubGlobal('createImageBitmap', vi.fn(async () => ({ width: 400, height: 300, close: vi.fn() })));
      vi.spyOn(HTMLCanvasElement.prototype, 'getContext').mockReturnValue({ drawImage: vi.fn() } as unknown as RenderingContext);
      vi.spyOn(HTMLCanvasElement.prototype, 'toBlob').mockImplementation((callback, type) => callback(new Blob(['x'], { type })));
      TestBed.configureTestingModule({ providers: [{ provide: MEDIA_UPLOADER, useValue: { upload: async () => 'https://cdn.test/nueva.webp' } }] });
      await setUp();
      const fixture = TestBed.createComponent(SectionFields);
      fixture.componentRef.setInput('section', design.sections()[0]);
      await fixture.whenStable();
      const squares = fixture.debugElement.queryAll(By.directive(SaImageUpload));
      expect(squares).toHaveLength(4);
      const row = (fixture.nativeElement as HTMLElement).querySelectorAll('li')[1] as HTMLElement;
      expect(row.querySelector('[data-item-thumbnail] img')?.getAttribute('src')).toBe((design.sections()[0]?.settings['items'] as readonly SectionItem[])[1]?.['imageUrl']);
      expect(Array.from(row.querySelectorAll('button')).map((button) => button.getAttribute('aria-label'))).toEqual(['Subir imagen de Categoría 2']);
      expect(row.lastElementChild?.contains(row.querySelector('button'))).toBe(true);
      expect(row.querySelector('button img')).toBeNull();

      (squares[1]?.componentInstance as SaImageUpload).fileSelected.emit(new File(['x'], 'foto', { type: 'image/jpeg' }));
      const images = (): (string | undefined)[] => (design.sections()[0]?.settings['items'] as readonly SectionItem[]).map((item) => item['imageUrl']);
      await vi.waitFor(() => expect(images()[1]).toBe('https://cdn.test/nueva.webp'));
      expect(images().filter((image) => image === 'https://cdn.test/nueva.webp')).toHaveLength(1);
      expect(document.querySelector('[data-items-editor]')).toBeNull();
      vi.unstubAllGlobals();
      vi.restoreAllMocks();
    });

    it('has no square in a list without images', async () => {
      await setUp();
      const fixture = TestBed.createComponent(SectionFields);
      fixture.componentRef.setInput('section', createSection('header', 'h'));
      await fixture.whenStable();
      expect((fixture.nativeElement as HTMLElement).querySelector('li :is(sa-image-upload, [data-item-thumbnail])')).toBeNull();
    });
  });

  it('gives an image of the section the same field as the one of an item', async () => {
    await setUp();
    const fixture = TestBed.createComponent(SectionFields);
    fixture.componentRef.setInput('section', createSection('header', 'h'));
    await fixture.whenStable();
    const field = (fixture.nativeElement as HTMLElement).querySelector('[data-image-field]') as HTMLElement;
    expect(field.querySelector('label')?.textContent).toContain('Logo');
    expect(field.querySelector('sa-image-upload button')?.getAttribute('aria-label')).toBe('Subir logo');
    expect(field.textContent).toContain('solo el logo');
  });

  it('offers the colours of the palette for a section, the ones of the store first', async () => {
    await setUp();
    const fixture = TestBed.createComponent(SectionFields);
    fixture.componentRef.setInput('section', design.sections()[0]);
    await fixture.whenStable();
    const [background] = fixture.debugElement.queryAll(By.directive(StoreColorSelect)).map((node) => node.componentInstance as StoreColorSelect);
    expect(background?.options()[0]?.label).toBe('El de la tienda');
    expect(background?.options().some((option) => option.value.startsWith('backoffice:'))).toBe(false);
    background?.choose('surface:slate');
    expect(design.sections()[0]?.colors).toEqual({ background: 'surface:slate' });
    fixture.componentRef.setInput('section', design.sections()[0]);
    await fixture.whenStable();
    expect(background?.selected()).toBe('surface:slate');
    TestBed.inject(StorePaletteService).toggle('surface', 'slate');
    await fixture.whenStable();
    expect(background?.options().find((option) => option.value === 'surface:slate')?.label).toContain('(apagado)');
    expect(design.look().palette.surface.some((color) => color.key === 'slate')).toBe(true);
    background?.choose('auto');
    expect(design.sections()[0]?.colors).toBeUndefined();
  });

  it('uses only the ecommerce palette for store-level colour selectors too', async () => {
    await setUp();
    const fixture = TestBed.createComponent(StoreColorSelect);
    fixture.componentRef.setInput('inputId', 'store-primary');
    fixture.componentRef.setInput('label', 'Principal');
    fixture.componentRef.setInput('place', 'primary');
    await fixture.whenStable();
    expect(fixture.componentInstance.options()[0]?.label).toBe('El de la tienda');
    expect(fixture.componentInstance.options().some((option) => option.value.startsWith('backoffice:'))).toBe(false);
    fixture.destroy();
  });

  it('offers only ecommerce surfaces for background and border, and primaries for principal and text', async () => {
    await setUp();
    const fixture = TestBed.createComponent(SectionFields);
    fixture.componentRef.setInput('section', createSection('catalog', 'catalog'));
    await fixture.whenStable();
    const controls = fixture.debugElement.queryAll(By.directive(StoreColorSelect)).map((node) => node.componentInstance as StoreColorSelect);
    expect(controls).toHaveLength(4);
    for (const index of [0, 3]) {
      expect(controls[index]?.options().some((option) => option.value.startsWith('primary:') || option.value.startsWith('backoffice:primary:'))).toBe(false);
      expect(controls[index]?.options().some((option) => option.value.startsWith('surface:') || option.value.startsWith('backoffice:surface:'))).toBe(true);
    }
    for (const index of [1, 2]) {
      expect(controls[index]?.options().some((option) => option.value.startsWith('surface:') || option.value.startsWith('backoffice:surface:'))).toBe(false);
      expect(controls[index]?.options().some((option) => option.value.startsWith('primary:') || option.value.startsWith('backoffice:primary:'))).toBe(true);
    }
    fixture.destroy();
  });

  describe('SectionItemsEditor', () => {
    let fixture: ComponentFixture<SectionItemsEditor>;
    const cards = (): HTMLElement[] => Array.from(document.querySelectorAll<HTMLElement>('[data-item-index]'));

    const open = async (sectionIndex = 0, field = itemsField('four-images', 'items')): Promise<void> => {
      await setUp();
      fixture = TestBed.createComponent(SectionItemsEditor);
      fixture.componentRef.setInput('section', design.sections()[sectionIndex]);
      fixture.componentRef.setInput('field', field);
      fixture.componentRef.setInput('visible', true);
      await fixture.whenStable();
    };

    const follow = async (): Promise<void> => {
      fixture.componentRef.setInput('section', design.sections().find((section) => section.id === fixture.componentInstance.section().id));
      await fixture.whenStable();
    };

    it('shows a card per item, each with its handle and its fields, next to the preview of the section', async () => {
      await open();
      expect(cards()).toHaveLength(4);
      for (const card of cards()) {
        expect(card.querySelector('sa-button button.store-section-grip')).not.toBeNull();
        expect(card.querySelector('sa-button button.store-section-grip')?.getAttribute('aria-keyshortcuts')).toBe('ArrowUp ArrowDown');
        expect(card.querySelectorAll('sa-input')).toHaveLength(3);
      }
      expect(document.querySelector('[data-items-preview] [data-store-section="grid"]')).not.toBeNull();
    });

    it('moves an item by dragging its card by the handle, and the preview follows', async () => {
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
      const tiles = Array.from(document.querySelectorAll('[data-items-preview] figcaption')).map((node) => node.textContent?.trim());
      expect(tiles).toEqual(['Categoría 2', 'Categoría 3', 'Categoría 1', 'Categoría 4']);
    });

    it('arms and disarms dragging from the reusable handle', async () => {
      await open();
      const grip = cards()[0]?.querySelector<HTMLButtonElement>('sa-button button.store-section-grip');
      expect(grip).not.toBeNull();
      grip?.dispatchEvent(new MouseEvent('mousedown', { bubbles: true, button: 0 }));
      expect(fixture.componentInstance.drag.armedId()).toBe('0');
      grip?.dispatchEvent(new MouseEvent('mouseup', { bubbles: true, button: 0 }));
      expect(fixture.componentInstance.drag.armedId()).toBeNull();
    });

    it('moves an item one place with the arrow keys on its handle', async () => {
      await open();
      const grip = cards()[0]?.querySelector('.store-section-grip') as HTMLButtonElement;
      grip.dispatchEvent(new KeyboardEvent('keydown', { key: 'ArrowDown', bubbles: true }));
      await follow();
      expect(captions()).toEqual(['Categoría 2', 'Categoría 1', 'Categoría 3', 'Categoría 4']);
    });

    it('gives the image of an item its own field, and says once that a photo is not kept yet', async () => {
      await open();
      expect(cards().map((card) => card.querySelectorAll('[data-image-field]').length)).toEqual([1, 1, 1, 1]);
      expect(document.querySelectorAll('[data-upload-notice]')).toHaveLength(0);
      fixture.componentInstance.setItem(1, 'imageUrl', 'blob:http://localhost/a');
      fixture.componentInstance.setItem(2, 'imageUrl', 'blob:http://localhost/b');
      await follow();
      expect(document.querySelectorAll('[data-upload-notice]')).toHaveLength(1);
    });

    it('keeps the items in their place while a photo uploads, so it lands on its own', async () => {
      TestBed.configureTestingModule({ providers: [{ provide: MEDIA_UPLOADER, useValue: { upload: async () => '' } }] });
      await open(1, itemsField('carousel', 'slides'));
      const blocked = (): boolean[] => Array.from(document.querySelectorAll<HTMLButtonElement>('.store-section-grip, [aria-label^="Quitar diapositiva"]')).map((button) => button.disabled);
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

    it('edits a field of an item', async () => {
      await open();
      fixture.componentInstance.setItem(1, 'caption', 'Bolsos');
      await follow();
      expect(captions()[1]).toBe('Bolsos');
    });

    it('adds and removes items within the limits of the list', async () => {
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
      expect(Array.from(cards()[0]?.querySelectorAll('button') ?? []).some((button) => button.getAttribute('aria-label')?.startsWith('Quitar diapositiva'))).toBe(false);
    });
  });
});
