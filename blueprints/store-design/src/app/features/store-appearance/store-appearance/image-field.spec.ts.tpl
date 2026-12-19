import { TestBed, type ComponentFixture } from '@angular/core/testing';
import { MEDIA_UPLOADER, type MediaUploader } from '@core/media/media-uploader';
import { SaImageUpload } from '@shared/components';
import { By } from '@angular/platform-browser';
import { ImageField } from './image-field';

describe('ImageField', () => {
  let fixture: ComponentFixture<ImageField>;
  let written: string[];

  const element = (): HTMLElement => fixture.nativeElement as HTMLElement;
  const button = (label: string): HTMLButtonElement | undefined => Array.from(element().querySelectorAll<HTMLButtonElement>('button')).find((candidate) => candidate.textContent?.trim() === label);

  const square = (): HTMLButtonElement => element().querySelector('sa-image-upload button') as HTMLButtonElement;

  const render = async (value = '', uploader?: MediaUploader): Promise<void> => {
    TestBed.configureTestingModule({ providers: uploader ? [{ provide: MEDIA_UPLOADER, useValue: uploader }] : [] });
    fixture = TestBed.createComponent(ImageField);
    fixture.componentRef.setInput('inputId', 'photo');
    fixture.componentRef.setInput('label', 'Imagen');
    fixture.componentRef.setInput('value', value);
    written = [];
    fixture.componentInstance.valueChange.subscribe((next) => written.push(next));
    await fixture.whenStable();
  };

  const pick = (type = 'image/jpeg'): void => (fixture.debugElement.query(By.directive(SaImageUpload)).componentInstance as SaImageUpload).fileSelected.emit(new File(['x'], 'foto', { type }));
  /** Espera a que el cuadro deje de subir. */
  const settled = async (): Promise<void> => {
    await vi.waitFor(() => expect(square().getAttribute('aria-busy')).toBe('false'));
    await fixture.whenStable();
  };

  beforeEach(() => {
    vi.stubGlobal('createImageBitmap', vi.fn(async () => ({ width: 400, height: 300, close: vi.fn() })));
    vi.spyOn(HTMLCanvasElement.prototype, 'getContext').mockReturnValue({ drawImage: vi.fn() } as unknown as RenderingContext);
    vi.spyOn(HTMLCanvasElement.prototype, 'toBlob').mockImplementation((callback, type) => callback(new Blob(['x'], { type })));
  });
  afterEach(() => {
    vi.unstubAllGlobals();
    vi.restoreAllMocks();
  });

  it('offers upload, removal and a clear notice when the image library is not connected', async () => {
    await render('/fotos/a.webp');
    expect(square().getAttribute('aria-label')).toBe('Cambiar imagen');
    const buttons = Array.from(element().querySelectorAll('button')).filter((candidate) => candidate !== square());
    expect(buttons.map((candidate) => candidate.textContent?.trim())).toEqual(['Quitar', 'Agregar imagen del almacenamiento']);
    buttons[1]?.click();
    await settled();
    expect(element().querySelector('[role="status"]')?.textContent).toContain('se conectará');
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
    const upload = vi.fn(async () => 'https://cdn.test/foto.webp');
    await render('', { upload });
    const states: boolean[] = [];
    fixture.componentInstance.uploadingChange.subscribe((state) => states.push(state));
    pick();
    await settled();
    expect((upload.mock.calls as unknown as [Blob][])[0]?.[0].type).toBe('image/webp');
    expect(written).toEqual(['https://cdn.test/foto.webp']);
    expect(states).toEqual([true, false]);
  });

  it('shows the image it has, to change it or to remove it', async () => {
    await render('/fotos/a.webp', { upload: async () => '' });
    expect(element().querySelector('img')?.getAttribute('src')).toBe('/fotos/a.webp');
    button('Quitar')?.click();
    expect(written).toEqual(['']);
  });

  it('says what failed and leaves the field as it was', async () => {
    const upload = vi.fn<() => Promise<string>>().mockRejectedValueOnce(new Error('offline')).mockResolvedValueOnce('blob:nope');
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
    let answer: (url: string) => void = () => undefined;
    await render('', { upload: () => new Promise((resolve) => (answer = resolve)) });
    pick();
    await new Promise((resolve) => setTimeout(resolve));
    fixture.componentInstance.write('https://cdn.test/pegada.webp');
    fixture.componentRef.setInput('value', 'https://cdn.test/pegada.webp');
    await fixture.whenStable();
    answer('https://cdn.test/foto.webp');
    await settled();
    expect(written).toEqual(['https://cdn.test/pegada.webp']);
  });

  it('drops the photo when the field goes away while it uploads', async () => {
    let answer: (url: string) => void = () => undefined;
    await render('', { upload: () => new Promise((resolve) => (answer = resolve)) });
    pick();
    await vi.waitFor(() => expect(square().getAttribute('aria-busy')).toBe('true'));
    fixture.destroy();
    await new Promise((resolve) => setTimeout(resolve));
    answer('https://cdn.test/foto.webp');
    await new Promise((resolve) => setTimeout(resolve));
    expect(written).toEqual([]);
  });
});
