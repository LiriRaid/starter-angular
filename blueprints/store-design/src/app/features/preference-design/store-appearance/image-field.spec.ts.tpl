import { TestBed, type ComponentFixture } from '@angular/core/testing';
import { MEDIA_UPLOADER, type MediaUploader } from '@core/media/media-uploader';
import { ImageField } from './image-field';

describe('ImageField', () => {
  let fixture: ComponentFixture<ImageField>;
  let written: string[];

  const element = (): HTMLElement => fixture.nativeElement as HTMLElement;
  const button = (label: string): HTMLButtonElement | undefined => Array.from(element().querySelectorAll<HTMLButtonElement>('button')).find((candidate) => candidate.textContent?.trim() === label);

  const render = async (value = '', uploader: MediaUploader | null = null): Promise<void> => {
    TestBed.configureTestingModule({ providers: [{ provide: MEDIA_UPLOADER, useValue: uploader }] });
    fixture = TestBed.createComponent(ImageField);
    fixture.componentRef.setInput('inputId', 'photo');
    fixture.componentRef.setInput('label', 'Imagen');
    fixture.componentRef.setInput('value', value);
    written = [];
    fixture.componentInstance.valueChange.subscribe((next) => written.push(next));
    await fixture.whenStable();
  };

  const pick = (type = 'image/jpeg'): Promise<void> => fixture.componentInstance.onFile({ target: { files: [new File(['x'], 'foto', { type })], value: 'foto' } } as unknown as Event);

  beforeEach(() => {
    vi.stubGlobal('createImageBitmap', vi.fn(async () => ({ width: 400, height: 300, close: vi.fn() })));
    vi.spyOn(HTMLCanvasElement.prototype, 'getContext').mockReturnValue({ drawImage: vi.fn() } as unknown as RenderingContext);
    vi.spyOn(HTMLCanvasElement.prototype, 'toBlob').mockImplementation((callback, type) => callback(new Blob(['x'], { type })));
  });
  afterEach(() => {
    vi.unstubAllGlobals();
    vi.restoreAllMocks();
  });

  it('with no storage connected, keeps the button off and says to paste an address', async () => {
    await render();
    expect(button('Agregar imagen')?.disabled).toBe(true);
    expect(element().querySelector('[data-upload-notice]')).not.toBeNull();

    fixture.componentRef.setInput('showNotice', false);
    await fixture.whenStable();
    expect(element().querySelector('[data-upload-notice]')).toBeNull();

    fixture.componentInstance.write('https://cdn.test/a.webp');
    expect(written).toEqual(['https://cdn.test/a.webp']);
  });

  it('uploads the reduced photo and writes the address it got', async () => {
    const upload = vi.fn(async () => 'https://cdn.test/foto.webp');
    await render('', { upload });
    expect(button('Agregar imagen')?.disabled).toBe(false);
    expect(element().querySelector('[data-upload-notice]')).toBeNull();

    const states: boolean[] = [];
    fixture.componentInstance.uploadingChange.subscribe((state) => states.push(state));
    await pick();
    expect((upload.mock.calls as unknown as [Blob][])[0]?.[0].type).toBe('image/webp');
    expect(written).toEqual(['https://cdn.test/foto.webp']);
    expect(states).toEqual([true, false]);
  });

  it('shows the image it has, to change it or to remove it', async () => {
    await render('/fotos/a.webp', { upload: async () => '' });
    expect(element().querySelector('img')?.getAttribute('src')).toBe('/fotos/a.webp');
    expect(button('Cambiar imagen')).toBeDefined();
    button('Quitar')?.click();
    expect(written).toEqual(['']);
  });

  it('says what failed and leaves the field as it was', async () => {
    const upload = vi.fn<() => Promise<string>>().mockRejectedValueOnce(new Error('offline')).mockResolvedValueOnce('blob:nope');
    await render('/fotos/a.webp', { upload });
    const alert = async (): Promise<string | undefined> => {
      await fixture.whenStable();
      return element().querySelector('[role="alert"]')?.textContent?.trim();
    };
    await pick();
    expect(await alert()).toContain('No se pudo subir');
    await pick();
    expect(await alert()).toContain('no acepta');
    await pick('image/heic');
    expect(await alert()).toContain('JPG, PNG, WebP o AVIF');
    expect(written).toEqual([]);
  });

  it('keeps the address typed while a photo uploads', async () => {
    let answer: (url: string) => void = () => undefined;
    await render('', { upload: () => new Promise((resolve) => (answer = resolve)) });
    const done = pick();
    await new Promise((resolve) => setTimeout(resolve));
    fixture.componentInstance.write('https://cdn.test/pegada.webp');
    answer('https://cdn.test/foto.webp');
    await done;
    expect(written).toEqual(['https://cdn.test/pegada.webp']);
  });

  it('drops the photo when the field goes away while it uploads', async () => {
    let answer: (url: string) => void = () => undefined;
    await render('', { upload: () => new Promise((resolve) => (answer = resolve)) });
    const done = pick();
    await vi.waitFor(() => expect(fixture.componentInstance.uploading()).toBe(true));
    fixture.destroy();
    await new Promise((resolve) => setTimeout(resolve));
    answer('https://cdn.test/foto.webp');
    await expect(done).resolves.toBeUndefined();
    expect(written).toEqual([]);
  });
});
