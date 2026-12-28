import { InMemoryMediaStore } from './in-memory-media.store';

describe('InMemoryMediaStore', () => {
  const photo = (name: string) => new File(['x'], `${name}.webp`, { type: 'image/webp' });

  // jsdom no crea direcciones `blob:`: cada foto recibe una propia.
  beforeEach(() => {
    let next = 0;
    vi.spyOn(URL, 'createObjectURL').mockImplementation(() => `blob:foto-${++next}`);
  });
  afterEach(() => vi.restoreAllMocks());

  it('lista lo subido, lo más nuevo primero, por carpeta y por nombre', async () => {
    const store = new InMemoryMediaStore();
    await store.upload(photo('portada'), { folder: 'home' });
    await store.upload(photo('logo'), { folder: 'logo' });
    expect((await store.list({ bucket: 'site-images' })).assets.map((asset) => asset.name)).toEqual(['logo', 'portada']);
    expect((await store.list({ bucket: 'site-images', folder: 'home' })).assets.map((asset) => asset.name)).toEqual(['portada']);
    expect((await store.list({ bucket: 'site-images', text: 'LOG' })).assets).toHaveLength(1);
    expect(await store.summary()).toMatchObject({ site: 2, products: 0, folders: 2 });
  });

  it('pregunta antes de reemplazar una imagen con el mismo nombre, y la reemplaza cuando se le indica', async () => {
    const store = new InMemoryMediaStore();
    await store.upload(photo('portada'), { folder: 'home' });
    expect((await store.upload(photo('portada'), { folder: 'home' })).status).toBe('name_conflict');
    expect((await store.upload(photo('portada'), { folder: 'home' }, { replace: true })).status).toBe('replaced');
    expect((await store.list({ bucket: 'site-images' })).assets).toHaveLength(1);
  });

  it('quita una imagen', async () => {
    const store = new InMemoryMediaStore();
    const { asset } = await store.upload(photo('portada'), { folder: 'home', bucket: 'product-images' });
    await store.remove(asset.id);
    expect((await store.list({ bucket: 'product-images' })).assets).toEqual([]);
  });
});
