import { TestBed, type ComponentFixture } from '@angular/core/testing';

import { signal } from '@angular/core';
import { MEDIA_SITE_PAGES } from '@shared/media-library/media-folder';
import { MEDIA_LIBRARY, type MediaLibrary, type MediaListQuery } from '@shared/media-library/media-library';
import type { MediaAsset } from '@shared/media-library/media-uploader';
import { MediaPickerDialog } from './media-picker-dialog';

const asset = (n: number): MediaAsset => ({
  id: `id-${n}`, bucket: 'site-images', folder: 'store', path: `store/${n}.webp`, name: `foto-${n}`, mimeType: 'image/webp', bytes: 2048,
  createdAt: '2026-12-21T00:00:00Z', url: `https://cdn.test/store/${n}.webp`,
});

/** Las páginas de un sitio publicado: en un backoffice para ecommerce las da el diseño de la tienda. */
const SITE_PAGES = signal([
  { name: 'Inicio', slug: 'home' },
  { name: 'Novedades', slug: 'new-arrivals' },
  { name: 'Tienda', slug: 'store' },
  { name: 'Ofertas', slug: 'ofertas' },
]);

describe('MediaPickerDialog', () => {
  let fixture: ComponentFixture<MediaPickerDialog>;
  let asked: MediaListQuery[];

  const dialog = (): HTMLElement | null => document.querySelector('[role="dialog"]');

  const open = async (folder: string | null = 'store'): Promise<void> => {
    fixture.componentRef.setInput('folder', folder);
    fixture.componentRef.setInput('visible', true);
    fixture.detectChanges();
    await fixture.whenStable();
    // La lista llega de forma asíncrona: se espera a que se pinten las imágenes.
    await vi.waitFor(() => expect(dialog()?.querySelectorAll('[data-media-pick]').length).toBeGreaterThan(0));
  };

  beforeEach(async () => {
    asked = [];
    const library: MediaLibrary = {
      list: async (query) => (asked.push(query), { assets: [asset(1), asset(2)], next: null }),
      remove: async () => undefined,
    };
    await TestBed.configureTestingModule({ imports: [MediaPickerDialog], providers: [{ provide: MEDIA_LIBRARY, useValue: library }, { provide: MEDIA_SITE_PAGES, useValue: SITE_PAGES }] }).compileComponents();
    fixture = TestBed.createComponent(MediaPickerDialog);
    document.body.appendChild(fixture.nativeElement as HTMLElement);
    await fixture.whenStable();
  });
  afterEach(() => fixture.destroy());

  it('no pide la biblioteca hasta que se abre', () => {
    expect(asked).toEqual([]);
    expect(dialog()).toBeNull();
  });

  it('abre en la carpeta del campo, con todas las imágenes del sitio a una etiqueta de distancia', async () => {
    await open('store');
    expect(asked[0]).toMatchObject({ bucket: 'site-images', folder: 'store' });
    expect(dialog()?.textContent).toContain('Elegir de la biblioteca');
    expect(dialog()?.querySelectorAll('[data-media-pick]')).toHaveLength(2);
    const chips = Array.from(dialog()!.querySelectorAll('[data-media-folders] button')).map((chip) => chip.textContent?.trim());
    expect(chips).toContain('Todas');
    expect(chips).toContain('Tienda');
  });

  it('queda fija en el centro: no se puede arrastrar ni cambiar de tamaño', async () => {
    await open();
    expect(dialog()?.classList.contains('sa-modal--fixed')).toBe(true);
    expect(dialog()?.querySelector('.sa-modal-resize-handle')).toBeNull();
  });

  it('ofrece una etiqueta por cada página del diseño, con el nombre que tiene allí', async () => {
    await open('ofertas');
    const chips = Array.from(dialog()!.querySelectorAll('[data-media-folders] button')).map((chip) => chip.textContent?.trim());
    expect(chips).toContain('Ofertas');
    expect(chips).toContain('Novedades');
  });

  it('entrega la imagen elegida y se cierra, sin subir nada', async () => {
    await open();
    const chosen: MediaAsset[] = [];
    fixture.componentInstance.picked.subscribe((picked) => chosen.push(picked));
    dialog()!.querySelectorAll<HTMLButtonElement>('[data-media-pick]')[1].click();
    fixture.detectChanges();
    expect(chosen.map((picked) => picked.id)).toEqual(['id-2']);
    expect(fixture.componentInstance.visible()).toBe(false);
  });

  it('se cierra con el botón de cerrar sin elegir nada', async () => {
    await open();
    const chosen: MediaAsset[] = [];
    fixture.componentInstance.picked.subscribe((picked) => chosen.push(picked));
    dialog()!.querySelector<HTMLButtonElement>('button[aria-label="Cerrar"]')!.click();
    fixture.detectChanges();
    expect(chosen).toEqual([]);
    expect(fixture.componentInstance.visible()).toBe(false);
  });
});
