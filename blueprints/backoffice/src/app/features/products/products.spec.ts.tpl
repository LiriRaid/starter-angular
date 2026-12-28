import { SkeletonHintsStore } from '@core/skeleton/skeleton-hints.store';
import { TestBed, type ComponentFixture } from '@angular/core/testing';
import { provideHttpData } from '../../data.providers';
import { CURRENCY_SYMBOL } from '@shared/utils/format-price';

import { ProductsService, type AdminProduct } from '@shared/products/products.service';
import { SessionService } from '@core/session/session.service';
import { By } from '@angular/platform-browser';
import { SaMediaPreview } from '@shared/components';
import { ProductEditor } from './product-editor';
import { Products } from './products';

const product = (over: Partial<AdminProduct> = {}): AdminProduct => ({
  id: 'p1',
  name: 'Blusa blanca',
  description: '',
  price: 350,
  brand: 'Norte',
  category: 'Mujer',
  type: 'Blusa',
  brandId: 'b',
  categoryId: 'c',
  typeId: 't',
  images: ['https://cdn.test/a.png'],
  featured: false,
  likes: 0,
  createdAt: '2026-12-22T00:00:00Z',
  published: true,
  sizes: [{ size: 'M', stock: 1 }],
  ...over,
});

const answer = (body: unknown, status = 200): Response => new Response(status === 204 ? null : JSON.stringify(body), { status });

describe('Products', () => {
  // Lo que se prueba aquí es el adaptador HTTP del catálogo: `fetch` contesta como tu API.
  beforeEach(() => TestBed.configureTestingModule({ providers: [provideHttpData()] }));
  const requests: [string, string, unknown][] = [];
  const serve = (products: readonly AdminProduct[]): void => {
    requests.length = 0;
    vi.stubGlobal('fetch', async (url: string, init: RequestInit) => {
      requests.push([String(init.method), url, init.body ? JSON.parse(String(init.body)) : undefined]);
      if (init.method === 'GET') return answer({ products, options: [{ id: 'c', kind: 'category', name: 'Mujer' }] });
      return answer({ id: 'p1' });
    });
    TestBed.configureTestingModule({ providers: [{ provide: SessionService, useValue: { hasPermission: () => true } }] });
  };
  afterEach(() => vi.unstubAllGlobals());

  it('marca el estado de cada prenda con etiquetas: visible, destacada, oculta o agotada', async () => {
    serve([product({ featured: true }), product({ id: 'p2', name: 'Short', published: false }), product({ id: 'p3', name: 'Falda', sizes: [{ size: 'M', stock: 0 }] })]);
    const fixture = TestBed.createComponent(Products);
    await fixture.whenStable();
    const cells = Array.from((fixture.nativeElement as HTMLElement).querySelectorAll('td[data-field="published"]'), (cell) => Array.from(cell.querySelectorAll<HTMLElement>('sa-chip'), (chip) => `${chip.textContent!.trim()} ${chip.style.getPropertyValue('--sa-chip-color')}`));
    expect(cells.flat().sort()).toEqual(['Agotado var(--app-status-busy)', 'Destacado var(--sa-primary-color)', 'Oculto var(--app-text-subtle)', 'Visible var(--app-status-online)']);
    expect(cells.find((chips) => chips.length === 2)).toEqual(['Visible var(--app-status-online)', 'Destacado var(--sa-primary-color)']);
  });

  it('lista los productos con su precio, existencias y si la tienda los muestra', async () => {
    serve([product(), product({ id: 'p2', name: 'Short', brand: null, published: false, sizes: [] })]);
    const fixture = TestBed.createComponent(Products);
    await fixture.whenStable();
    const text = (fixture.nativeElement as HTMLElement).textContent ?? '';
    expect(text).toContain('Blusa blanca');
    expect(text).toContain(`${CURRENCY_SYMBOL} 350.00`);
    expect(text).toContain('Sin stock');
    expect(text).toContain('Oculto');
    fixture.componentInstance.search.set('zara');
    await fixture.whenStable();
    expect((fixture.nativeElement as HTMLElement).textContent).not.toContain('Short');
  });

  it('lista junto cada tipo de prenda, por el nombre del tipo, los más nuevos primero dentro de él', async () => {
    serve([
      product({ id: '1', name: 'Vestido nuevo', type: 'Vestidos' }),
      product({ id: '2', name: 'Falda nueva', type: 'Faldas' }),
      product({ id: '3', name: 'Sin tipo', type: null }),
      product({ id: '4', name: 'Vestido viejo', type: 'Vestidos' }),
      product({ id: '5', name: 'Falda vieja', type: 'Faldas' }),
    ]);
    const fixture = TestBed.createComponent(Products);
    await fixture.whenStable();
    const text = (fixture.nativeElement as HTMLElement).querySelector('tbody')?.textContent ?? '';
    const names = ['Falda nueva', 'Falda vieja', 'Vestido nuevo', 'Vestido viejo', 'Sin tipo'];
    expect(names.map((name) => text.indexOf(name))).toEqual(names.map((name) => text.indexOf(name)).sort((a, b) => a - b));
    expect(names.every((name) => text.includes(name))).toBe(true);
  });

  it('registra una prenda vendida en persona, con el precio de la tienda listo para cambiar', async () => {
    serve([product({ sizes: [{ size: 'S', stock: 0 }, { size: 'M', stock: 2 }] }), product({ id: 'p2', name: 'Short', sizes: [{ size: 'M', stock: 0 }] })]);
    const fixture = TestBed.createComponent(Products);
    await fixture.whenStable();
    const element = fixture.nativeElement as HTMLElement;
    const sell = (name: string) => element.querySelector<HTMLButtonElement>(`button[aria-label="Vender en tienda: ${name}"]`)!;
    expect(sell('Short').disabled).toBe(true);
    sell('Blusa blanca').click();
    await fixture.whenStable();
    const price = document.querySelector<HTMLInputElement>('#sale-price')!;
    expect(price.value).toBe('350');
    price.value = '300';
    price.dispatchEvent(new Event('input'));
    await fixture.whenStable();
    document.querySelector<HTMLButtonElement>('button[form="store-sale-form"]')!.click();
    await vi.waitFor(() => expect(requests).toContainEqual(['POST', '/api/orders', { productId: 'p1', size: 'M', quantity: 1, unitPrice: 300 }]));
    await vi.waitFor(() => expect(requests.filter(([method]) => method === 'GET').length).toBeGreaterThan(1));
  });

  const openSale = async (fixture: ComponentFixture<Products>, name: string): Promise<void> => {
    (fixture.nativeElement as HTMLElement).querySelector<HTMLButtonElement>(`button[aria-label="Vender en tienda: ${name}"]`)!.click();
    await fixture.whenStable();
  };

  it('empieza cada venta con una unidad, no con lo que se escribió en la prenda anterior', async () => {
    serve([product({ sizes: [{ size: 'M', stock: 5 }] }), product({ id: 'p2', name: 'Short', sizes: [{ size: 'M', stock: 5 }] })]);
    const fixture = TestBed.createComponent(Products);
    await fixture.whenStable();
    await openSale(fixture, 'Blusa blanca');
    const quantity = (): HTMLInputElement => document.querySelector<HTMLInputElement>('#sale-quantity')!;
    quantity().value = '3';
    quantity().dispatchEvent(new Event('input'));
    await fixture.whenStable();
    await openSale(fixture, 'Short');
    expect(quantity().value).toBe('1');
  });

  it('vuelve a leer las existencias cuando se rechaza la venta, y deja el diálogo abierto diciendo por qué', async () => {
    serve([product({ sizes: [{ size: 'M', stock: 1 }] })]);
    const fixture = TestBed.createComponent(Products);
    await fixture.whenStable();
    await openSale(fixture, 'Blusa blanca');
    // Otra persona se llevó la última mientras el diálogo estaba abierto.
    vi.stubGlobal('fetch', async (_url: string, init: RequestInit) => (init.method === 'GET' ? answer({ products: [product({ sizes: [{ size: 'M', stock: 0 }] })], options: [] }) : answer({ error: { code: 'OUT_OF_STOCK' } }, 409)));
    document.querySelector<HTMLButtonElement>('button[form="store-sale-form"]')!.click();
    await vi.waitFor(async () => {
      await fixture.whenStable();
      expect(document.body.textContent).toContain('quedan 0');
    });
    expect(document.body.textContent).toContain('Ya no quedan esas unidades');
  });

  it('centra las acciones, el encabezado y los botones', async () => {
    serve([product()]);
    const fixture = TestBed.createComponent(Products);
    await fixture.whenStable();
    const element = fixture.nativeElement as HTMLElement;
    const heading = Array.from(element.querySelectorAll('th')).at(-1)!;
    expect(heading.textContent?.trim()).toBe('Acciones');
    expect(heading.classList).toContain('text-center');
    expect(element.querySelector('tbody tr td:last-child > div')!.classList).toContain('justify-center');
  });

  it('dibuja una página entera de filas mientras la API no ha dicho cuántas hay', async () => {
    serve([]);
    vi.stubGlobal('fetch', () => new Promise(() => {}));
    const fixture = TestBed.createComponent(Products);
    fixture.detectChanges();
    expect((fixture.nativeElement as HTMLElement).querySelectorAll('tbody tr')).toHaveLength(10);
  });

  it('dibuja el precio y las marcas anunciadas de cada fila en carga', async () => {
    serve([]);
    vi.stubGlobal('fetch', () => new Promise(() => {}));
    TestBed.inject(SkeletonHintsStore).set({ products: { rows: 1, 'rows:0:name': 500, 'rows:0:price': 350, 'rows:0:size': 80, 'rows:0:stock': 2, 'rows:0:published': 1, 'rows:0:featured': 1 } });
    const fixture = TestBed.createComponent(Products);
    fixture.detectChanges();
    const text = (fixture.nativeElement as HTMLElement).querySelector('tbody tr')!.textContent!;
    for (const shown of [`${CURRENCY_SYMBOL} 350.00`, 'Visible', 'Destacado']) expect(text).toContain(shown);
  });

  it('guarda los publicados para la vista previa de la tienda, y ninguno como ejemplo', async () => {
    serve([product({ published: false })]);
    const catalog = TestBed.inject(ProductsService);
    await catalog.load();
    expect(catalog.preview()).toBeNull();
  });

  it('dice que una prenda sin unidades está agotada, no visible', async () => {
    serve([product({ sizes: [{ size: 'M', stock: 0 }] })]);
    const fixture = TestBed.createComponent(Products);
    await fixture.whenStable();
    const state = (fixture.nativeElement as HTMLElement).querySelector('[data-state]')!;
    expect([state.getAttribute('data-state'), state.textContent!.trim()]).toEqual(['soldOut', 'Agotado']);
  });

  it('conserva los agotados en la vista previa de la tienda, como hace la tienda', async () => {
    serve([product(), product({ id: 'p2', sizes: [{ size: 'M', stock: 0 }] })]);
    const catalog = TestBed.inject(ProductsService);
    await catalog.load();
    expect(catalog.preview()!.map((item) => item.id)).toEqual(['p1', 'p2']);
    // Otra respuesta sin volver a configurar el módulo de pruebas.
    vi.stubGlobal('fetch', async () => answer({ products: [product({ sizes: [] })], options: [] }));
    await catalog.load();
    // Todo agotado sigue siendo su catálogo, no productos de muestra.
    expect(catalog.preview()).toHaveLength(1);
  });

  const editor = async (current: AdminProduct | null): Promise<ComponentFixture<ProductEditor>> => {
    await TestBed.inject(ProductsService).load();
    const fixture = TestBed.createComponent(ProductEditor);
    fixture.componentRef.setInput('product', current);
    fixture.componentRef.setInput('visible', true);
    await fixture.whenStable();
    return fixture;
  };

  it('encabeza el editor con su icono y muestra la foto de la prenda, grande cuando se pide', async () => {
    serve([]);
    const fixture = await editor(product());
    expect(document.querySelector('.sa-modal-header sa-icon')).not.toBeNull();
    const photo = document.querySelector<HTMLButtonElement>('button[aria-label="Ver en grande la foto del producto"]')!;
    expect(photo.querySelector('img')?.getAttribute('src')).toBe('https://cdn.test/a.png');
    const preview = fixture.debugElement.queryAll(By.directive(SaMediaPreview)).map((node) => node.componentInstance as SaMediaPreview).find((item) => item.fileName() === 'Blusa blanca')!;
    expect(preview.visible()).toBe(false);
    photo.click();
    await fixture.whenStable();
    expect(preview.visible()).toBe(true);
  });

  it('dice a qué talla pertenece cada foto cuando una prenda tiene varias', async () => {
    serve([]);
    await editor({ ...product(), images: ['https://cdn.test/a.png', 'https://cdn.test/b.png'], sizes: [{ size: 'S', stock: 1 }, { size: 'M', stock: 1 }] });
    expect(document.body.textContent).toContain('Foto 1 · variante S');
    expect(document.body.textContent).toContain('Foto 2 · variante M');
  });

  it('no guarda con un hueco entre las fotos de las tallas, que las pasaría a otra talla', async () => {
    serve([]);
    const fixture = await editor({ ...product(), images: ['https://cdn.test/a.png', '', 'https://cdn.test/c.png'], sizes: [{ size: 'S', stock: 1 }, { size: 'M', stock: 1 }, { size: 'L', stock: 1 }] });
    Array.from(document.querySelectorAll<HTMLButtonElement>('.sa-modal-footer button')).at(-1)!.click();
    await fixture.whenStable();
    expect(fixture.componentInstance.error()).toBe('Falta la foto de la variante M: las fotos van en el orden de las variantes.');
    fixture.destroy();
  });

  it('deja las acciones del editor en el pie de su modal, cada una con su icono, y el pie guarda', async () => {
    serve([]);
    const fixture = await editor(null);
    const footer = Array.from(document.querySelectorAll<HTMLButtonElement>('.sa-modal-footer button'));
    expect(footer.map((button) => button.textContent?.trim())).toEqual(['Cancelar', 'Guardar producto']);
    expect(footer.every((button) => button.querySelector('sa-icon'))).toBe(true);
    footer[1]!.click();
    await fixture.whenStable();
    expect(fixture.componentInstance.error()).toBe('Escribe el nombre del producto.');
    fixture.destroy();
  });

  it('guarda un producto con sus tallas y fotos', async () => {
    serve([]);
    const fixture = await editor(null);
    const form = fixture.componentInstance;
    form.name.set('  Falda  ');
    form.price.set('200');
    form.choose('category', 'c');
    form.setSize(0, { size: 'S', stock: '2' });
    form.setImage(0, 'https://cdn.test/f.png');
    form.published.set(true);
    await form.save();
    const sent = requests.find(([method]) => method === 'PUT');
    expect(sent?.[2]).toEqual({
      product: { name: 'Falda', price: 200, description: '', brandId: null, categoryId: 'c', typeId: null, sizes: [{ size: 'S', stock: 2 }], images: ['https://cdn.test/f.png'], published: true, featured: false },
    });
  });

  // Mientras se edita, otra persona puede comprar: lo vendido no vuelve a la tienda al guardar.
  it('envía lo que vio de cada talla, y muestra el número nuevo en lugar de guardar encima de una venta', async () => {
    let listed = [product({ sizes: [{ size: 'S', stock: 1 }, { size: 'M', stock: 5 }] })];
    serve([]);
    const sent: unknown[] = [];
    vi.stubGlobal('fetch', async (_url: string, init: RequestInit) => {
      if (init.method === 'GET') return answer({ products: listed, options: [] });
      sent.push((JSON.parse(String(init.body)) as { product: AdminProduct }).product.sizes);
      return sent.length === 1 ? answer({ error: { code: 'STOCK_CHANGED' } }, 409) : answer({ id: 'p1' });
    });
    const fixture = await editor(listed[0]!);
    const form = fixture.componentInstance;
    form.name.set('Blusa nueva');
    form.setSize(0, { stock: '3' });
    listed = [product({ sizes: [{ size: 'S', stock: 0 }, { size: 'M', stock: 4 }] })];
    await form.save();
    expect(sent[0]).toEqual([{ size: 'S', stock: 3, from: 'S', was: 1 }, { size: 'M', stock: 5, from: 'M', was: 5 }]);
    expect(form.visible()).toBe(true);
    expect(form.error()).toBe('Las unidades cambiaron mientras editabas. Talla S: quedan 0. Talla M: quedan 4. Revisa y guarda otra vez.');
    expect(form.sizes().map((entry) => entry.stock)).toEqual(['0', '4']);
    expect(form.name()).toBe('Blusa nueva');
    await form.save();
    expect(sent[1]).toEqual([{ size: 'S', stock: 0, from: 'S', was: 0 }, { size: 'M', stock: 4, from: 'M', was: 4 }]);
    expect(form.visible()).toBe(false);
  });

  /** Guarda contra una respuesta de «las unidades cambiaron» y anota las tallas que se mandan. */
  const refused = async (opened: AdminProduct, later: () => Response) => {
    serve([]);
    const sent: unknown[] = [];
    vi.stubGlobal('fetch', async (_url: string, init: RequestInit) => {
      if (init.method === 'GET') return later();
      sent.push((JSON.parse(String(init.body)) as { product: AdminProduct }).product.sizes);
      return sent.length === 1 ? answer({ error: { code: 'STOCK_CHANGED' } }, 409) : answer({ id: 'p1' });
    });
    const fixture = await editor(opened);
    return { form: fixture.componentInstance, sent };
  };

  it('toma las tallas como están ahora cuando una se renombró mientras tanto', async () => {
    const { form, sent } = await refused(product({ sizes: [{ size: 'M', stock: 5 }] }), () => answer({ products: [product({ sizes: [{ size: 'Mediana', stock: 1 }] })], options: [] }));
    await form.save();
    expect(form.error()).toBe('Las unidades cambiaron mientras editabas. La talla M ya no estaba: las tallas quedaron como están ahora. Revisa y guarda otra vez.');
    await form.save();
    expect(sent[1]).toEqual([{ size: 'Mediana', stock: 1, from: 'Mediana', was: 1 }]);
  });

  it('sigue diciendo lo que vio de una talla que se quitó y se volvió a escribir', async () => {
    const { form, sent } = await refused(product({ sizes: [{ size: 'S', stock: 1 }] }), () => answer({ products: [], options: [] }));
    form.removeSize(0);
    form.addSize();
    form.setSize(0, { size: 'S' });
    await form.save();
    expect(sent[0]).toEqual([{ size: 'S', stock: 1, from: 'S', was: 1 }]);
  });

  it('dice que no pudo leer las unidades actuales, en lugar de mostrar las viejas como nuevas', async () => {
    let reads = 0;
    const { form } = await refused(product(), () => (reads++ ? answer({ error: {} }, 500) : answer({ products: [], options: [] })));
    await form.save();
    expect(form.error()).toBe('Las unidades cambiaron mientras editabas. No se pudieron leer las de ahora: guarda otra vez en un momento.');
  });

  it('cuenta como guardado un producto guardado aunque la lista no se pueda volver a leer', async () => {
    serve([]);
    const fixture = await editor(null);
    vi.stubGlobal('fetch', async (_url: string, init: RequestInit) => {
      if (init.method === 'GET') return answer({ error: {} }, 500);
      return answer({ id: 'p1' });
    });
    const form = fixture.componentInstance;
    form.name.set('Falda');
    form.price.set('200');
    await form.save();
    expect(form.error()).toBe('');
    expect(form.visible()).toBe(false);
  });

  it('no descarta unidades escritas sin nombre de talla', async () => {
    serve([]);
    const fixture = await editor(null);
    const form = fixture.componentInstance;
    form.name.set('Falda');
    form.price.set('200');
    form.setSize(0, { stock: '5' });
    await form.save();
    expect(form.error()).toBe('Cada variante necesita su nombre y unidades enteras.');
    form.setSize(0, { size: 'M', stock: '' });
    await form.save();
    expect(form.error()).toBe('Cada variante necesita su nombre y unidades enteras.');
    expect(requests.some(([method]) => method === 'PUT')).toBe(false);
  });

  it('pide lo que falta en lugar de enviarlo', async () => {
    serve([]);
    const fixture = await editor(product());
    const form = fixture.componentInstance;
    form.addSize();
    form.setSize(1, { size: 'm', stock: '1' });
    await form.save();
    expect(form.error()).toBe('Hay una variante repetida.');
    form.removeSize(1);
    form.price.set('');
    await form.save();
    expect(form.error()).toBe('Escribe un precio válido.');
    expect(requests.some(([method]) => method === 'PUT')).toBe(false);
  });

  it('filtra por categoría y por tipo', async () => {
    serve([product(), product({ id: 'p2', name: 'Short', categoryId: 'h', typeId: 's' })]);
    const fixture = TestBed.createComponent(Products);
    await fixture.whenStable();
    await vi.waitFor(() => expect(TestBed.inject(ProductsService).loaded()).toBe(true));
    const page = fixture.componentInstance as unknown as { rows: () => readonly AdminProduct[] };
    fixture.componentInstance.categoryFilter.set('h');
    expect(page.rows().map((row) => row.id)).toEqual(['p2']);
    fixture.componentInstance.categoryFilter.set('');
    fixture.componentInstance.typeFilter.set('t');
    expect(page.rows().map((row) => row.id)).toEqual(['p1']);
  });

  it('muestra las tallas de cada prenda y abre grande su foto desde las acciones', async () => {
    serve([product({ sizes: [{ size: 'S', stock: 1 }, { size: 'M', stock: 2 }] }), product({ id: 'p2', name: 'Short', sizes: [], images: [] })]);
    const fixture = TestBed.createComponent(Products);
    await fixture.whenStable();
    await vi.waitFor(() => expect(TestBed.inject(ProductsService).loaded()).toBe(true));
    await fixture.whenStable();
    const element = fixture.nativeElement as HTMLElement;
    expect(element.querySelector('thead')?.textContent).toContain('Variante');
    expect(element.textContent).toContain('S · M');
    expect(element.querySelector('button[aria-label="Ver foto de Short"]')).toBeNull();
    element.querySelector<HTMLButtonElement>('button[aria-label="Ver foto de Blusa blanca"]')!.click();
    await fixture.whenStable();
    const preview = fixture.debugElement.query(By.directive(SaMediaPreview)).componentInstance as SaMediaPreview;
    expect([preview.visible(), preview.url()]).toEqual([true, 'https://cdn.test/a.png']);
  });

  it('dice que ninguna prenda coincide cuando solo el filtro de marca no deja ninguna', async () => {
    serve([product({ brandId: 'z' })]);
    const fixture = TestBed.createComponent(Products);
    await fixture.whenStable();
    await vi.waitFor(() => expect(TestBed.inject(ProductsService).loaded()).toBe(true));
    fixture.componentInstance.brandFilter.set('nadie');
    await fixture.whenStable();
    expect((fixture.nativeElement as HTMLElement).textContent).toContain('Ningún producto coincide con los filtros.');
  });

  it('elimina una categoría, tipo o marca que nada usa, y dice cuántos usan una ocupada', async () => {
    serve([product({ categoryId: 'c' })]);
    const catalog = TestBed.inject(ProductsService);
    await catalog.load();
    const fixture = TestBed.createComponent(ProductEditor);
    fixture.componentRef.setInput('product', null);
    fixture.componentInstance.visible.set(true);
    await fixture.whenStable();
    fixture.componentInstance.choose('category', 'c');
    await fixture.componentInstance.removeOption('category');
    expect(requests.some(([method]) => method === 'DELETE')).toBe(false);
    expect(fixture.componentInstance.error()).toBe('«Mujer» la usa 1 producto: cámbiale la categoría antes de borrarla.');
    fixture.componentInstance.choose('category', 'libre');
    await fixture.componentInstance.removeOption('category');
    expect(requests.some(([method, url]) => method === 'DELETE' && url === '/api/product-options?id=libre')).toBe(true);
    expect(fixture.componentInstance.selected().category).toBe('');
  });

  // Un diálogo cerrado no cuenta como bloque de la página: no suma separación y las diez filas caben.
  it('no ocupa espacio en la página con sus diálogos cerrados', async () => {
    serve([product()]);
    const fixture = TestBed.createComponent(Products);
    await fixture.whenStable();
    const element = fixture.nativeElement as HTMLElement;
    for (const host of ['__PREFIX__-product-editor', '__PREFIX__-media-decision-dialog', '__PREFIX__-product-editor sa-modal']) expect(element.querySelector(host)!.classList, host).toContain('contents');
  });

  it('pide cada foto solo cuando su fila entra en pantalla', async () => {
    serve([product()]);
    const fixture = TestBed.createComponent(Products);
    await fixture.whenStable();
    await vi.waitFor(() => expect(TestBed.inject(ProductsService).loaded()).toBe(true));
    await fixture.whenStable();
    const element = fixture.nativeElement as HTMLElement;
    expect(element.querySelector('tbody img')!.getAttribute('loading')).toBe('lazy');
  });

  it('filtra por marca, con una opción por marca', async () => {
    serve([product({ brandId: 'z' }), product({ id: 'p2', name: 'Jeans', brand: 'Panda', brandId: 'p' })]);
    const fixture = TestBed.createComponent(Products);
    await fixture.whenStable();
    await vi.waitFor(() => expect(TestBed.inject(ProductsService).loaded()).toBe(true));
    await fixture.whenStable();
    expect((fixture.nativeElement as HTMLElement).querySelector('sa-select[name="brandFilter"]')).not.toBeNull();
    const page = fixture.componentInstance as unknown as { rows: () => readonly AdminProduct[] };
    fixture.componentInstance.brandFilter.set('p');
    expect(page.rows().map((row) => row.id)).toEqual(['p2']);
  });

  it('resume el catálogo y lo filtra por lo que le pasa a cada producto', async () => {
    serve([product({ sizes: [{ size: 'M', stock: 2 }, { size: 'L', stock: 9 }] }), product({ id: 'p2', name: 'Short', published: false, sizes: [] })]);
    const fixture = TestBed.createComponent(Products);
    await fixture.whenStable();
    const element = fixture.nativeElement as HTMLElement;
    expect(Array.from(element.querySelectorAll('.admin-kpi-card')).map((card) => Array.from(card.querySelectorAll('span.truncate')).map((part) => part.textContent!.trim()).join(' | '))).toEqual(['Productos | 2 | 1 visible', 'Ocultos | 1 | No salen en la tienda', 'Unidades | 11 | En todas las variantes', 'Agotados | 1 | 0 con pocas unidades']);
    fixture.componentInstance.stateFilter.set('soldOut');
    await fixture.whenStable();
    expect(element.querySelectorAll('tbody tr')).toHaveLength(1);
    expect(element.querySelector('tbody')!.textContent).toContain('Short');
  });
});
