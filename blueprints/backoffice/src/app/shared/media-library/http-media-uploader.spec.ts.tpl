import { HttpMediaUploader } from './http-media-uploader';

const asset = { id: '1', bucket: 'site-images', folder: 'home', path: `home/${'a'.repeat(64)}.webp`, name: 'logo', mimeType: 'image/webp', bytes: 4, createdAt: '2026-12-21T00:00:00Z', url: 'https://cdn.test/home/a.webp' };

describe('HttpMediaUploader', () => {
  const reply = (status: number, body: unknown) =>
    vi.spyOn(globalThis, 'fetch').mockResolvedValue(new Response(JSON.stringify(body), { status, headers: { 'content-type': 'application/json' } }));
  const photo = new File(['abcd'], 'Mi logo.png', { type: 'image/webp' });
  afterEach(() => vi.restoreAllMocks());

  it('sends the binary with the folder, the bucket and its name, ready for a header', async () => {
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

  it('keeps the spaces and accents of the name', async () => {
    const fetchSpy = reply(201, { status: 'created', asset });
    await new HttpMediaUploader().upload(new File(['abcd'], 'Suéter túnica.png', { type: 'image/webp' }), { folder: 'home' });
    expect((fetchSpy.mock.calls[0]![1] as RequestInit).headers).toMatchObject({ 'x-file-name': 'Su%C3%A9ter%20t%C3%BAnica' });
  });

  it('asks for the product library by bucket and tells the server to replace when it is told to', async () => {
    const fetchSpy = reply(201, { status: 'replaced', asset });
    await new HttpMediaUploader().upload(photo, { folder: 'library', bucket: 'product-images' }, { replace: true });
    const [url, init] = fetchSpy.mock.calls[0] as [string, RequestInit];
    expect(url).toBe('/api/media?bucket=product-images&folder=library');
    expect((init.headers as Record<string, string>)['x-replace']).toBe('1');
  });

  it('hands back an image that already exists, and a name that is taken, so the person can decide', async () => {
    reply(200, { status: 'exists', asset });
    expect((await new HttpMediaUploader().upload(photo, { folder: 'home' })).status).toBe('exists');
    reply(409, { status: 'name_conflict', asset });
    expect((await new HttpMediaUploader().upload(photo, { folder: 'home' })).status).toBe('name_conflict');
  });

  it('fails with a message when the server refuses or answers something else', async () => {
    reply(502, { error: { code: 'UPLOAD_FAILED' } });
    await expect(new HttpMediaUploader().upload(photo, { folder: 'home' })).rejects.toThrow('No se pudo subir la imagen.');
    reply(201, { status: 'created', asset: { url: 42 } });
    await expect(new HttpMediaUploader().upload(photo, { folder: 'home' })).rejects.toThrow('Respuesta de almacenamiento inválida.');
    reply(201, { status: 'raro', asset });
    await expect(new HttpMediaUploader().upload(photo, { folder: 'home' })).rejects.toThrow('Respuesta de almacenamiento inválida.');
  });
});
