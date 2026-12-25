import { TestBed, type ComponentFixture } from '@angular/core/testing';
import { MediaDecisionService } from '@shared/media-library/media-decision.service';
import { MEDIA_LIBRARY } from '@shared/media-library/media-library';
import { MEDIA_UPLOADER, type MediaAsset, type MediaUploadResult, type MediaUploader } from '@shared/media-library/media-uploader';
import { uploaded } from '@shared/media-library/media-uploader.testing';
import { SaImageUpload, SaMediaPreview } from '@shared/components';
import { By } from '@angular/platform-browser';
import { ImageField } from './image-field';

describe('ImageField', () => {
  let fixture: ComponentFixture<ImageField>;
  let written: string[];

  const element = (): HTMLElement => fixture.nativeElement as HTMLElement;
  const button = (label: string): HTMLButtonElement | undefined =>
    Array.from(element().querySelectorAll<HTMLButtonElement>('button')).find(
      (candidate) => candidate.textContent?.trim() === label,
    );

  const square = (): HTMLButtonElement =>
    element().querySelector('sa-image-upload button') as HTMLButtonElement;

  const render = async (value = '', uploader?: MediaUploader): Promise<void> => {
    TestBed.configureTestingModule({
      providers: uploader ? [{ provide: MEDIA_UPLOADER, useValue: uploader }] : [],
    });
    fixture = TestBed.createComponent(ImageField);
    fixture.componentRef.setInput('inputId', 'photo');
    fixture.componentRef.setInput('label', 'Imagen');
    fixture.componentRef.setInput('value', value);
    written = [];
    fixture.componentInstance.valueChange.subscribe((next) => written.push(next));
    await fixture.whenStable();
  };

  const pick = (type = 'image/jpeg'): void =>
    (
      fixture.debugElement.query(By.directive(SaImageUpload)).componentInstance as SaImageUpload
    ).fileSelected.emit(new File(['x'], 'foto', { type }));
  /** Espera a que el cuadro deje de subir. */
  const settled = async (): Promise<void> => {
    await vi.waitFor(() => expect(square().getAttribute('aria-busy')).toBe('false'));
    await fixture.whenStable();
  };

  beforeEach(() => {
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
  });
  afterEach(() => {
    vi.unstubAllGlobals();
    vi.restoreAllMocks();
  });

  it('offers upload, choosing from the library and removal', async () => {
    await render('/fotos/a.webp');
    expect(square().getAttribute('aria-label')).toBe('Cambiar imagen');
    const buttons = Array.from(element().querySelectorAll('button')).filter(
      (candidate) => candidate !== square(),
    );
    expect(buttons.map((candidate) => candidate.textContent?.trim())).toEqual([
      'Elegir de la biblioteca',
      'Ver en grande',
      'Quitar',
    ]);
  });

  describe('choosing from the library', () => {
    const library = (asset: MediaAsset) => {
      const list = vi.fn(async () => ({ assets: [asset], next: null }));
      TestBed.configureTestingModule({
        providers: [{ provide: MEDIA_LIBRARY, useValue: { list, remove: async () => undefined } }],
      });
      return list;
    };
    const stored = (url: string): MediaAsset => ({ ...uploaded(url).asset, name: 'logo' });
    const openLibrary = async (): Promise<void> => {
      button('Elegir de la biblioteca')!.click();
      fixture.detectChanges();
      await vi.waitFor(() =>
        expect(document.querySelector('[role="dialog"] [data-media-pick]')).not.toBeNull(),
      );
    };

    it('opens the library on the folder of the field and writes the address of the image chosen, uploading nothing', async () => {
      const list = library(stored('https://cdn.test/home/logo.webp'));
      const upload = vi.fn();
      await render('', { upload });
      fixture.componentRef.setInput('folder', 'store');
      await openLibrary();
      expect(list).toHaveBeenCalledWith(expect.objectContaining({ bucket: 'site-images', folder: 'store' }));
      document.querySelector<HTMLButtonElement>('[role="dialog"] [data-media-pick]')!.click();
      await fixture.whenStable();
      expect(written).toEqual(['https://cdn.test/home/logo.webp']);
      expect(upload).not.toHaveBeenCalled();
    });

    it('does not write an address the store would not accept, and says so', async () => {
      library(stored('javascript:alert(1)'));
      await render();
      await openLibrary();
      document.querySelector<HTMLButtonElement>('[role="dialog"] [data-media-pick]')!.click();
      await fixture.whenStable();
      expect(written).toEqual([]);
      expect(element().querySelector('[role="alert"]')?.textContent).toContain('no acepta');
    });
  });

  it('with no storage connected, shows the photo for now and says that it is not kept', async () => {
    URL.createObjectURL = vi.fn(() => 'blob:http://localhost/foto');
    await render();
    expect(element().querySelector('[data-upload-notice]')).toBeNull();
    pick();
    await settled();
    expect(written).toEqual(['blob:http://localhost/foto']);

    fixture.componentRef.setInput('value', written[0]);
    await fixture.whenStable();
    expect(element().querySelector('img')?.getAttribute('src')).toBe('blob:http://localhost/foto');
    expect(element().querySelector('[data-upload-notice]')).not.toBeNull();
    // Esa dirección no le sirve a nadie más: el campo de la dirección queda libre para pegar una.
    expect(element().querySelector<HTMLInputElement>('sa-input input')?.value).toBe('');
  });

  it('uploads the reduced photo and writes the address it got', async () => {
    const upload = vi.fn(async () => uploaded('https://cdn.test/foto.webp'));
    await render('', { upload });
    const states: boolean[] = [];
    fixture.componentInstance.uploadingChange.subscribe((state) => states.push(state));
    pick();
    await settled();
    expect((upload.mock.calls as unknown as [Blob][])[0]?.[0].type).toBe('image/webp');
    expect(written).toEqual(['https://cdn.test/foto.webp']);
    expect(states).toEqual([true, false]);
  });

  it('uploads to Inicio unless it is given another folder', async () => {
    const upload = vi.fn(async () => uploaded('https://cdn.test/foto.webp'));
    await render('', { upload });
    pick();
    await settled();
    expect((upload.mock.calls as unknown as [Blob, { folder: string }][])[0]?.[1]).toEqual({ folder: 'home', bucket: 'site-images' });
  });

  it('uploads to the folder it is given', async () => {
    const upload = vi.fn(async () => uploaded('https://cdn.test/foto.webp'));
    await render('', { upload });
    fixture.componentRef.setInput('folder', 'logo');
    await fixture.whenStable();
    pick();
    await settled();
    expect((upload.mock.calls as unknown as [Blob, { folder: string }][])[0]?.[1]).toEqual({ folder: 'logo', bucket: 'site-images' });
  });

  describe('when the image is already in the library', () => {
    const existing = uploaded('https://cdn.test/existente.webp', 'exists');

    it('asks, and uses the one that exists when the person accepts, without uploading anything else', async () => {
      const upload = vi.fn(async () => existing);
      await render('', { upload });
      const ask = vi.spyOn(TestBed.inject(MediaDecisionService), 'ask').mockResolvedValue(true);
      pick();
      await settled();
      expect(ask).toHaveBeenCalledWith({ kind: 'exists', asset: existing.asset });
      expect(upload).toHaveBeenCalledTimes(1);
      expect(written).toEqual(['https://cdn.test/existente.webp']);
    });

    it('leaves the field as it was when the person cancels', async () => {
      await render('/fotos/a.webp', { upload: async () => existing });
      vi.spyOn(TestBed.inject(MediaDecisionService), 'ask').mockResolvedValue(false);
      pick();
      await settled();
      expect(written).toEqual([]);
    });
  });

  it('cancels a question that is still open when the field goes away', async () => {
    const existing = uploaded('https://cdn.test/existente.webp', 'exists');
    await render('', { upload: async () => existing });
    const decisions = TestBed.inject(MediaDecisionService);
    pick();
    await vi.waitFor(() => expect(decisions.pending()).not.toBeNull());
    fixture.destroy();
    expect(decisions.pending()).toBeNull();
    expect(written).toEqual([]);
  });

  describe('when another image already has that name', () => {
    const conflict = uploaded('https://cdn.test/vieja.webp', 'name_conflict');

    it('replaces it, uploading again with permission to, when the person accepts', async () => {
      const upload = vi.fn<MediaUploader['upload']>().mockResolvedValueOnce(conflict).mockResolvedValueOnce(uploaded('https://cdn.test/nueva.webp', 'replaced'));
      await render('', { upload });
      const ask = vi.spyOn(TestBed.inject(MediaDecisionService), 'ask').mockResolvedValue(true);
      pick();
      await settled();
      expect(ask).toHaveBeenCalledWith({ kind: 'name_conflict', asset: conflict.asset });
      expect(upload).toHaveBeenCalledTimes(2);
      expect(upload.mock.calls[1]?.[2]).toEqual({ replace: true });
      expect(written).toEqual(['https://cdn.test/nueva.webp']);
    });

    it('says so, and writes nothing, when the name is taken again right after accepting', async () => {
      const upload = vi.fn(async () => conflict);
      await render('', { upload });
      vi.spyOn(TestBed.inject(MediaDecisionService), 'ask').mockResolvedValue(true);
      pick();
      await settled();
      expect(upload).toHaveBeenCalledTimes(2);
      expect(written).toEqual([]);
      expect(element().querySelector('[role="alert"]')?.textContent).toContain('Otra persona acaba de subir una imagen con ese nombre');
    });

    it('uploads nothing more and changes nothing when the person cancels', async () => {
      const upload = vi.fn(async () => conflict);
      await render('', { upload });
      vi.spyOn(TestBed.inject(MediaDecisionService), 'ask').mockResolvedValue(false);
      pick();
      await settled();
      expect(upload).toHaveBeenCalledTimes(1);
      expect(written).toEqual([]);
    });
  });

  it('shows the image it has, to change it or to remove it', async () => {
    await render('/fotos/a.webp', { upload: async () => uploaded('') });
    expect(element().querySelector('img')?.getAttribute('src')).toBe('/fotos/a.webp');
    button('Quitar')?.click();
    expect(written).toEqual(['']);
  });

  it('shows the photo large when asked, only when there is one', async () => {
    await render('/fotos/a.webp');
    button('Ver en grande')!.click();
    await fixture.whenStable();
    const preview = fixture.debugElement.query(By.directive(SaMediaPreview)).componentInstance as SaMediaPreview;
    expect([preview.visible(), preview.url()]).toEqual([true, '/fotos/a.webp']);
  });

  it('says what failed and leaves the field as it was', async () => {
    const upload = vi
      .fn<() => Promise<MediaUploadResult>>()
      .mockRejectedValueOnce(new Error('offline'))
      .mockResolvedValueOnce(uploaded('blob:nope'));
    await render('/fotos/a.webp', { upload });
    const alert = async (): Promise<string | undefined> => {
      await settled();
      return element().querySelector('[role="alert"]')?.textContent?.trim();
    };
    pick();
    expect(await alert()).toContain('No se pudo subir');
    pick();
    expect(await alert()).toContain('no acepta');
    pick('image/heic');
    expect(await alert()).toContain('JPG, PNG, WebP o AVIF');
    expect(written).toEqual([]);
  });

  it('keeps the address typed while a photo uploads', async () => {
    let answer: (result: MediaUploadResult) => void = () => undefined;
    await render('', { upload: () => new Promise((resolve) => (answer = resolve)) });
    pick();
    await new Promise((resolve) => setTimeout(resolve));
    fixture.componentInstance.write('https://cdn.test/pegada.webp');
    fixture.componentRef.setInput('value', 'https://cdn.test/pegada.webp');
    await fixture.whenStable();
    answer(uploaded('https://cdn.test/foto.webp'));
    await settled();
    expect(written).toEqual(['https://cdn.test/pegada.webp']);
  });

  it('drops the photo when the field goes away while it uploads', async () => {
    let answer: (result: MediaUploadResult) => void = () => undefined;
    await render('', { upload: () => new Promise((resolve) => (answer = resolve)) });
    pick();
    await vi.waitFor(() => expect(square().getAttribute('aria-busy')).toBe('true'));
    fixture.destroy();
    await new Promise((resolve) => setTimeout(resolve));
    answer(uploaded('https://cdn.test/foto.webp'));
    await new Promise((resolve) => setTimeout(resolve));
    expect(written).toEqual([]);
  });
});
