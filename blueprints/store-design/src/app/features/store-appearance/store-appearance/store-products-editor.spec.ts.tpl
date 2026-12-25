import { signal } from '@angular/core';
import { CURRENCY_SYMBOL } from '@shared/utils/format-price';
import { provideHttpData } from '../../../data.providers';
import { TestBed, type ComponentFixture } from '@angular/core/testing';
import { DesignPreferencesService } from '@core/design-preferences/design-preferences.service';
import {
  DESIGN_PREFERENCES_STORE,
  type DesignPreferencesDocument,
  type DesignPreferencesStore,
} from '@core/design-preferences/design-preferences.store';
import { createSection } from '@shared/store-design/store-design';
import { StoreDesignService } from '@shared/store-design/store-design.service';
import { STORE_PRODUCTS, type StoreProduct } from '@shared/store-sections/store-products';
import { StoreProductsEditor } from './store-products-editor';

class FakeStore implements DesignPreferencesStore {
  readonly canSave = signal(true);
  document: DesignPreferencesDocument | null = null;
  load = vi.fn(async () => this.document);
  save = vi.fn(async (preferences: unknown) => ({ version: 'v1', preferences }));
}

const garment = (id: string, name: string, featured: boolean, createdAt: string): StoreProduct => ({
  id,
  name,
  description: '',
  price: 220,
  brand: null,
  category: null,
  type: null,
  images: [`https://example.com/${id}.webp`],
  featured,
  likes: 0,
  createdAt,
  sizes: [{ size: 'M', stock: 1 }],
});

describe('StoreProductsEditor', () => {
  // El catálogo de estas pruebas es el adaptador HTTP: `fetch` contesta como tu API.
  beforeEach(() => TestBed.configureTestingModule({ providers: [provideHttpData()] }));
  const catalog = signal<readonly StoreProduct[] | null>(null);
  let fixture: ComponentFixture<StoreProductsEditor>;
  let design: StoreDesignService;

  beforeEach(async () => {
    catalog.set(null);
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
    await TestBed.configureTestingModule({
      providers: [
        { provide: DESIGN_PREFERENCES_STORE, useValue: store },
        { provide: STORE_PRODUCTS, useValue: catalog },
      ],
    }).compileComponents();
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
    const products = design.sections()[0]?.settings['products'] as readonly Record<
      string,
      string
    >[];
    expect(products[0]?.['imageUrl']).toBe('https://example.com/photo.webp');
    const editor = document.querySelector('[data-products-editor]') as HTMLElement;
    expect(editor.querySelector('img[src="https://example.com/photo.webp"]')).not.toBeNull();
  });

  it('edits existing product names and prices with reusable inputs, without add/remove actions', () => {
    const editor = document.querySelector('[data-products-editor]') as HTMLElement;
    expect(editor.querySelectorAll('[data-product-index]')).toHaveLength(2);
    expect(editor.querySelectorAll('sa-input')).toHaveLength(6);
    expect(editor.querySelectorAll('[data-image-field]')).toHaveLength(2);
    expect(
      Array.from(editor.querySelectorAll('button')).some((button) =>
        /agregar producto|quitar producto/i.test(
          button.getAttribute('aria-label') ?? button.textContent ?? '',
        ),
      ),
    ).toBe(false);
  });

  it('shows prices in the currency of the business and edits them with its symbol', () => {
    const editor = document.querySelector('[data-products-editor]') as HTMLElement;
    expect(editor.textContent).toContain(CURRENCY_SYMBOL);
    expect(fixture.componentInstance.currencySymbol).toBe(CURRENCY_SYMBOL);
  });

  it('moves a product one place with the arrow keys on its grip, keeping its name and price', async () => {
    const grip = document.querySelector<HTMLElement>('[data-product-index="0"] .store-section-grip');
    if (!grip) throw new Error('The grip was not rendered.');

    grip.dispatchEvent(new KeyboardEvent('keydown', { key: 'ArrowDown', bubbles: true }));
    await fixture.whenStable();

    expect(design.sections()[0]?.settings['products']).toEqual([
      { name: 'Cinturón trenzado', price: '26.00' },
      { name: 'Bolso de cuero', price: '19.00' },
    ]);
  });

  it('does not reorder when something that was not a grip drag is dropped on a card', async () => {
    const grip = document.querySelector<HTMLElement>('[data-product-index="0"] .store-section-grip');
    if (!grip) throw new Error('The grip was not rendered.');
    grip.dispatchEvent(new KeyboardEvent('keydown', { key: 'ArrowDown', bubbles: true }));
    await fixture.whenStable();
    const after = JSON.stringify(design.sections()[0]?.settings['products']);

    const slot = document.querySelector<HTMLElement>('[data-product-index="1"]');
    slot?.dispatchEvent(new Event('drop', { bubbles: true, cancelable: true }));
    await fixture.whenStable();

    expect(JSON.stringify(design.sections()[0]?.settings['products'])).toBe(after);
  });

  it('locks the grip and the arrow keys while a photo is uploading', async () => {
    fixture.componentInstance.onUploading(true);
    await fixture.whenStable();
    const grip = document.querySelector<HTMLButtonElement>('[data-product-index="0"] .store-section-grip');
    expect(grip?.disabled).toBe(true);

    grip?.dispatchEvent(new KeyboardEvent('keydown', { key: 'ArrowDown', bubbles: true }));
    await fixture.whenStable();
    expect((design.sections()[0]?.settings['products'] as { name: string }[])[0]?.name).toBe('Bolso de cuero');

    fixture.componentInstance.onUploading(false);
    await fixture.whenStable();
    expect(grip?.disabled).toBe(false);
  });

  it('lists the garments the section draws, with photo and price, instead of the sample ones', async () => {
    catalog.set([
      garment('vieja', 'Falda vieja', true, '2026-01-01'),
      garment('nueva', 'Blusa nueva', true, '2026-03-01'),
      garment('media', 'Short medio', true, '2026-02-01'),
      garment('otra', 'Gorra sin destacar', false, '2026-04-01'),
    ]);
    await fixture.whenStable();

    const list = document.querySelector('[data-products-editor] .store-items-list') as HTMLElement;
    const shown = Array.from(list.querySelectorAll('[data-shown-product]'));
    // La sección de la prueba pide dos destacadas.
    expect(shown.map((item) => item.querySelector('img')?.getAttribute('src'))).toEqual([
      'https://example.com/nueva.webp',
      'https://example.com/media.webp',
    ]);
    expect(shown[0]?.textContent).toContain('Blusa nueva');
    expect(shown[0]?.textContent).toContain(`${CURRENCY_SYMBOL} 220.00`);
    expect(list.querySelectorAll('sa-input, [data-image-field]')).toHaveLength(0);
  });

  it('says why no garment comes out when none matches the section', async () => {
    catalog.set([garment('otra', 'Gorra sin destacar', false, '2026-04-01')]);
    await fixture.whenStable();

    const list = document.querySelector('[data-products-editor] .store-items-list') as HTMLElement;
    expect(list.querySelectorAll('[data-shown-product]')).toHaveLength(0);
    expect(list.textContent).toContain('Ningún producto coincide');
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
