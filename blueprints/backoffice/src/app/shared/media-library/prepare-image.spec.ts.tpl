import { MAX_IMAGE_SIDE, fitWithin, prepareImage } from './prepare-image';

/** Un lienzo que responde el tipo que se le pide, o siempre PNG, como un navegador que no escribe WebP. */
function fakeCanvas({ writesWebp = true, size = 10, pngSize = 10 } = {}): {
  drawn: () => number[];
} {
  const drawImage = vi.fn();
  vi.spyOn(HTMLCanvasElement.prototype, 'getContext').mockReturnValue({
    drawImage,
  } as unknown as RenderingContext);
  vi.spyOn(HTMLCanvasElement.prototype, 'toBlob').mockImplementation((callback, type) => {
    const written = type === 'image/webp' && !writesWebp ? 'image/png' : type;
    callback(
      new Blob([new Uint8Array(written === 'image/png' ? pngSize : size)], { type: written }),
    );
  });
  return { drawn: () => (drawImage.mock.calls[0] as unknown[]).slice(3) as number[] };
}

const photo = (type: string): File => new File(['x'], 'foto', { type });

describe('prepareImage', () => {
  beforeEach(() =>
    vi.stubGlobal(
      'createImageBitmap',
      vi.fn(async () => ({ width: 4000, height: 3000, close: vi.fn() })),
    ),
  );
  afterEach(() => {
    vi.unstubAllGlobals();
    vi.restoreAllMocks();
  });

  it('ajusta una foto al límite sin deformarla, y nunca la agranda', () => {
    expect(fitWithin(4000, 3000, 1800)).toEqual({ width: 1800, height: 1350 });
    expect(fitWithin(600, 2400, 1800)).toEqual({ width: 450, height: 1800 });
    expect(fitWithin(800, 600, 1800)).toEqual({ width: 800, height: 600 });
  });

  it('devuelve un WebP del tamaño que cabe', async () => {
    const canvas = fakeCanvas();
    expect((await prepareImage(photo('image/jpeg'))).type).toBe('image/webp');
    expect(canvas.drawn()).toEqual([MAX_IMAGE_SIDE, 1350]);
  });

  it('donde no se escribe WebP, guarda como PNG lo que puede ser transparente y convierte un JPEG en JPEG', async () => {
    fakeCanvas({ writesWebp: false });
    expect((await prepareImage(photo('image/png'))).type).toBe('image/png');
    expect((await prepareImage(photo('image/webp'))).type).toBe('image/png');
    expect((await prepareImage(photo('image/jpeg'))).type).toBe('image/jpeg');
  });

  it('convierte en JPEG un PNG demasiado pesado', async () => {
    fakeCanvas({ writesWebp: false, pngSize: 5 * 1024 * 1024 + 1 });
    expect((await prepareImage(photo('image/avif'))).type).toBe('image/jpeg');
  });

  it('nunca devuelve una imagen vacía cuando el navegador no puede dibujar', async () => {
    fakeCanvas();
    vi.spyOn(HTMLCanvasElement.prototype, 'getContext').mockReturnValue(null);
    await expect(prepareImage(photo('image/jpeg'))).rejects.toThrow('No se pudo preparar');
  });

  it('dice por qué no se usa un archivo', async () => {
    await expect(prepareImage(photo('image/heic'))).rejects.toThrow('JPG, PNG, WebP o AVIF');
    vi.stubGlobal(
      'createImageBitmap',
      vi.fn(async () => Promise.reject(new Error('broken'))),
    );
    await expect(prepareImage(photo('image/png'))).rejects.toThrow('No se pudo leer');
  });

  it('rechaza una foto que sigue siendo demasiado pesada después de reducirla', async () => {
    fakeCanvas({ size: 5 * 1024 * 1024 + 1 });
    await expect(prepareImage(photo('image/jpeg'))).rejects.toThrow('5 MB');
  });
});
