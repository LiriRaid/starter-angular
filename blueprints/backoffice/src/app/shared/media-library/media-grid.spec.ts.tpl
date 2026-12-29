import { signal, type WritableSignal } from '@angular/core';
import { TestBed, type ComponentFixture } from '@angular/core/testing';
import { SaInput, SaMediaPreview } from '@shared/components';
import { By } from '@angular/platform-browser';

import { MEDIA_SITE_PAGES, type MediaSitePage } from '@shared/media-library/media-folder';
import { MEDIA_LIBRARY, type MediaLibrary, type MediaListQuery, type MediaPage, type MediaSummary } from '@shared/media-library/media-library';
import { ProductsService } from '@shared/products/products.service';
import type { MediaAsset } from '@shared/media-library/media-uploader';
import { SkeletonHintsStore } from '@core/skeleton/skeleton-hints.store';
import { MediaGrid } from './media-grid';

const DEFAULT_PAGES: readonly MediaSitePage[] = [
  { name: 'Inicio', slug: 'home' },
  { name: 'Novedades', slug: 'new-arrivals' },
  { name: 'Tienda', slug: 'store' },
  { name: 'Nosotros', slug: 'about' },
];

const asset = (n: number, folder = 'home'): MediaAsset => ({
  id: `id-${n}`, bucket: 'site-images', folder, path: `${folder}/${n}.webp`, name: `foto-${n}`, mimeType: 'image/webp', bytes: 2048 * n,
  createdAt: `2026-12-2${n}T00:00:00Z`, url: `https://cdn.test/${folder}/${n}.webp`,
});

describe('MediaGrid', () => {
  let fixture: ComponentFixture<MediaGrid>;
  let asked: MediaListQuery[];
  let answer: (query: MediaListQuery) => Promise<MediaPage>;
  let pages: WritableSignal<readonly MediaSitePage[]>;
  let totals: MediaSummary | null;
  const chipLabels = (): (string | undefined)[] =>
    Array.from(element().querySelectorAll('[data-media-folders] button')).map((chip) => chip.textContent?.trim());

  const element = (): HTMLElement => fixture.nativeElement as HTMLElement;
  const tiles = (): HTMLElement[] => Array.from(element().querySelectorAll<HTMLElement>('[data-media-tile]'));
  const button = (label: string): HTMLButtonElement | undefined =>
    Array.from(element().querySelectorAll<HTMLButtonElement>('button')).find((candidate) => candidate.textContent?.trim() === label);

  const render = async (inputs: Record<string, unknown> = {}): Promise<void> => {
    const library: MediaLibrary = { list: (query) => (asked.push(query), answer(query)), remove: async () => undefined, summary: async () => totals ?? Promise.reject(new Error('sin totales')) };
    TestBed.configureTestingModule({
      providers: [
        { provide: MEDIA_LIBRARY, useValue: library },
        { provide: MEDIA_SITE_PAGES, useValue: pages },
      ],
    });
    fixture = TestBed.createComponent(MediaGrid);
    for (const [key, value] of Object.entries(inputs)) fixture.componentRef.setInput(key, value);
    await fixture.whenStable();
  };
  const search = async (text: string): Promise<void> => {
    vi.useFakeTimers();
    (fixture.debugElement.query(By.directive(SaInput)).componentInstance as SaInput).valueChange.emit(text);
    vi.advanceTimersByTime(400);
    vi.useRealTimers();
    await fixture.whenStable();
  };

  beforeEach(() => {
    asked = [];
    pages = signal(DEFAULT_PAGES);
    totals = null;
    answer = async () => ({ assets: [asset(1), asset(2)], next: null });
  });

  it('muestra la primera página de las imágenes del sitio, las más nuevas primero, con un nombre en cada una', async () => {
    await render();
    expect(asked).toEqual([{ bucket: 'site-images', folder: undefined, text: '', cursor: null, limit: 24 }]);
    expect(tiles().map((tile) => tile.textContent)).toEqual([expect.stringContaining('foto-1'), expect.stringContaining('foto-2')]);
    expect(element().querySelector('img')?.getAttribute('src')).toBe('https://cdn.test/home/1.webp');
  });

  it('muestra cada imagen en grande cuando se pide su vista previa, sin elegirla', async () => {
    await render({ mode: 'pick' });
    let picked = 0;
    fixture.componentInstance.picked.subscribe(() => picked++);
    element().querySelector<HTMLButtonElement>('button[aria-label="Ver foto-1"]')!.click();
    await fixture.whenStable();
    const preview = fixture.debugElement.query(By.directive(SaMediaPreview)).componentInstance as SaMediaPreview;
    expect([preview.visible(), preview.url(), preview.fileName()]).toEqual([true, 'https://cdn.test/home/1.webp', 'foto-1']);
    expect(picked).toBe(0);
  });

  it('pide la carpeta del filtro, también en la biblioteca de productos, con sus propias etiquetas de carpeta', async () => {
    await render({ folder: 'store' });
    expect(asked[0].folder).toBe('store');
    asked = [];
    fixture.componentRef.setInput('bucket', 'product-images');
    fixture.componentRef.setInput('folder', 'blusas');
    await fixture.whenStable();
    expect(asked.at(-1)).toEqual({ bucket: 'product-images', folder: 'blusas', text: '', cursor: null, limit: 24 });
    expect(element().querySelector('[data-media-folders]')?.textContent).toContain('Sin categoría');
  });

  it('dice que aún no hay nada cuando la biblioteca está vacía, y lo dice distinto cuando una búsqueda no encuentra nada', async () => {
    answer = async () => ({ assets: [], next: null });
    await render();
    expect(element().querySelector('[data-media-empty]')?.textContent).toContain('Todavía no hay imágenes');
    await search('logo');
    expect(element().querySelector('[data-media-empty]')?.textContent).toContain('Ninguna imagen coincide');
  });

  it('carga la página siguiente con el cursor de la anterior y oculta el botón al final', async () => {
    answer = async (query) =>
      query.cursor ? { assets: [asset(3)], next: null } : { assets: [asset(1), asset(2)], next: '2026-12-22T00:00:00Z' };
    await render();
    expect(tiles()).toHaveLength(2);
    button('Cargar más')!.click();
    await fixture.whenStable();
    expect(asked[1].cursor).toBe('2026-12-22T00:00:00Z');
    expect(tiles()).toHaveLength(3);
    expect(button('Cargar más')).toBeUndefined();
  });

  it('busca por nombre desde el principio de la lista cuando la persona deja de escribir', async () => {
    await render();
    await search('  logo ');
    expect(asked.at(-1)).toEqual({ bucket: 'site-images', folder: undefined, text: 'logo', cursor: null, limit: 24 });
  });

  it('filtra por carpeta con un chip y quita el filtro con «Todas»', async () => {
    await render();
    const chip = (label: string): HTMLButtonElement | undefined =>
      Array.from(element().querySelectorAll<HTMLButtonElement>('[data-media-folders] button')).find((candidate) => candidate.textContent?.trim() === label);
    expect(chip('Todas')!.getAttribute('aria-pressed')).toBe('true');
    chip('Tienda')!.click();
    await fixture.whenStable();
    expect(asked.at(-1)!.folder).toBe('store');
    expect(chip('Tienda')!.getAttribute('aria-pressed')).toBe('true');
    chip('Todas')!.click();
    await fixture.whenStable();
    expect(asked.at(-1)!.folder).toBeUndefined();
  });

  it('ofrece primero las carpetas fijas y luego las páginas como las tiene el diseño, en su orden y con sus nombres', async () => {
    pages.set([
      { name: 'Inicio', slug: 'home' },
      { name: 'Novedades', slug: 'new-arrivals' },
      { name: 'Tienda', slug: 'store' },
    ]);
    await render();
    expect(chipLabels()).toEqual(['Todas', 'Logo', 'Marcas', 'Colecciones', 'Inicio', 'Novedades', 'Tienda']);
  });

  it('sigue a una página que se renombra, se mueve o se elimina sin volver a preguntar a la biblioteca', async () => {
    await render();
    expect(chipLabels()).toContain('Nosotros');
    pages.set([
      { name: 'Boutique', slug: 'store' },
      { name: 'Inicio', slug: 'home' },
    ]);
    await fixture.whenStable();
    expect(chipLabels()).toEqual(['Todas', 'Logo', 'Marcas', 'Colecciones', 'Boutique', 'Inicio']);
    expect(asked).toHaveLength(1);
  });

  it('nombra cada imagen por la página de su carpeta', async () => {
    answer = async () => ({ assets: [asset(1, 'store'), asset(2, 'logo'), asset(3, 'promos')], next: null });
    await render();
    const captions = tiles().map((tile) => tile.textContent);
    expect(captions[0]).toContain('Tienda ·');
    expect(captions[1]).toContain('Logo ·');
    expect(captions[2]).toContain('promos ·');
  });

  it('marca las imágenes que algo usa, y solo esas', async () => {
    answer = async () => ({ assets: [{ ...asset(1), inUse: true }, { ...asset(2), inUse: false }, asset(3)], next: null });
    await render();
    expect(tiles().map((tile) => !!tile.querySelector('[data-media-in-use]'))).toEqual([true, false, false]);
    expect(tiles()[0]?.querySelector('[data-media-in-use]')?.textContent).toContain('En uso');
    // La marca va encima de la miniatura, no en una línea aparte.
    expect(tiles()[0]?.querySelector('[data-media-in-use]')?.parentElement?.querySelector('img')).not.toBeNull();
    fixture.componentRef.setInput('mode', 'manage');
    await fixture.whenStable();
    expect(tiles()[0]?.querySelector('[data-media-in-use]')?.parentElement?.querySelector('img')).not.toBeNull();
  });

  it('dice qué imagen se eligió al escoger, y cuál eliminar al administrar', async () => {
    await render();
    const picked: string[] = [];
    fixture.componentInstance.picked.subscribe((chosen) => picked.push(chosen.id));
    element().querySelector<HTMLButtonElement>('[data-media-pick]')!.click();
    expect(picked).toEqual(['id-1']);
    expect(element().querySelector('[data-media-remove]')).toBeNull();

    fixture.componentRef.setInput('mode', 'manage');
    await fixture.whenStable();
    const removals: string[] = [];
    fixture.componentInstance.removeRequested.subscribe((chosen) => removals.push(chosen.id));
    element().querySelectorAll<HTMLButtonElement>('[data-media-remove] button')[1].click();
    expect(removals).toEqual(['id-2']);
    // El botón de borrar ocupa todo el ancho de su tarjeta.
    expect(element().querySelector('[data-media-remove] sa-button')?.classList.contains('w-full')).toBe(true);
    expect(element().querySelector('[data-media-pick]')).toBeNull();
  });

  it('dice que la biblioteca no se pudo cargar y lo intenta de nuevo', async () => {
    answer = async () => {
      throw new Error('boom');
    };
    await render();
    expect(element().querySelector('[role="alert"]')?.textContent).toContain('No se pudo cargar la biblioteca');
    answer = async () => ({ assets: [asset(1)], next: null });
    button('Reintentar')!.click();
    await fixture.whenStable();
    expect(tiles()).toHaveLength(1);
    expect(element().querySelector('[role="alert"]')).toBeNull();
  });

  it('ignora una respuesta lenta de una búsqueda que ya no es la actual', async () => {
    let release!: () => void;
    answer = (query) =>
      query.text === 'viejo'
        ? new Promise((resolve) => (release = () => resolve({ assets: [asset(9)], next: null })))
        : Promise.resolve({ assets: [asset(1)], next: null });
    await render();
    await search('viejo');
    await search('nuevo');
    release();
    await fixture.whenStable();
    expect(tiles().map((tile) => tile.textContent)).toEqual([expect.stringContaining('foto-1')]);
  });

  it('quita una imagen de la lista sin volver a pedirla', async () => {
    await render();
    fixture.componentInstance.drop('id-1');
    await fixture.whenStable();
    expect(tiles()).toHaveLength(1);
    expect(asked).toHaveLength(1);
  });

  it('conserva las imágenes ya cargadas cuando falla la página siguiente, y vuelve a intentarla', async () => {
    let failNext = true;
    answer = async (query) => {
      if (!query.cursor) return { assets: [asset(1), asset(2)], next: '2026-12-22T00:00:00Z' };
      if (failNext) throw new Error('boom');
      return { assets: [asset(3)], next: null };
    };
    await render();
    button('Cargar más')!.click();
    await fixture.whenStable();
    expect(tiles()).toHaveLength(2);
    expect(element().querySelector('[role="alert"]')?.textContent).toContain('No se pudieron cargar más');
    failNext = false;
    button('Reintentar')!.click();
    await fixture.whenStable();
    expect(asked.at(-1)!.cursor).toBe('2026-12-22T00:00:00Z');
    expect(tiles()).toHaveLength(3);
    expect(element().querySelector('[role="alert"]')).toBeNull();
  });

  it('no ofrece más páginas mientras una búsqueda nueva espera a ejecutarse, así nunca se mezcla el cursor viejo con el texto nuevo', async () => {
    answer = async () => ({ assets: [asset(1)], next: '2026-12-22T00:00:00Z' });
    await render();
    expect(button('Cargar más')).toBeDefined();
    vi.useFakeTimers();
    (fixture.debugElement.query(By.directive(SaInput)).componentInstance as SaInput).valueChange.emit('logo');
    fixture.detectChanges();
    vi.useRealTimers();
    expect(button('Cargar más')).toBeUndefined();
  });

  it('ofrece una etiqueta para la carpeta de cada imagen cargada, incluso una que la página no conoce', async () => {
    answer = async () => ({ assets: [asset(1, 'promos')], next: null });
    await render();
    expect(chipLabels()).toEqual(['Todas', 'Logo', 'Marcas', 'Colecciones', 'Inicio', 'Novedades', 'Tienda', 'Nosotros', 'promos']);
  });

  it('vuelve a pedir desde el principio cuando se elimina la última imagen de la lista y hay más', async () => {
    answer = async () => ({ assets: [asset(1)], next: '2026-12-22T00:00:00Z' });
    await render();
    fixture.componentInstance.drop('id-1');
    await fixture.whenStable();
    expect(asked).toHaveLength(2);
    expect(asked[1].cursor).toBeNull();
  });

  it('pide lo que le falta a la última fila, para que no quede medio vacía mientras haya más', async () => {
    answer = async (query) =>
      query.cursor ? { assets: [asset(4), asset(5)], next: '2026-12-21T00:00:00Z' } : { assets: [asset(1), asset(2), asset(3)], next: '2026-12-23T00:00:00Z' };
    await render();
    fixture.componentInstance.columns.set(5);
    await fixture.whenStable();
    expect(asked[1]).toMatchObject({ cursor: '2026-12-23T00:00:00Z', limit: 2 });
    expect(tiles()).toHaveLength(5);
    expect(asked).toHaveLength(2);
    // «Cargar más» pide filas enteras.
    button('Cargar más')!.click();
    await fixture.whenStable();
    expect(asked[2].limit).toBe(25);
  });

  it('ofrece los tipos de prenda como carpetas, en orden alfabético, nunca las categorías', async () => {
    const options = signal([
      { id: 'c', kind: 'category', name: 'Mujer' }, { id: 't1', kind: 'type', name: 'Vestidos' }, { id: 't2', kind: 'type', name: 'Blusas' }, { id: 't3', kind: 'type', name: 'Tops' },
    ]);
    TestBed.configureTestingModule({ providers: [{ provide: ProductsService, useValue: { options, loaded: () => true, load: async () => undefined } }] });
    answer = async () => ({ assets: [], next: null });
    await render({ bucket: 'product-images' });
    expect(chipLabels()).toEqual(['Todas', 'Blusas', 'Tops', 'Vestidos', 'Sin categoría']);
  });

  it('muestra el ojo de una imagen cuando el puntero está encima, y siempre en una pantalla táctil', async () => {
    await render({ mode: 'manage' });
    const eye = element().querySelector('button[aria-label="Ver foto-1"]')!.closest('span.absolute')!;
    expect(tiles()[0]!.classList).toContain('group');
    for (const name of ['opacity-0', 'group-hover:opacity-100', 'focus-within:opacity-100', '[@media(hover:none)]:opacity-100']) expect(eye.classList, name).toContain(name);
  });

  it('muestra las imágenes en la región que dibujó su hueco, así una foto lenta conserva su barra', async () => {
    await render();
    const thumb = tiles()[0]!.querySelector('img')!.parentElement!;
    expect(thumb.matches('.sa-skr [data-sk-dynamic][data-sk-box]')).toBe(true);
    expect(element().querySelector('.sa-skr .sa-skr')).toBeNull();
  });

  it('dibuja tantas fichas como tiene de verdad la carpeta elegida, y ninguna si está vacía', async () => {
    answer = () => new Promise(() => undefined);
    totals = { site: 5, products: 0, bytes: 0, folders: 1, perFolder: { 'site-images/home': 3 } };
    await render({ folder: 'home' });
    expect(element().querySelectorAll('[data-sk-row]')).toHaveLength(3);
    fixture.componentRef.setInput('folder', 'store');
    await fixture.whenStable();
    expect(element().querySelectorAll('[data-sk-row]')).toHaveLength(0);
  });

  it('dibuja tantas fichas como dice la biblioteca que tiene mientras carga la primera página', async () => {
    answer = () => new Promise(() => undefined);
    await render();
    TestBed.inject(SkeletonHintsStore).set({ images: { summary: 1, 'summary:0:site': 3, 'summary:0:products': 90 } });
    await fixture.whenStable();
    expect(element().querySelectorAll('[data-sk-row]')).toHaveLength(3);
    fixture.componentRef.setInput('bucket', 'product-images');
    await fixture.whenStable();
    // La primera página trae 24: nunca se dibujan más.
    expect(element().querySelectorAll('[data-sk-row]')).toHaveLength(24);
  });
});
