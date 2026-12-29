import { TestBed, type ComponentFixture } from '@angular/core/testing';
import { provideHttpData } from '../../data.providers';

import { MEDIA_LIBRARY, MediaInUseError, type MediaLibrary, type MediaListQuery } from '@shared/media-library/media-library';
import { MEDIA_UPLOADER, type MediaAsset, type MediaUploadResult, type MediaUploadTarget, type MediaUploader } from '@shared/media-library/media-uploader';
import { SaSelect } from '@shared/components';
import { By } from '@angular/platform-browser';
import { ImageLibrary } from './image-library';

const asset = (n: number): MediaAsset => ({
  id: `id-${n}`, bucket: 'site-images', folder: 'home', path: `home/${n}.webp`, name: `foto-${n}`, mimeType: 'image/webp', bytes: 2048,
  createdAt: '2026-12-21T00:00:00Z', url: `https://cdn.test/home/${n}.webp`,
});

describe('ImageLibrary', () => {
  // El catálogo de estas pruebas es el adaptador HTTP: `fetch` contesta como tu API.
  beforeEach(() => TestBed.configureTestingModule({ providers: [provideHttpData()] }));
  let fixture: ComponentFixture<ImageLibrary>;
  let asked: MediaListQuery[];
  let removed: string[];
  let listed: MediaAsset[];
  let removeOutcome: () => Promise<void>;
  let uploads: { name: string; target: MediaUploadTarget }[];
  let uploadAnswer: (name: string) => Promise<MediaUploadResult>;

  const element = (): HTMLElement => fixture.nativeElement as HTMLElement;
  const button = (label: string, root: ParentNode = document): HTMLButtonElement | undefined =>
    Array.from(root.querySelectorAll<HTMLButtonElement>('button')).find((candidate) => candidate.textContent?.trim() === label);
  const dialog = (): HTMLElement | null => document.querySelector('[role="dialog"]');
  const tiles = (): number => element().querySelectorAll('[data-media-tile]').length;

  const askToRemove = async (name: string): Promise<void> => {
    element().querySelector<HTMLButtonElement>(`[aria-label="Borrar ${name}"]`)!.click();
    fixture.detectChanges();
    await fixture.whenStable();
  };

  beforeEach(async () => {
    // jsdom no tiene `scrollTo` en los elementos, y las pestañas lo usan para dejar la elegida a la vista.
    Element.prototype.scrollTo ??= () => undefined;
    asked = [];
    removed = [];
    listed = [asset(1), asset(2)];
    removeOutcome = async () => undefined;
    uploads = [];
    uploadAnswer = async (name) => ({ status: 'created', asset: asset(Number(name.replace(/\D/g, '')) || 9) });
    const uploader: MediaUploader = {
      upload: async (photo, target) => {
        const name = (photo as File).name;
        uploads.push({ name, target });
        return uploadAnswer(name);
      },
    };
    vi.stubGlobal('createImageBitmap', vi.fn(async () => ({ width: 400, height: 300, close: vi.fn() })));
    vi.spyOn(HTMLCanvasElement.prototype, 'getContext').mockReturnValue({ drawImage: vi.fn() } as unknown as RenderingContext);
    vi.spyOn(HTMLCanvasElement.prototype, 'toBlob').mockImplementation((callback, type) => callback(new Blob(['x'], { type })));
    const library: MediaLibrary = {
      summary: async () => ({ site: 30, products: 5, bytes: 3 * 1024 * 1024, folders: 4 }),
      list: async (query) => (asked.push(query), { assets: listed, next: null }),
      remove: async (id) => {
        removed.push(id);
        await removeOutcome();
      },
    };
    await TestBed.configureTestingModule({ imports: [ImageLibrary], providers: [{ provide: MEDIA_LIBRARY, useValue: library }, { provide: MEDIA_UPLOADER, useValue: uploader }] }).compileComponents();
    fixture = TestBed.createComponent(ImageLibrary);
    document.body.appendChild(element());
    await fixture.whenStable();
  });
  afterEach(() => {
    fixture.destroy();
    vi.unstubAllGlobals();
    vi.restoreAllMocks();
  });

  const openUpload = async (): Promise<void> => {
    button('Subir imágenes', element())!.click();
    await fixture.whenStable();
  };
  const pickFiles = async (...names: string[]): Promise<void> => {
    const input = element().querySelector<HTMLInputElement>('input[type="file"]')!;
    Object.defineProperty(input, 'files', { configurable: true, value: names.map((name) => new File(['x'], name, { type: 'image/png' })) });
    input.dispatchEvent(new Event('change'));
    fixture.detectChanges();
  };
  /** Abre el modal, elige las fotos y sube. */
  const chooseFiles = async (...names: string[]): Promise<void> => {
    await openUpload();
    await pickFiles(...names);
    button('Subir', dialog()!)!.click();
    fixture.detectChanges();
  };
  const summary = (): string => element().querySelector('[data-upload-summary]')?.textContent ?? '';

  it('lista las imágenes del sitio, cada una con su botón para eliminarla', async () => {
    expect(asked[0]).toMatchObject({ bucket: 'site-images' });
    expect(tiles()).toBe(2);
    expect(element().querySelector('[aria-label="Borrar foto-1"]')).not.toBeNull();
  });

  it('muestra la biblioteca de productos en su propia pestaña', async () => {
    Array.from(element().querySelectorAll<HTMLElement>('[role="tab"]')).find((tab) => tab.textContent?.includes('Productos'))!.click();
    await fixture.whenStable();
    expect(asked.at(-1)).toMatchObject({ bucket: 'product-images' });
  });

  it('no arrastra la carpeta de las imágenes del sitio a la biblioteca de productos', async () => {
    button('Colecciones', element())!.click();
    await fixture.whenStable();
    Array.from(element().querySelectorAll<HTMLElement>('[role="tab"]')).find((tab) => tab.textContent?.includes('Productos'))!.click();
    await fixture.whenStable();
    expect(asked.at(-1)).toMatchObject({ bucket: 'product-images', folder: undefined });
  });

  it('pregunta antes de eliminar y no elimina nada si se cancela', async () => {
    await askToRemove('foto-1');
    expect(dialog()?.textContent).toContain('foto-1');
    expect(dialog()?.querySelector('img')?.getAttribute('src')).toBe('https://cdn.test/home/1.webp');
    button('Cancelar', dialog()!)!.click();
    await fixture.whenStable();
    expect(removed).toEqual([]);
    expect(tiles()).toBe(2);
  });

  it('elimina la imagen una vez confirmado y la quita de la lista', async () => {
    await askToRemove('foto-1');
    button('Borrar', dialog()!)!.click();
    await vi.waitFor(() => expect(tiles()).toBe(1));
    expect(removed).toEqual(['id-1']);
    expect(element().textContent).not.toContain('foto-1');
    await vi.waitFor(() => expect(dialog()).toBeNull(), { timeout: 3000 });
  });

  it('avisa de entrada que una imagen en uso no se puede eliminar, y no ofrece eliminarla', async () => {
    listed = [{ ...asset(1), inUse: true }, asset(2)];
    await fixture.componentInstance['grid']().reload();
    fixture.detectChanges();
    await fixture.whenStable();
    await askToRemove('foto-1');
    expect(dialog()?.textContent).toContain('Todavía la usa');
    expect(button('Borrar', dialog()!)?.disabled).toBe(true);
    expect(removed).toEqual([]);
  });

  it('dice que una imagen en uso no se puede eliminar y la deja en la lista', async () => {
    removeOutcome = async () => {
      throw new MediaInUseError();
    };
    await askToRemove('foto-1');
    button('Borrar', dialog()!)!.click();
    await vi.waitFor(() => expect(dialog()?.textContent).toContain('Todavía la usa'));
    expect(tiles()).toBe(2);
  });

  it('dice cuando la eliminación falló por otro motivo y deja intentarlo otra vez', async () => {
    removeOutcome = async () => {
      throw new Error('boom');
    };
    await askToRemove('foto-1');
    button('Borrar', dialog()!)!.click();
    await vi.waitFor(() => expect(dialog()?.textContent).toContain('No se pudo borrar la imagen'));
    removeOutcome = async () => undefined;
    button('Borrar', dialog()!)!.click();
    await vi.waitFor(() => expect(tiles()).toBe(1));
    expect(removed).toEqual(['id-1', 'id-1']);
  });

  describe('uploading', () => {
    it('abre un modal para las imágenes del sitio, y no envía nada hasta confirmarlo', async () => {
      await openUpload();
      expect(dialog()?.textContent).toContain('Carpeta donde se guardan');
      await pickFiles('a1.png', 'b2.png');
      expect(dialog()?.textContent).toContain('2 fotos elegidas');
      expect(uploads).toHaveLength(0);
      button('Cancelar', dialog()!)!.click();
      await fixture.whenStable();
      expect(uploads).toHaveLength(0);
    });

    it('añade las imágenes elegidas después y deja quitar una', async () => {
      await openUpload();
      await pickFiles('a1.png');
      await pickFiles('b2.png');
      expect(dialog()?.textContent).toContain('2 fotos elegidas');
      dialog()!.querySelector<HTMLButtonElement>('button[aria-label="Quitar a1.png"]')!.click();
      await fixture.whenStable();
      expect(dialog()?.textContent).toContain('1 foto elegida');
    });

    it('sube por defecto a Inicio las imágenes elegidas, recarga la lista y dice cuántas se guardaron', async () => {
      await chooseFiles('a1.png', 'b2.png');
      await vi.waitFor(() => expect(summary()).toContain('2 imágenes subidas'));
      expect(uploads.map((upload) => [upload.name, upload.target])).toEqual([['a1.png', { folder: 'home' }], ['b2.png', { folder: 'home' }]]);
      expect(asked).toHaveLength(2);
    });

    it('sube a la carpeta que se eligió', async () => {
      await openUpload();
      const select = fixture.debugElement.query(By.directive(SaSelect)).componentInstance as SaSelect;
      select.onChange('store');
      await fixture.whenStable();
      await pickFiles('a1.png');
      button('Subir', dialog()!)!.click();
      await vi.waitFor(() => expect(summary()).toContain('1 imagen subida'));
      expect(uploads[0]?.target).toEqual({ folder: 'store' });
    });

    it('abre la subida de productos, con sus datos, en lugar del explorador de archivos en la pestaña de productos', async () => {
      Array.from(element().querySelectorAll<HTMLElement>('[role="tab"]')).find((tab) => tab.textContent?.includes('Productos'))!.click();
      await fixture.whenStable();
      expect(element().querySelector('sa-select')).toBeNull();
      expect(document.querySelector('__PREFIX__-product-upload-dialog sa-modal')).not.toBeNull();
      Array.from(element().querySelectorAll('button')).find((button) => button.textContent?.trim() === 'Subir productos')!.click();
      await fixture.whenStable();
      expect(document.body.textContent).toContain('Tipo (carpeta donde se guarda)');
      expect(uploads).toHaveLength(0);
    });

    it('dice qué imágenes ya estaban, qué nombres están ocupados y cuáles no se pudieron subir', async () => {
      uploadAnswer = async (name) => {
        if (name === 'a1.png') return { status: 'exists', asset: asset(1) };
        if (name === 'b2.png') return { status: 'name_conflict', asset: asset(2) };
        throw new Error('boom');
      };
      await chooseFiles('a1.png', 'b2.png', 'c3.png');
      await vi.waitFor(() => expect(summary()).toContain('c3.png'));
      expect(summary()).toContain('1 ya estaba en la biblioteca');
      expect(summary()).toContain('b2.png');
      expect(summary()).toContain('No se pudo subir');
      expect(asked).toHaveLength(1);
    });

    it('no recarga la lista de otra pestaña cuando la subida termina allí, pero sigue diciendo lo guardado', async () => {
      let release!: () => void;
      uploadAnswer = () => new Promise((resolve) => (release = () => resolve({ status: 'created', asset: asset(1) })));
      await chooseFiles('a1.png');
      await vi.waitFor(() => expect(typeof release).toBe('function'));
      Array.from(element().querySelectorAll<HTMLElement>('[role="tab"]')).find((tab) => tab.textContent?.includes('Productos'))!.click();
      await fixture.whenStable();
      const before = asked.length;
      release();
      await vi.waitFor(() => expect(summary()).toContain('1 imagen subida'));
      expect(asked).toHaveLength(before);
    });

    it('muestra el avance y no deja empezar mientras tanto una segunda subida', async () => {
      let release!: () => void;
      uploadAnswer = () => new Promise((resolve) => (release = () => resolve({ status: 'created', asset: asset(1) })));
      await chooseFiles('a1.png');
      await vi.waitFor(() => expect(element().querySelector('[data-upload-progress]')?.textContent).toContain('Subiendo 0 de 1'));
      expect(button('Subir imágenes')?.disabled).toBe(true);
      await vi.waitFor(() => expect(typeof release).toBe('function'));
      release();
      await vi.waitFor(() => expect(summary()).toContain('1 imagen subida'));
      expect(button('Subir imágenes')?.disabled).toBe(false);
    });
  });

  it('dice cuántas imágenes hay y cuánto pesan', async () => {
    expect(Array.from(element().querySelectorAll('.admin-kpi-card')).map((card) => Array.from(card.querySelectorAll('span.truncate')).map((part) => part.textContent!.trim()).join(' | '))).toEqual(['Imágenes del sitio | 30 | En 4 carpetas', 'De productos | 5 | Una por foto', 'Espacio usado | 3.0 MB | 35 archivos', 'Carpetas | 4 | Del sitio']);
  });
});
