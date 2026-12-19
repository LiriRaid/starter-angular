import { signal } from '@angular/core';
import { TestBed, type ComponentFixture } from '@angular/core/testing';
import { DesignPreferencesService } from '@core/design-preferences/design-preferences.service';
import { DESIGN_PREFERENCES_STORE, type DesignPreferencesDocument, type DesignPreferencesStore } from '@core/design-preferences/design-preferences.store';
import { createSection } from '@core/store-design/store-design';
import { StoreDesignService } from '@core/store-design/store-design.service';
import { StoreProductsEditor } from './store-products-editor';

class FakeStore implements DesignPreferencesStore {
  readonly canSave = signal(true);
  document: DesignPreferencesDocument | null = null;
  load = vi.fn(async () => this.document);
  save = vi.fn(async (preferences: unknown) => ({ version: 'v1', preferences }));
}

describe('StoreProductsEditor', () => {
  let fixture: ComponentFixture<StoreProductsEditor>;
  let design: StoreDesignService;

  beforeEach(async () => {
    const store = new FakeStore();
    const defaults = createSection('catalog', 'catalog');
    store.document = {
      version: 'v0',
      preferences: {
        storeDesign: {
          sections: [
            {
              ...defaults,
              settings: {
                ...defaults.settings,
                limit: 2,
                products: [
                  { name: 'Bolso de cuero', price: '19.00' },
                  { name: 'Cinturón trenzado', price: '26.00' },
                ],
              },
            },
          ],
        },
      },
    };
    await TestBed.configureTestingModule({ providers: [{ provide: DESIGN_PREFERENCES_STORE, useValue: store }] }).compileComponents();
    await TestBed.inject(DesignPreferencesService).initialize();
    design = TestBed.inject(StoreDesignService);
    fixture = TestBed.createComponent(StoreProductsEditor);
    fixture.componentRef.setInput('section', design.sections()[0]);
    fixture.componentRef.setInput('visible', true);
    await fixture.whenStable();
  });

  afterEach(() => fixture.destroy());

  it('accepts an image for an existing product and shows it in the preview', async () => {
    fixture.componentInstance.setProduct(0, 'imageUrl', 'https://example.com/photo.webp');
    await fixture.whenStable();
    const products = design.sections()[0]?.settings['products'] as readonly Record<string, string>[];
    expect(products[0]?.['imageUrl']).toBe('https://example.com/photo.webp');
    const editor = document.querySelector('[data-products-editor]') as HTMLElement;
    expect(editor.querySelector('img[src="https://example.com/photo.webp"]')).not.toBeNull();
  });

  it('edits existing product names and prices with reusable inputs, without add/remove actions', () => {
    const editor = document.querySelector('[data-products-editor]') as HTMLElement;
    expect(editor.querySelectorAll('[data-product-index]')).toHaveLength(2);
    expect(editor.querySelectorAll('sa-input')).toHaveLength(6);
    expect(editor.querySelectorAll('[data-image-field]')).toHaveLength(2);
    expect(Array.from(editor.querySelectorAll('button')).some((button) => /agregar producto|quitar producto/i.test(button.getAttribute('aria-label') ?? button.textContent ?? ''))).toBe(false);
  });

  it('keeps name and price edits in the design draft', async () => {
    const editor = document.querySelector('[data-products-editor]') as HTMLElement;
    const name = editor.querySelector<HTMLInputElement>('#product-catalog-0-name');
    const price = editor.querySelector<HTMLInputElement>('#product-catalog-1-price');
    if (!name || !price) throw new Error('Product fields were not rendered.');

    name.value = 'Bolso artesanal';
    name.dispatchEvent(new Event('input', { bubbles: true }));
    price.value = '27.50';
    price.dispatchEvent(new Event('input', { bubbles: true }));
    await fixture.whenStable();

    expect(design.sections()[0]?.settings['products']).toEqual([
      { name: 'Bolso artesanal', price: '19.00' },
      { name: 'Cinturón trenzado', price: '27.50' },
    ]);
  });
});
