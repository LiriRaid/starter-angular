import { HttpMediaLibrary } from './http-media-library';
import { MediaInUseError } from './media-library';

const asset = { id: '1', bucket: 'site-images', folder: 'home', path: `home/${'a'.repeat(64)}.webp`, name: 'logo', mimeType: 'image/webp', bytes: 4, createdAt: '2026-12-21T00:00:00Z', url: 'https://cdn.test/home/a.webp' };

describe('HttpMediaLibrary', () => {
  const reply = (status: number, body?: unknown) =>
    vi.spyOn(globalThis, 'fetch').mockResolvedValue(new Response(body === undefined ? null : JSON.stringify(body), { status, headers: { 'content-type': 'application/json' } }));
  afterEach(() => vi.restoreAllMocks());

  it('pide una página de un depósito con su carpeta, texto y cursor, y devuelve las imágenes y dónde empieza la siguiente', async () => {
    const fetchSpy = reply(200, { assets: [asset], next: '2026-12-20T00:00:00Z' });
    const page = await new HttpMediaLibrary().list({ bucket: 'site-images', folder: 'home', text: ' logo ', cursor: '2026-12-21T00:00:00Z', limit: 12 });
    expect(page).toEqual({ assets: [asset], next: '2026-12-20T00:00:00Z' });
    const [url, init] = fetchSpy.mock.calls[0] as [string, RequestInit];
    expect(url).toBe('/api/media?bucket=site-images&folder=home&q=logo&cursor=2026-12-21T00%3A00%3A00Z&limit=12');
    expect(init.method).toBe('GET');
    expect(init.credentials).toBe('same-origin');
  });

  it('conserva la marca de en uso que envía el servidor', async () => {
    reply(200, { assets: [{ ...asset, inUse: true }, asset], next: null });
    const page = await new HttpMediaLibrary().list({ bucket: 'site-images' });
    expect(page.assets.map((item) => item.inUse)).toEqual([true, undefined]);
  });

  it('deja fuera lo que no se pidió', async () => {
    const fetchSpy = reply(200, { assets: [], next: null });
    await new HttpMediaLibrary().list({ bucket: 'product-images' });
    expect((fetchSpy.mock.calls[0] as [string])[0]).toBe('/api/media?bucket=product-images');
  });

  it('falla con un mensaje cuando el servidor rechaza o responde otra cosa', async () => {
    reply(503, { error: { code: 'MEDIA_UNAVAILABLE' } });
    await expect(new HttpMediaLibrary().list({ bucket: 'site-images' })).rejects.toThrow('No se pudo cargar la biblioteca.');
    reply(200, { assets: [{ url: 42 }], next: null });
    await expect(new HttpMediaLibrary().list({ bucket: 'site-images' })).rejects.toThrow('Respuesta de la biblioteca inválida.');
    reply(200, { assets: [{ ...asset, bytes: 'mucho' }], next: null });
    await expect(new HttpMediaLibrary().list({ bucket: 'site-images' })).rejects.toThrow('Respuesta de la biblioteca inválida.');
    reply(200, { assets: [{ ...asset, inUse: 'si' }], next: null });
    await expect(new HttpMediaLibrary().list({ bucket: 'site-images' })).rejects.toThrow('Respuesta de la biblioteca inválida.');
    reply(200, { assets: [{ ...asset, folder: null }], next: null });
    await expect(new HttpMediaLibrary().list({ bucket: 'site-images' })).rejects.toThrow('Respuesta de la biblioteca inválida.');
    reply(200, { assets: [], next: 7 });
    await expect(new HttpMediaLibrary().list({ bucket: 'site-images' })).rejects.toThrow('Respuesta de la biblioteca inválida.');
  });

  it('elimina una imagen por su id', async () => {
    const fetchSpy = reply(204);
    await new HttpMediaLibrary().remove('3f2b1c0e-0000-4000-8000-000000000001');
    const [url, init] = fetchSpy.mock.calls[0] as [string, RequestInit];
    expect(url).toBe('/api/media?id=3f2b1c0e-0000-4000-8000-000000000001');
    expect(init.method).toBe('DELETE');
  });

  it('dice que una imagen en uso no se puede eliminar, trata como eliminada una que ya no está, y falla en lo demás', async () => {
    reply(409, { error: { code: 'IN_USE' } });
    await expect(new HttpMediaLibrary().remove('x')).rejects.toBeInstanceOf(MediaInUseError);
    reply(404, { error: { code: 'NOT_FOUND' } });
    await expect(new HttpMediaLibrary().remove('x')).resolves.toBeUndefined();
    reply(502, { error: { code: 'DELETE_FAILED' } });
    await expect(new HttpMediaLibrary().remove('x')).rejects.toThrow('No se pudo borrar la imagen.');
  });
});
