import { HttpMediaUploader } from './http-media-uploader';

const asset = { id: '1', bucket: 'site-images', folder: 'home', path: `home/${'a'.repeat(64)}.webp`, name: 'logo', mimeType: 'image/webp', bytes: 4, createdAt: '2026-12-21T00:00:00Z', url: 'https://cdn.test/home/a.webp' };

describe('HttpMediaUploader', () => {
  const reply = (status: number, body: unknown) =>
    vi.spyOn(globalThis, 'fetch').mockResolvedValue(new Response(JSON.stringify(body), { status, headers: { 'content-type': 'application/json' } }));
  const photo = new File(['abcd'], 'Mi logo.png', { type: 'image/webp' });
  afterEach(() => vi.restoreAllMocks());

  it('envía el binario con la carpeta, el depósito y su nombre, listo para una cabecera', async () => {
    const fetchSpy = reply(201, { status: 'created', asset });
    const result = await new HttpMediaUploader().upload(photo, { folder: 'home' });
    expect(result).toEqual({ status: 'created', asset });
    const [url, init] = fetchSpy.mock.calls[0] as [string, RequestInit];
    expect(url).toBe('/api/media?bucket=site-images&folder=home');
    expect(init.method).toBe('POST');
    expect(init.body).toBe(photo);
    expect(init.credentials).toBe('same-origin');
    expect(init.headers).toEqual({ 'content-type': 'image/webp', 'x-file-name': 'Mi%20logo' });
  });

  it('conserva los espacios y acentos del nombre', async () => {
    const fetchSpy = reply(201, { status: 'created', asset });
    await new HttpMediaUploader().upload(new File(['abcd'], 'Suéter túnica.png', { type: 'image/webp' }), { folder: 'home' });
    expect((fetchSpy.mock.calls[0]![1] as RequestInit).headers).toMatchObject({ 'x-file-name': 'Su%C3%A9ter%20t%C3%BAnica' });
  });

  it('pide la biblioteca de productos por depósito y le dice al servidor que reemplace cuando se le indica', async () => {
    const fetchSpy = reply(201, { status: 'replaced', asset });
    await new HttpMediaUploader().upload(photo, { folder: 'library', bucket: 'product-images' }, { replace: true });
    const [url, init] = fetchSpy.mock.calls[0] as [string, RequestInit];
    expect(url).toBe('/api/media?bucket=product-images&folder=library');
    expect((init.headers as Record<string, string>)['x-replace']).toBe('1');
  });

  it('devuelve una imagen que ya existe, y un nombre ocupado, para que la persona decida', async () => {
    reply(200, { status: 'exists', asset });
    expect((await new HttpMediaUploader().upload(photo, { folder: 'home' })).status).toBe('exists');
    reply(409, { status: 'name_conflict', asset });
    expect((await new HttpMediaUploader().upload(photo, { folder: 'home' })).status).toBe('name_conflict');
  });

  it('falla con un mensaje cuando el servidor rechaza o responde otra cosa', async () => {
    reply(502, { error: { code: 'UPLOAD_FAILED' } });
    await expect(new HttpMediaUploader().upload(photo, { folder: 'home' })).rejects.toThrow('No se pudo subir la imagen.');
    reply(201, { status: 'created', asset: { url: 42 } });
    await expect(new HttpMediaUploader().upload(photo, { folder: 'home' })).rejects.toThrow('Respuesta de almacenamiento inválida.');
    reply(201, { status: 'raro', asset });
    await expect(new HttpMediaUploader().upload(photo, { folder: 'home' })).rejects.toThrow('Respuesta de almacenamiento inválida.');
  });
});
