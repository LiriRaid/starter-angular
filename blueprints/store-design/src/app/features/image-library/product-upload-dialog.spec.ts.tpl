import { TestBed } from '@angular/core/testing';
import { provideHttpData } from '../../data.providers';

import { productFolder } from '@shared/media-library/media-folder';
import { MEDIA_LIBRARY } from '@shared/media-library/media-library';
import { MEDIA_UPLOADER } from '@shared/media-library/media-uploader';
import { ProductsService } from '@shared/products/products.service';
import { ProductUploadDialog } from './product-upload-dialog';
import { AlertService } from '@shared/services/alert.service';

describe('ProductUploadDialog', () => {
  // El catálogo de estas pruebas es el adaptador HTTP: `fetch` contesta como tu API.
  beforeEach(() => TestBed.configureTestingModule({ providers: [provideHttpData()] }));
  const sent: unknown[] = [];
  const upload = vi.fn(async (_photo: Blob, target: { folder: string }) => ({
    status: 'created' as const,
    asset: { id: 'a', bucket: 'product-images' as const, folder: target.folder, path: '', name: '', mimeType: 'image/png', bytes: 1, createdAt: '', url: `https://cdn.test/${target.folder}/a.png` },
  }));

  beforeEach(() => {
    sent.length = 0;
    upload.mockClear();
    vi.stubGlobal('createImageBitmap', vi.fn(async () => ({ width: 100, height: 100, close: vi.fn() })));
    vi.spyOn(HTMLCanvasElement.prototype, 'getContext').mockReturnValue({ drawImage: vi.fn() } as unknown as RenderingContext);
    vi.spyOn(HTMLCanvasElement.prototype, 'toBlob').mockImplementation((callback, type) => callback(new Blob(['x'], { type })));
    vi.stubGlobal('fetch', async (_url: string, init: RequestInit) => {
      if (init.method === 'PUT') sent.push(JSON.parse(String(init.body)));
      // Las categorías tardan, como en una máquina lenta.
      await new Promise((resolve) => setTimeout(resolve, 30));
      return new Response(JSON.stringify({ products: [], options: [{ id: 'c', kind: 'category', name: 'Blusas de Mujer' }] }), { status: 200 });
    });
    TestBed.configureTestingModule({ providers: [{ provide: MEDIA_UPLOADER, useValue: { upload } }] });
  });
  afterEach(() => {
    vi.unstubAllGlobals();
    vi.restoreAllMocks();
  });

  const open = async () => {
    const fixture = TestBed.createComponent(ProductUploadDialog);
    fixture.componentRef.setInput('visible', true);
    await fixture.whenStable();
    // Las categorías llegan por una petición que `whenStable` no espera: sin ellas no hay carpeta.
    await vi.waitFor(() => expect(TestBed.inject(ProductsService).loaded()).toBe(true));
    return fixture.componentInstance;
  };
  const photo = (name: string) => new File(['x'], name, { type: 'image/png' });

  it('names the folder of a category without accents or spaces, and the library without one', () => {
    expect(productFolder('Pantalón de Mujer')).toBe('pantalon-de-mujer');
    expect(productFolder('2x1')).toBe('c-2x1');
    expect(productFolder('')).toBe('library');
  });

  it('keeps its actions in the footer of the modal, each with its icon, and the footer sends', async () => {
    const dialog = await open();
    const footer = Array.from(document.querySelectorAll<HTMLButtonElement>('.sa-modal-footer button'));
    expect(footer.map((button) => button.textContent?.trim())).toEqual(['Cancelar', 'Subir']);
    expect(footer.every((button) => button.querySelector('sa-icon'))).toBe(true);
    footer[1]!.click();
    expect(dialog.error()).toBe('Elige al menos una foto.');
  });

  it('asks for the photos, the category and the price before sending anything', async () => {
    const dialog = await open();
    await dialog.save();
    expect(dialog.error()).toBe('Elige al menos una foto.');
    dialog.files.set([photo('a.png')]);
    await dialog.save();
    expect(dialog.error()).toContain('categoría');
    expect(upload).not.toHaveBeenCalled();
  });

  it('keeps what each photo says when only the failed ones are uploaded again', async () => {
    const dialog = await open();
    const files = [photo('a.png'), photo('b.png'), photo('c.png')];
    dialog.files.set(files);
    ['Uno', 'Dos', 'Tres'].forEach((name, index) => dialog.write(files[index]!, 'name', name));
    dialog.category.set('c');
    dialog.price.set('300');
    const answer = upload.getMockImplementation()!;
    upload.mockImplementation(async (file, target) => {
      if ((file as File).name === 'Tres.webp') throw new Error('offline');
      return answer(file, target);
    });
    await dialog.save();
    expect(dialog.files().map((file) => file.name)).toEqual(['c.png']);
    upload.mockImplementation(answer);
    await dialog.save();
    expect(sent.map((body) => (body as { product: { name: string } }).product.name)).toEqual(['Uno', 'Dos', 'Tres']);
  });

  it('stores each photo in the folder of its category and creates its product', async () => {
    const dialog = await open();
    dialog.files.set([photo('blusa-roja.png'), photo('blusa_azul.png')]);
    dialog.category.set('c');
    dialog.price.set('300');
    await dialog.save();
    expect(upload.mock.calls.map(([, target]) => target)).toEqual([
      { bucket: 'product-images', folder: 'blusas-de-mujer' },
      { bucket: 'product-images', folder: 'blusas-de-mujer' },
    ]);
    expect(sent).toEqual([
      { product: { name: 'blusa roja', description: '', price: 300, brandId: null, categoryId: 'c', typeId: null, sizes: [{ size: 'Única', stock: 1 }], images: ['https://cdn.test/blusas-de-mujer/a.png'], published: false, featured: false } },
      { product: expect.objectContaining({ name: 'blusa azul' }) },
    ]);
    expect(dialog.visible()).toBe(false);
  });

  it('creates the product with its category and its type, in the folder of the type, showing what was picked and how far it goes', async () => {
    const dialog = await open();
    vi.spyOn(TestBed.inject(ProductsService), 'options').mockReturnValue([{ id: 'w', kind: 'category', name: 'Mujer' }, { id: 't', kind: 'type', name: 'Suéteres' }]);
    dialog.files.set([photo('gris.png')]);
    await new Promise((resolve) => setTimeout(resolve));
    dialog.category.set('w');
    dialog.type.set('t');
    dialog.price.set('300');
    const seen: string[] = [];
    const answer = upload.getMockImplementation()!;
    upload.mockImplementation(async (file, target) => {
      seen.push(JSON.stringify(dialog.progress()));
      return answer(file, target);
    });
    await dialog.save();
    expect(seen).toEqual(['{"done":0,"total":1,"step":0.35}']);
    expect(upload.mock.calls[0][1]).toEqual({ bucket: 'product-images', folder: 'sueteres' });
    expect(sent).toEqual([{ product: expect.objectContaining({ categoryId: 'w', typeId: 't' }) }]);
    upload.mockImplementation(answer);
  });

  const chosen = (name: string) => new File(['x'], name, { type: 'image/png', lastModified: 1 });
  const choose = (dialog: ProductUploadDialog, ...names: string[]) => dialog.pick({ target: { files: names.map(chosen), value: '' } } as unknown as Event);
  const names = (dialog: ProductUploadDialog) => dialog.files().map((file) => dialog.entry(file).name);

  it('adds what is chosen to what was already there, names each after its file and lets one be taken out', async () => {
    const dialog = await open();
    choose(dialog, 'Falda azul marino profundo.png');
    expect(names(dialog)).toEqual(['Falda azul marino profundo']);
    choose(dialog, 'falda_gris-de_vuelo.png');
    // La misma foto elegida otra vez no se repite.
    choose(dialog, 'falda_gris-de_vuelo.png');
    expect(names(dialog)).toEqual(['Falda azul marino profundo', 'falda gris de vuelo']);
    dialog.remove(dialog.files()[0]!);
    expect(names(dialog)).toEqual(['falda gris de vuelo']);
  });

  it('gives a name written before choosing to the first photo', async () => {
    const dialog = await open();
    dialog.writeName('Blusa');
    choose(dialog, 'otra.png');
    expect(names(dialog)).toEqual(['Blusa']);
  });

  it('shows a card for each photo, with its own fields and a button to take it out', async () => {
    const dialog = await open();
    choose(dialog, 'a.png', 'b.png');
    await vi.waitFor(() => expect(document.querySelector('#upload-name-1')).not.toBeNull());
    for (const id of ['#upload-type-0', '#upload-brand-1', '#upload-price-1', '#upload-size-0', '#upload-units-1']) expect(document.querySelector(id), id).not.toBeNull();
    expect(document.querySelector('#upload-name')).toBeNull();
    expect(document.querySelectorAll('[data-preview] button[aria-label^="Quitar "]')).toHaveLength(2);
  });

  it('creates each garment with its own data, and with the common one where it says nothing', async () => {
    const dialog = await open();
    choose(dialog, 'a.png', 'b.png');
    const [, second] = dialog.files();
    dialog.category.set('c');
    dialog.type.set('t');
    dialog.price.set('300');
    dialog.write(second!, 'type', 'x');
    dialog.write(second!, 'brand', 'm');
    dialog.write(second!, 'price', '450');
    dialog.write(second!, 'size', 'L');
    await dialog.save();
    expect(sent.map((body) => (body as { product: unknown }).product)).toEqual([
      expect.objectContaining({ name: 'a', typeId: 't', brandId: null, price: 300, sizes: [{ size: 'Única', stock: 1 }] }),
      expect.objectContaining({ name: 'b', typeId: 'x', brandId: 'm', price: 450, sizes: [{ size: 'L', stock: 1 }] }),
    ]);
  });

  it('creates what was chosen when the upload started, whatever is touched meanwhile', async () => {
    const dialog = await open();
    choose(dialog, 'a.png', 'b.png');
    const [first, second] = dialog.files();
    dialog.category.set('c');
    dialog.price.set('300');
    dialog.write(second!, 'price', '450');
    const answer = upload.getMockImplementation()!;
    upload.mockImplementationOnce(async (file, target) => {
      dialog.remove(second!);
      dialog.write(first!, 'name', 'otro');
      return answer(file, target);
    });
    await dialog.save();
    expect(sent.map((body) => (body as { product: unknown }).product)).toEqual([expect.objectContaining({ name: 'a', price: 300 }), expect.objectContaining({ name: 'b', price: 450 })]);
  });

  it('shows in the common fields what the only photo left had of its own', async () => {
    const dialog = await open();
    choose(dialog, 'a.png', 'b.png');
    const [first, second] = dialog.files();
    dialog.write(first!, 'price', '500');
    dialog.write(first!, 'brand', 'm');
    dialog.remove(second!);
    expect([dialog.price(), dialog.brand()]).toEqual(['500', 'm']);
    dialog.price.set('250');
    expect(dialog.entry(first!)).toMatchObject({ name: 'a', price: '250' });
  });

  it('does not give the name written before choosing to a later photo', async () => {
    const dialog = await open();
    dialog.writeName('Falda roja');
    choose(dialog, 'a.png');
    dialog.remove(dialog.files()[0]!);
    choose(dialog, 'b.png');
    expect(names(dialog)).toEqual(['b']);
  });

  const existing = (id: string, url: string) => ({
    status: 'exists' as const,
    asset: { id, bucket: 'product-images' as const, folder: 'blusas', path: '', name: 'Blusa vieja', mimeType: 'image/webp', bytes: 1, createdAt: '', url },
  });

  it('shows a photo nobody uses as new: with the name and the folder of the garment', async () => {
    const remove = vi.fn(async () => undefined);
    TestBed.overrideProvider(MEDIA_LIBRARY, { useValue: { list: vi.fn(), remove } });
    const dialog = await open();
    upload.mockResolvedValueOnce(existing('old', 'https://cdn.test/blusas/a.png') as never);
    dialog.files.set([photo('a.png')]);
    dialog.writeName('Top rosa con nudo 2.0');
    dialog.category.set('c');
    dialog.price.set('220');
    await dialog.save();
    expect(remove).toHaveBeenCalledWith('old');
    expect(upload).toHaveBeenCalledTimes(2);
    expect((upload.mock.calls[1]![0] as File).name).toBe('Top rosa con nudo 2.0.webp');
    expect(sent).toEqual([{ product: expect.objectContaining({ images: ['https://cdn.test/blusas-de-mujer/a.png'] }) }]);
  });

  it('keeps a photo the site still uses, and does not create a second garment with the photo of another', async () => {
    const remove = vi.fn(async () => {
      throw new Error('in use');
    });
    TestBed.overrideProvider(MEDIA_LIBRARY, { useValue: { list: vi.fn(), remove } });
    const dialog = await open();
    upload.mockResolvedValueOnce(existing('site', 'https://cdn.test/blusas/a.png') as never);
    dialog.files.set([photo('a.png')]);
    dialog.category.set('c');
    dialog.price.set('220');
    await dialog.save();
    expect(sent).toEqual([{ product: expect.objectContaining({ images: ['https://cdn.test/blusas/a.png'] }) }]);
    // La foto de otro producto: se dice cuál y no se crea nada.
    sent.length = 0;
    remove.mockClear();
    vi.spyOn(TestBed.inject(ProductsService), 'products').mockReturnValue([{ name: 'Blusa rosa', images: ['https://cdn.test/blusas/a.png'] }] as never);
    upload.mockResolvedValueOnce(existing('used', 'https://cdn.test/blusas/a.png') as never);
    dialog.visible.set(true);
    await vi.waitFor(() => expect(dialog.files()).toEqual([]));
    dialog.files.set([photo('a.png')]);
    dialog.category.set('c');
    dialog.price.set('220');
    await dialog.save();
    expect(sent).toEqual([]);
    expect(remove).not.toHaveBeenCalled();
    expect(dialog.error()).toContain('«Blusa rosa»');
  });

  it('creates nothing when the unused photo was taken out and saving it again fails', async () => {
    TestBed.overrideProvider(MEDIA_LIBRARY, { useValue: { list: vi.fn(), remove: vi.fn(async () => undefined) } });
    const dialog = await open();
    upload.mockResolvedValueOnce(existing('old', 'https://cdn.test/blusas/a.png') as never).mockRejectedValueOnce(new Error('sin red'));
    dialog.files.set([photo('a.png')]);
    dialog.category.set('c');
    dialog.price.set('220');
    await dialog.save();
    expect(sent).toEqual([]);
    expect(dialog.files()).toHaveLength(1);
  });

  it('brings the data of the only photo that failed to the fields on screen', async () => {
    const dialog = await open();
    const [first, second] = [photo('a.png'), photo('b.png')];
    dialog.files.set([first, second]);
    dialog.category.set('c');
    dialog.price.set('220');
    dialog.write(second, 'price', '300');
    const answer = upload.getMockImplementation()!;
    upload.mockImplementation(async (file, target) => {
      if ((file as File).name === 'b.webp') throw new Error('sin red');
      return answer(file, target);
    });
    await dialog.save();
    upload.mockImplementation(answer);
    expect(dialog.price()).toBe('300');
    dialog.price.set('350');
    expect(dialog.entry(second).price).toBe('350');
  });

  it('does not create two garments from the same photo chosen twice', async () => {
    TestBed.overrideProvider(MEDIA_LIBRARY, { useValue: { list: vi.fn(), remove: vi.fn() } });
    const dialog = await open();
    const same = existing('new', 'https://cdn.test/blusas-de-mujer/a.png');
    upload
      .mockResolvedValueOnce({ ...same, status: 'created' } as never)
      .mockResolvedValueOnce(same as never);
    dialog.files.set([photo('blusa.png'), photo('blusa (copia).png')]);
    dialog.category.set('c');
    dialog.price.set('220');
    await dialog.save();
    expect(sent).toHaveLength(1);
    expect(dialog.error()).toContain('«blusa»');
  });

  it('opens blank again after being used', async () => {
    const dialog = await open();
    choose(dialog, 'a.png');
    dialog.category.set('c');
    dialog.type.set('t');
    dialog.brand.set('m');
    dialog.price.set('450');
    dialog.size.set('L');
    dialog.units.set('5');
    dialog.published.set(true);
    dialog.visible.set(false);
    await new Promise((resolve) => setTimeout(resolve));
    dialog.visible.set(true);
    await vi.waitFor(() => expect(dialog.files()).toEqual([]));
    expect([dialog.category(), dialog.type(), dialog.brand(), dialog.price(), dialog.size(), dialog.units(), dialog.published()]).toEqual(['', '', '', '', 'Única', '1', false]);
  });

  it('gives the product its brand, chosen or written on the spot', async () => {
    const dialog = await open();
    const added = vi.spyOn(TestBed.inject(ProductsService), 'addOption').mockResolvedValue({ id: 'm', kind: 'brand', name: 'Lovito' });
    expect(document.querySelector('#upload-brand')).not.toBeNull();
    dialog.newBrand.set('Lovito');
    await dialog.addBrand();
    expect(added).toHaveBeenCalledWith('brand', 'Lovito');
    expect(dialog.brand()).toBe('m');
    expect(dialog.newBrand()).toBe('');
    dialog.files.set([photo('falda.png')]);
    dialog.category.set('c');
    dialog.price.set('300');
    await dialog.save();
    expect(sent).toEqual([{ product: expect.objectContaining({ brandId: 'm' }) }]);
  });

  it('adds the written type with Enter instead of uploading, and forgets it when it opens again', async () => {
    const dialog = await open();
    const added = vi.spyOn(TestBed.inject(ProductsService), 'addOption').mockResolvedValue({ id: 't', kind: 'type', name: 'Shorts' });
    dialog.files.set([photo('short.png')]);
    dialog.newType.set('Shorts');
    const field = document.querySelector<HTMLInputElement>('#upload-new-type')!;
    const event = new KeyboardEvent('keydown', { key: 'Enter', bubbles: true, cancelable: true });
    field.dispatchEvent(event);
    await vi.waitFor(() => expect(dialog.type()).toBe('t'));
    expect(event.defaultPrevented).toBe(true);
    expect(added).toHaveBeenCalledWith('type', 'Shorts');
    expect(upload).not.toHaveBeenCalled();
    dialog.visible.set(false);
    await new Promise((resolve) => setTimeout(resolve));
    dialog.visible.set(true);
    await vi.waitFor(() => expect(dialog.type()).toBe(''));
  });

  it('creates a hidden product without sizes when the size is left empty, and says it went well', async () => {
    const dialog = await open();
    const shown = vi.spyOn(TestBed.inject(AlertService), 'showSuccess');
    dialog.files.set([photo('falda.png')]);
    dialog.category.set('c');
    dialog.price.set('300');
    dialog.size.set('  ');
    await dialog.save();
    expect(sent).toEqual([{ product: expect.objectContaining({ sizes: [], published: false }) }]);
    expect(shown).toHaveBeenCalledWith('Subida completa', '1 producto creado');
    expect(document.querySelector('[data-no-size]')?.textContent).toContain('sin unidades');
    expect(document.querySelector<HTMLInputElement>('#upload-units')?.readOnly).toBe(true);
  });

  it('does not show in the store a product without a size, and warns', async () => {
    const dialog = await open();
    const warned = vi.spyOn(TestBed.inject(AlertService), 'showWarning');
    dialog.files.set([photo('falda.png')]);
    dialog.category.set('c');
    dialog.price.set('300');
    dialog.size.set('');
    dialog.published.set(true);
    await dialog.save();
    expect(dialog.error()).toContain('escribe la variante');
    expect(warned).toHaveBeenCalled();
    expect(upload).not.toHaveBeenCalled();
  });
});
